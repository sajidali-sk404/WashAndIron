-- Order workflow. Public functions are thin wrappers; the private ones check the caller.

-- Internal helpers (no client grants) ------------------------------------

create function private.require_user()
returns uuid
language plpgsql
stable
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
begin
  if v_uid is null then
    perform private.fail('not_allowed');
  end if;
  return v_uid;
end;
$$;

create function private.lock_order(p_order_id uuid)
returns public.orders
language plpgsql
set search_path = ''
as $$
declare
  v_order public.orders;
begin
  select * into v_order from public.orders where id = p_order_id for update;
  if not found then
    perform private.fail('not_found');
  end if;
  return v_order;
end;
$$;

create function private.require_branch_role(p_branch_id uuid, variadic p_roles public.staff_role[])
returns void
language plpgsql
set search_path = ''
as $$
begin
  if not private.works_in(p_branch_id, variadic p_roles) then
    perform private.fail('not_allowed');
  end if;
end;
$$;

create function private.enqueue(p_topic text, p_dedupe_key text, p_payload jsonb)
returns void
language sql
set search_path = ''
as $$
  insert into public.outbox (topic, dedupe_key, payload)
  values (p_topic, p_dedupe_key, p_payload)
  on conflict (dedupe_key) do nothing;
$$;

create function private.transition_allowed(
  p_route public.capture_route, p_from public.order_status, p_to public.order_status)
returns boolean
language sql
immutable
set search_path = ''
as $$
  select case
    when p_to = 'rider_assigned' then p_from = 'booked'
    when p_to = 'itemizing' then
      p_from = 'awaiting_confirmation'
      or (p_route = 'door' and p_from = 'rider_assigned')
      or (p_route = 'laundry' and p_from = 'received')
    when p_to = 'awaiting_confirmation' then p_from = 'itemizing'
    when p_to = 'confirmed' then p_from = 'awaiting_confirmation'
    when p_to = 'received' then
      (p_route = 'door' and p_from = 'confirmed')
      or (p_route = 'laundry' and p_from = 'rider_assigned')
    when p_to = 'processing' then
      (p_route = 'door' and p_from = 'received')
      or (p_route = 'laundry' and p_from = 'confirmed')
      or p_from = 'ready' -- a new problem puts a ready order back
    when p_to = 'ready' then p_from = 'processing'
    when p_to = 'out_for_delivery' then p_from = 'ready'
    when p_to = 'delivered' then p_from = 'out_for_delivery'
    -- Only while the items are still with the customer.
    when p_to = 'cancelled' then
      p_from in ('booked', 'rider_assigned')
      or (p_route = 'door' and p_from in ('itemizing', 'awaiting_confirmation'))
    else false
  end;
$$;

-- The only place that changes an order's status.
create function private.set_order_status(
  p_order_id uuid, p_to public.order_status, p_note text default null)
returns void
language plpgsql
set search_path = ''
as $$
declare
  v_order public.orders := private.lock_order(p_order_id);
begin
  if not coalesce(private.transition_allowed(v_order.capture_route, v_order.status, p_to), false) then
    perform private.fail('invalid_status', v_order.status::text || ' -> ' || p_to::text);
  end if;

  perform set_config('app.status_change', 'on', true);
  update public.orders
  set status = p_to,
      delivered_at = case when p_to = 'delivered' then now() else delivered_at end
  where id = p_order_id;
  perform set_config('app.status_change', 'off', true);

  insert into public.order_events (order_id, from_status, to_status, actor_id, note)
  values (p_order_id, v_order.status, p_to, auth.uid(), p_note);

  perform private.enqueue(
    'order_status_changed',
    'status:' || p_order_id || ':' || gen_random_uuid(),
    jsonb_build_object('order_id', p_order_id, 'status', p_to));
end;
$$;

-- Defence in depth: these hold even if another function updates orders.
create function private.guard_order()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at := now();

  if new.price_list_id <> old.price_list_id or new.customer_id <> old.customer_id then
    perform private.fail('immutable_record');
  end if;

  if new.status <> old.status then
    if current_setting('app.status_change', true) is distinct from 'on' then
      perform private.fail('invalid_status', 'status changes go through set_order_status');
    end if;

    if new.status = 'processing' and not (
      new.confirmed_revision is not distinct from new.items_revision
      and exists (select 1 from public.confirmations c
                  where c.order_id = new.id and c.revision = new.items_revision)
    ) then
      perform private.fail('confirmation_required');
    end if;

    if new.status in ('ready', 'out_for_delivery', 'delivered') and exists (
      select 1 from public.item_issues i where i.order_id = new.id and i.decision is null
    ) then
      perform private.fail('item_on_hold');
    end if;
  end if;
  return new;
end;
$$;

create trigger orders_guard
  before update on public.orders
  for each row execute function private.guard_order();

create function private.recalculate_totals(p_order_id uuid)
returns void
language sql
set search_path = ''
as $$
  update public.orders o
  set subtotal_halalas = s.subtotal,
      total_halalas = s.subtotal + o.delivery_fee_halalas
  from (
    select coalesce(sum(i.unit_price_halalas), 0)::integer as subtotal
    from public.order_items i
    where i.order_id = p_order_id and i.removed_at is null and i.returned_at is null
  ) s
  where o.id = p_order_id;
$$;

create function private.bump_revision(p_order_id uuid)
returns void
language plpgsql
set search_path = ''
as $$
begin
  update public.orders set items_revision = items_revision + 1 where id = p_order_id;
  perform private.recalculate_totals(p_order_id);
end;
$$;

-- Money received minus money returned or being returned.
create function private.net_paid(p_order_id uuid)
returns integer
language sql
stable
set search_path = ''
as $$
  select (
    coalesce((select sum(amount_halalas) from public.payments
              where order_id = p_order_id and status = 'paid'), 0)
    - coalesce((select sum(amount_halalas) from public.refunds
                where order_id = p_order_id and status <> 'failed'), 0)
  )::integer;
$$;

create function private.end_jobs(p_order_id uuid, p_kind public.job_kind, p_status public.job_status)
returns void
language sql
set search_path = ''
as $$
  update public.rider_jobs
  set status = p_status, completed_at = now()
  where order_id = p_order_id and kind = p_kind and status = 'active';
$$;

-- Who may list items: the rider at the door, or laundry staff for sealed bags.
-- Managers and the owner may correct entries.
create function private.require_item_worker(p_order public.orders)
returns void
language plpgsql
set search_path = ''
as $$
begin
  if private.works_in(p_order.branch_id, 'branch_manager') then
    null;
  elsif p_order.capture_route = 'door' and private.has_active_job(p_order.id, 'pickup') then
    null;
  elsif p_order.capture_route = 'laundry'
        and private.works_in(p_order.branch_id, 'laundry_staff') then
    null;
  else
    perform private.fail('not_allowed');
  end if;

  if p_order.status <> 'itemizing' then
    perform private.fail('invalid_status');
  end if;
end;
$$;

-- Customer ---------------------------------------------------------------

-- p_items: [{item_type_id, quantity}]. Client prices are never read.
create function private.book_order(
  p_order_id uuid, p_service_id uuid, p_items jsonb, p_address_id uuid,
  p_slot_id uuid, p_pickup_date date, p_price_list_id uuid,
  p_payment_method public.payment_method, p_notes text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := private.require_user();
  v_order public.orders;
  v_address public.addresses;
  v_zone public.zones;
  v_slot public.time_slots;
  v_list public.price_lists;
  v_current uuid := private.current_price_list_id();
  v_now timestamp := now() at time zone 'Asia/Riyadh';
  v_estimate jsonb;
  v_subtotal bigint;
  v_priced integer;
  v_requested integer;
begin
  -- A repeated request returns the first result.
  select * into v_order from public.orders where id = p_order_id;
  if found then
    if v_order.customer_id <> v_uid then
      perform private.fail('not_allowed');
    end if;
    return jsonb_build_object('order_id', v_order.id, 'order_number', v_order.order_number,
                              'total_halalas', v_order.estimated_total_halalas);
  end if;

  if not exists (select 1 from public.profiles
                 where id = v_uid and full_name is not null and phone is not null) then
    perform private.fail('profile_incomplete');
  end if;

  if v_current is null or p_price_list_id is distinct from v_current then
    perform private.fail('price_changed', coalesce(v_current::text, ''));
  end if;
  select * into v_list from public.price_lists where id = v_current;

  select * into v_address from public.addresses
  where id = p_address_id and customer_id = v_uid and deleted_at is null;
  if not found then
    perform private.fail('address_not_found');
  end if;

  select z.* into v_zone from public.zones z
  join public.branches b on b.id = z.branch_id and b.active
  where z.id = v_address.zone_id and z.active;
  if not found then
    perform private.fail('zone_unavailable');
  end if;

  if not exists (select 1 from public.services where id = p_service_id and active) then
    perform private.fail('service_unavailable');
  end if;

  -- Lock the slot so two bookings cannot take the last place.
  select * into v_slot from public.time_slots
  where id = p_slot_id and active and branch_id = v_zone.branch_id
  for update;
  if not found
     or p_pickup_date is null
     or extract(dow from p_pickup_date) <> v_slot.weekday
     or p_pickup_date > v_now::date + 30
     or p_pickup_date + v_slot.starts_at <= v_now then
    perform private.fail('slot_unavailable');
  end if;
  if (select count(*) from public.orders o
      where o.pickup_slot_id = p_slot_id and o.pickup_date = p_pickup_date
        and o.status <> 'cancelled') >= v_slot.capacity then
    perform private.fail('slot_full');
  end if;

  if jsonb_typeof(p_items) is distinct from 'array'
     or jsonb_array_length(p_items) not between 1 and 100 then
    perform private.fail('invalid_items');
  end if;
  if exists (select 1 from jsonb_to_recordset(p_items) as x(item_type_id uuid, quantity integer)
             where x.quantity is null or x.quantity not between 1 and 200
                or x.item_type_id is null) then
    perform private.fail('invalid_items');
  end if;

  with basket as (
    select x.item_type_id, sum(x.quantity)::integer as quantity
    from jsonb_to_recordset(p_items) as x(item_type_id uuid, quantity integer)
    group by x.item_type_id
  )
  select count(*), count(e.id),
         sum(e.price_halalas::bigint * b.quantity),
         jsonb_agg(jsonb_build_object('item_type_id', b.item_type_id, 'quantity', b.quantity,
                                      'unit_price_halalas', e.price_halalas))
  into v_requested, v_priced, v_subtotal, v_estimate
  from basket b
  left join public.price_list_entries e
    on e.price_list_id = v_current and e.service_id = p_service_id
   and e.item_type_id = b.item_type_id
   and exists (select 1 from public.item_types t where t.id = e.item_type_id and t.active);

  if v_priced <> v_requested then
    perform private.fail('item_not_offered');
  end if;

  insert into public.orders (
    id, customer_id, branch_id, zone_id, service_id, price_list_id, pickup_date,
    pickup_slot_id, address, notes, payment_method, estimate,
    estimated_total_halalas, delivery_fee_halalas, total_halalas)
  values (
    p_order_id, v_uid, v_zone.branch_id, v_zone.id, p_service_id, v_current, p_pickup_date,
    p_slot_id,
    jsonb_build_object('district', v_address.district, 'street', v_address.street,
                       'building', v_address.building, 'notes', v_address.notes,
                       'latitude', v_address.latitude, 'longitude', v_address.longitude),
    p_notes, p_payment_method, v_estimate,
    v_subtotal + v_list.delivery_fee_halalas, v_list.delivery_fee_halalas,
    v_subtotal + v_list.delivery_fee_halalas)
  returning * into v_order;

  insert into public.order_events (order_id, to_status, actor_id)
  values (v_order.id, 'booked', v_uid);
  perform private.enqueue('order_status_changed', 'status:' || v_order.id || ':booked',
                          jsonb_build_object('order_id', v_order.id, 'status', 'booked'));

  return jsonb_build_object('order_id', v_order.id, 'order_number', v_order.order_number,
                            'total_halalas', v_order.estimated_total_halalas);
end;
$$;

create function private.cancel_order(p_order_id uuid, p_reason text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := private.require_user();
  v_order public.orders := private.lock_order(p_order_id);
begin
  if v_order.customer_id <> v_uid then
    perform private.require_branch_role(v_order.branch_id, 'branch_manager', 'dispatcher');
  end if;
  if v_order.status = 'cancelled' then
    return;
  end if;

  perform private.set_order_status(p_order_id, 'cancelled', p_reason);
  update public.orders set cancel_reason = p_reason where id = p_order_id;
  perform private.end_jobs(p_order_id, 'pickup', 'cancelled');
end;
$$;

create function private.confirm_order(p_order_id uuid, p_revision integer)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := private.require_user();
  v_order public.orders := private.lock_order(p_order_id);
  v_snapshot jsonb;
begin
  if v_order.customer_id <> v_uid then
    perform private.fail('not_allowed');
  end if;
  if exists (select 1 from public.confirmations
             where order_id = p_order_id and revision = p_revision)
     and v_order.confirmed_revision = p_revision
     and v_order.items_revision = p_revision then
    return;
  end if;
  if v_order.status <> 'awaiting_confirmation' then
    perform private.fail('invalid_status');
  end if;
  if p_revision is distinct from v_order.items_revision then
    perform private.fail('stale_revision', v_order.items_revision::text);
  end if;

  select jsonb_build_object(
    'delivery_fee_halalas', v_order.delivery_fee_halalas,
    'subtotal_halalas', v_order.subtotal_halalas,
    'total_halalas', v_order.total_halalas,
    'items', jsonb_agg(jsonb_build_object(
      'item_id', i.id,
      'item_type_id', i.item_type_id,
      'unit_price_halalas', i.unit_price_halalas,
      'conditions', i.conditions,
      'condition_note', i.condition_note,
      'photos', (
        select jsonb_agg(jsonb_build_object('photo_id', p.id, 'view_no', p.view_no,
                                            'version', p.version) order by p.view_no)
        from (select distinct on (view_no) id, view_no, version
              from public.item_photos where item_id = i.id
              order by view_no, version desc) p)
    ) order by i.created_at, i.id))
  into v_snapshot
  from public.order_items i
  where i.order_id = p_order_id and i.removed_at is null and i.returned_at is null;

  insert into public.confirmations (order_id, revision, total_halalas, snapshot, confirmed_by)
  values (p_order_id, p_revision, v_order.total_halalas, v_snapshot, v_uid);
  update public.orders set confirmed_revision = p_revision where id = p_order_id;
  perform private.set_order_status(p_order_id, 'confirmed');
end;
$$;

create function private.request_correction(p_order_id uuid, p_note text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := private.require_user();
  v_order public.orders := private.lock_order(p_order_id);
begin
  -- The customer, or whoever lists the items.
  if v_order.customer_id <> v_uid
     and not private.works_in(v_order.branch_id, 'branch_manager')
     and not (v_order.capture_route = 'door' and private.has_active_job(p_order_id, 'pickup'))
     and not (v_order.capture_route = 'laundry'
              and private.works_in(v_order.branch_id, 'laundry_staff')) then
    perform private.fail('not_allowed');
  end if;
  if v_order.status = 'itemizing' then
    return;
  end if;
  if v_order.status <> 'awaiting_confirmation' then
    perform private.fail('invalid_status');
  end if;
  perform private.set_order_status(p_order_id, 'itemizing', left(p_note, 500));
end;
$$;

-- Applies a decision on one item. The order's confirmation stays valid.
create function private.apply_issue_decision(p_issue_id uuid, p_decision public.issue_decision)
returns void
language plpgsql
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_issue public.item_issues;
  v_order public.orders;
  v_excess integer;
  v_part integer;
  v_refund_id uuid;
  v_payment record;
begin
  select * into v_issue from public.item_issues where id = p_issue_id;
  v_order := private.lock_order(v_issue.order_id);
  select * into v_issue from public.item_issues where id = p_issue_id for update;

  if v_issue.decision is not null then
    if v_issue.decision = p_decision then
      return;
    end if;
    perform private.fail('already_decided');
  end if;

  update public.item_issues
  set decision = p_decision, decided_by = v_uid, decided_at = now()
  where id = p_issue_id;

  if p_decision <> 'return' then
    return;
  end if;

  update public.order_items set returned_at = now() where id = v_issue.item_id;
  perform private.recalculate_totals(v_order.id);
  select * into v_order from public.orders where id = v_order.id;

  -- Refund whatever was paid above the new total.
  v_excess := private.net_paid(v_order.id) - v_order.total_halalas;
  for v_payment in
    select p.id, p.amount_halalas - coalesce((
             select sum(r.amount_halalas) from public.refunds r
             where r.payment_id = p.id and r.status <> 'failed'), 0)::integer as left_over
    from public.payments p
    where p.order_id = v_order.id and p.status = 'paid'
    order by p.paid_at desc
  loop
    exit when v_excess <= 0;
    v_part := least(v_excess, v_payment.left_over);
    continue when v_part <= 0;
    insert into public.refunds (order_id, payment_id, issue_id, amount_halalas)
    values (v_order.id, v_payment.id, p_issue_id, v_part)
    returning id into v_refund_id;
    perform private.enqueue('refund_requested', 'refund:' || v_refund_id,
                            jsonb_build_object('refund_id', v_refund_id));
    v_excess := v_excess - v_part;
  end loop;
end;
$$;

create function private.decide_issue(p_issue_id uuid, p_decision public.issue_decision)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := private.require_user();
begin
  if not exists (
    select 1 from public.item_issues i join public.orders o on o.id = i.order_id
    where i.id = p_issue_id and o.customer_id = v_uid
  ) then
    perform private.fail('not_allowed');
  end if;
  if p_decision is null or p_decision = 'found' then
    perform private.fail('invalid_decision');
  end if;
  perform private.apply_issue_decision(p_issue_id, p_decision);
end;
$$;

create function private.issue_delivery_code(p_order_id uuid)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := private.require_user();
  v_order public.orders := private.lock_order(p_order_id);
  v_bytes bytea := extensions.gen_random_bytes(4);
  v_code text;
begin
  if v_order.customer_id <> v_uid then
    perform private.fail('not_allowed');
  end if;
  if v_order.status not in ('ready', 'out_for_delivery') then
    perform private.fail('invalid_status');
  end if;

  v_code := lpad(((
      (get_byte(v_bytes, 0)::bigint << 24) + (get_byte(v_bytes, 1) << 16)
      + (get_byte(v_bytes, 2) << 8) + get_byte(v_bytes, 3)
    ) % 1000000)::text, 6, '0');

  insert into private.delivery_codes (order_id, code_hash)
  values (p_order_id, extensions.crypt(v_code, extensions.gen_salt('bf')))
  on conflict (order_id) do update
    set code_hash = excluded.code_hash, attempts = 0, created_at = now();

  return v_code;
end;
$$;

create function private.file_complaint(p_id uuid, p_order_id uuid, p_message text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := private.require_user();
begin
  if not exists (select 1 from public.orders where id = p_order_id and customer_id = v_uid) then
    perform private.fail('not_allowed');
  end if;
  insert into public.complaints (id, order_id, customer_id, message)
  values (p_id, p_order_id, v_uid, p_message)
  on conflict (id) do nothing;
end;
$$;

create function private.close_complaint(p_id uuid, p_response text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_branch uuid;
begin
  perform private.require_user();
  select o.branch_id into v_branch
  from public.complaints c join public.orders o on o.id = c.order_id where c.id = p_id;
  if not found then
    perform private.fail('not_allowed');
  end if;
  perform private.require_branch_role(v_branch, 'branch_manager');
  update public.complaints
  set response = p_response, closed_at = now()
  where id = p_id and closed_at is null;
end;
$$;

-- Dispatch and rider -----------------------------------------------------

create function private.assign_rider(p_order_id uuid, p_rider_id uuid, p_kind public.job_kind)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_order public.orders;
begin
  perform private.require_user();
  v_order := private.lock_order(p_order_id);
  perform private.require_branch_role(v_order.branch_id, 'branch_manager', 'dispatcher');

  if not exists (select 1 from public.staff_members
                 where user_id = p_rider_id and role = 'rider' and active
                   and branch_id = v_order.branch_id) then
    perform private.fail('invalid_rider');
  end if;
  if (p_kind = 'pickup' and v_order.status not in ('booked', 'rider_assigned'))
     or (p_kind = 'delivery'
         and v_order.status not in ('processing', 'ready', 'out_for_delivery')) then
    perform private.fail('invalid_status');
  end if;

  if exists (select 1 from public.rider_jobs
             where order_id = p_order_id and kind = p_kind and status = 'active'
               and rider_id = p_rider_id) then
    return;
  end if;

  perform private.end_jobs(p_order_id, p_kind, 'cancelled');
  insert into public.rider_jobs (order_id, rider_id, kind)
  values (p_order_id, p_rider_id, p_kind);
  perform private.enqueue('job_assigned',
                          'job:' || p_order_id || ':' || p_kind || ':' || gen_random_uuid(),
                          jsonb_build_object('order_id', p_order_id, 'rider_id', p_rider_id));

  if v_order.status = 'booked' then
    perform private.set_order_status(p_order_id, 'rider_assigned');
  end if;
end;
$$;

-- Door route: the rider starts at the door. Sealed bags: laundry staff start after receipt.
create function private.start_itemizing(p_order_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_order public.orders;
begin
  perform private.require_user();
  v_order := private.lock_order(p_order_id);

  if v_order.capture_route = 'laundry' then
    perform private.require_branch_role(v_order.branch_id, 'branch_manager', 'laundry_staff');
  elsif not private.has_active_job(p_order_id, 'pickup') then
    perform private.fail('not_allowed');
  end if;
  if v_order.status = 'itemizing' then
    return;
  end if;

  if v_order.capture_route is null then
    if v_order.status <> 'rider_assigned' then
      perform private.fail('invalid_status');
    end if;
    update public.orders set capture_route = 'door' where id = p_order_id;
  end if;
  perform private.set_order_status(p_order_id, 'itemizing');
end;
$$;

-- The rider takes a large order in sealed bags. p_bags: [{id, seal_code}]
create function private.receive_bags(p_order_id uuid, p_bags jsonb)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_order public.orders;
begin
  perform private.require_user();
  v_order := private.lock_order(p_order_id);
  if not private.has_active_job(p_order_id, 'pickup') then
    perform private.fail('not_allowed');
  end if;
  if v_order.status <> 'rider_assigned' or v_order.capture_route = 'door' then
    perform private.fail('invalid_status');
  end if;
  if jsonb_typeof(p_bags) is distinct from 'array' or jsonb_array_length(p_bags) = 0 then
    perform private.fail('invalid_items');
  end if;

  update public.orders set capture_route = 'laundry' where id = p_order_id;
  insert into public.bags (id, order_id, seal_code)
  select b.id, p_order_id, private.normalise_digits(b.seal_code)
  from jsonb_to_recordset(p_bags) as b(id uuid, seal_code text)
  on conflict (id) do nothing;
end;
$$;

create function private.send_out_for_delivery(p_order_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_order public.orders;
begin
  perform private.require_user();
  v_order := private.lock_order(p_order_id);
  if not private.has_active_job(p_order_id, 'delivery') then
    perform private.require_branch_role(v_order.branch_id, 'branch_manager', 'dispatcher');
  end if;
  if v_order.status = 'out_for_delivery' then
    return;
  end if;
  if not exists (select 1 from public.rider_jobs
                 where order_id = p_order_id and kind = 'delivery' and status = 'active') then
    perform private.fail('rider_required');
  end if;
  perform private.set_order_status(p_order_id, 'out_for_delivery');
end;
$$;

-- Returns {ok, code} instead of raising, so failed attempts are still counted.
create function private.complete_delivery(p_order_id uuid, p_code text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_order public.orders;
  v_code private.delivery_codes;
begin
  perform private.require_user();
  v_order := private.lock_order(p_order_id);

  if v_order.status = 'delivered' and exists (
       select 1 from public.rider_jobs
       where order_id = p_order_id and kind = 'delivery' and status = 'completed'
         and rider_id = auth.uid()) then
    return jsonb_build_object('ok', true);
  end if;
  if not private.has_active_job(p_order_id, 'delivery') then
    perform private.fail('not_allowed');
  end if;
  if v_order.status <> 'out_for_delivery' then
    perform private.fail('invalid_status');
  end if;
  if private.net_paid(p_order_id) < v_order.total_halalas then
    return jsonb_build_object('ok', false, 'code', 'payment_required');
  end if;

  select * into v_code from private.delivery_codes where order_id = p_order_id for update;
  if not found then
    return jsonb_build_object('ok', false, 'code', 'code_not_issued');
  end if;
  if v_code.attempts >= 5 then
    return jsonb_build_object('ok', false, 'code', 'too_many_attempts');
  end if;
  if extensions.crypt(coalesce(private.normalise_digits(p_code), ''), v_code.code_hash)
     <> v_code.code_hash then
    update private.delivery_codes set attempts = attempts + 1 where id = v_code.id;
    return jsonb_build_object('ok', false, 'code', 'wrong_code');
  end if;

  perform private.set_order_status(p_order_id, 'delivered');
  perform private.end_jobs(p_order_id, 'delivery', 'completed');
  return jsonb_build_object('ok', true);
end;
$$;

-- The amount is always what is still owed; the caller never supplies it.
create function private.record_cash_payment(p_payment_id uuid, p_order_id uuid)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_order public.orders;
  v_due integer;
  v_existing public.payments;
begin
  perform private.require_user();
  v_order := private.lock_order(p_order_id);
  if not private.has_active_job(p_order_id, 'delivery') then
    perform private.require_branch_role(v_order.branch_id, 'branch_manager');
  end if;

  select * into v_existing from public.payments where id = p_payment_id;
  if found then
    if v_existing.order_id <> p_order_id then
      perform private.fail('not_allowed');
    end if;
    return v_existing.amount_halalas;
  end if;

  if v_order.status not in ('ready', 'out_for_delivery') then
    perform private.fail('invalid_status');
  end if;
  v_due := v_order.total_halalas - private.net_paid(p_order_id);
  if v_due <= 0 then
    perform private.fail('nothing_due');
  end if;

  insert into public.payments (id, order_id, method, status, amount_halalas, recorded_by, paid_at)
  values (p_payment_id, p_order_id, 'cash', 'paid', v_due, auth.uid(), now());
  return v_due;
end;
$$;

-- Items ------------------------------------------------------------------

create function private.upsert_item(
  p_item_id uuid, p_order_id uuid, p_item_type_id uuid,
  p_conditions text[], p_condition_note text, p_bag_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_order public.orders;
  v_item public.order_items;
  v_price integer;
  v_conditions text[] := coalesce(p_conditions, '{}');
begin
  perform private.require_user();
  v_order := private.lock_order(p_order_id);
  perform private.require_item_worker(v_order);

  select e.price_halalas into v_price from public.price_list_entries e
  where e.price_list_id = v_order.price_list_id and e.service_id = v_order.service_id
    and e.item_type_id = p_item_type_id;
  if not found then
    perform private.fail('item_not_offered');
  end if;
  if p_bag_id is not null and not exists (
       select 1 from public.bags where id = p_bag_id and order_id = p_order_id) then
    perform private.fail('not_found');
  end if;

  select * into v_item from public.order_items where id = p_item_id;
  if not found then
    insert into public.order_items (id, order_id, item_type_id, bag_id, unit_price_halalas,
                                    conditions, condition_note, created_by)
    values (p_item_id, p_order_id, p_item_type_id, p_bag_id, v_price,
            v_conditions, p_condition_note, auth.uid());
  elsif v_item.order_id <> p_order_id then
    perform private.fail('not_allowed');
  elsif v_item.item_type_id = p_item_type_id and v_item.conditions = v_conditions
        and v_item.condition_note is not distinct from p_condition_note
        and v_item.bag_id is not distinct from p_bag_id and v_item.removed_at is null then
    return;
  else
    update public.order_items
    set item_type_id = p_item_type_id, unit_price_halalas = v_price, bag_id = p_bag_id,
        conditions = v_conditions, condition_note = p_condition_note, removed_at = null
    where id = p_item_id;
  end if;

  perform private.bump_revision(p_order_id);
end;
$$;

-- The row and its photos are kept.
create function private.remove_item(p_item_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_order public.orders;
  v_order_id uuid;
begin
  perform private.require_user();
  select order_id into v_order_id from public.order_items where id = p_item_id;
  if not found then
    perform private.fail('not_allowed');
  end if;
  v_order := private.lock_order(v_order_id);
  perform private.require_item_worker(v_order);

  update public.order_items set removed_at = now() where id = p_item_id and removed_at is null;
  if found then
    perform private.bump_revision(v_order_id);
  end if;
end;
$$;

-- Call after uploading to item-photos/{order_id}/{item_id}/{photo_id}.jpg
create function private.register_item_photo(p_photo_id uuid, p_item_id uuid, p_view_no smallint)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_order public.orders;
  v_item public.order_items;
  v_existing public.item_photos;
  v_path text;
  v_version integer;
begin
  perform private.require_user();
  select * into v_item from public.order_items where id = p_item_id;
  if not found then
    perform private.fail('not_allowed');
  end if;
  v_order := private.lock_order(v_item.order_id);

  -- Only the assigned rider or that branch's laundry staff add pickup photos.
  if not ((v_order.capture_route = 'door' and private.has_active_job(v_order.id, 'pickup'))
          or (v_order.capture_route = 'laundry'
              and private.has_role('laundry_staff')
              and private.staff_branch() = v_order.branch_id)) then
    perform private.fail('not_allowed');
  end if;

  select * into v_existing from public.item_photos where id = p_photo_id;
  if found then
    if v_existing.item_id <> p_item_id then
      perform private.fail('not_allowed');
    end if;
    return v_existing.version;
  end if;

  if v_order.status <> 'itemizing' then
    perform private.fail('invalid_status');
  end if;
  v_path := v_order.id || '/' || p_item_id || '/' || p_photo_id || '.jpg';
  if not exists (select 1 from storage.objects
                 where bucket_id = 'item-photos' and name = v_path) then
    perform private.fail('photo_missing');
  end if;

  select coalesce(max(version), 0) + 1 into v_version
  from public.item_photos where item_id = p_item_id and view_no = coalesce(p_view_no, 1);

  insert into public.item_photos (id, order_id, item_id, view_no, version, storage_path, uploaded_by)
  values (p_photo_id, v_order.id, p_item_id, coalesce(p_view_no, 1), v_version, v_path, auth.uid());
  perform private.bump_revision(v_order.id);
  return v_version;
end;
$$;

create function private.submit_items(p_order_id uuid)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_order public.orders;
begin
  perform private.require_user();
  v_order := private.lock_order(p_order_id);
  if v_order.status = 'awaiting_confirmation' then
    -- Repeat of a successful call: check the caller, change nothing.
    v_order.status := 'itemizing';
    perform private.require_item_worker(v_order);
    return v_order.items_revision;
  end if;
  perform private.require_item_worker(v_order);

  if not exists (select 1 from public.order_items
                 where order_id = p_order_id and removed_at is null) then
    perform private.fail('no_items');
  end if;
  if exists (select 1 from public.order_items i
             where i.order_id = p_order_id and i.removed_at is null
               and not exists (select 1 from public.item_photos p where p.item_id = i.id)) then
    perform private.fail('photo_missing');
  end if;

  perform private.set_order_status(p_order_id, 'awaiting_confirmation');
  return v_order.items_revision;
end;
$$;

-- Holds one item. The rest of the order carries on.
create function private.report_issue(
  p_issue_id uuid, p_item_id uuid, p_kind public.issue_kind, p_note text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_order public.orders;
  v_item public.order_items;
begin
  perform private.require_user();
  select * into v_item from public.order_items
  where id = p_item_id and removed_at is null and returned_at is null;
  if not found then
    perform private.fail('not_allowed');
  end if;
  v_order := private.lock_order(v_item.order_id);
  if not private.has_active_job(v_order.id, 'pickup') then
    perform private.require_branch_role(v_order.branch_id, 'branch_manager', 'laundry_staff');
  end if;

  if exists (select 1 from public.item_issues where id = p_issue_id and item_id = p_item_id) then
    return;
  end if;
  if v_order.status not in ('confirmed', 'received', 'processing', 'ready') then
    perform private.fail('invalid_status');
  end if;
  if exists (select 1 from public.item_issues where item_id = p_item_id and decision is null) then
    perform private.fail('item_on_hold');
  end if;

  insert into public.item_issues (id, order_id, item_id, kind, note, reported_by)
  values (p_issue_id, v_order.id, p_item_id, p_kind, p_note, auth.uid());
  if v_order.status = 'ready' then
    perform private.set_order_status(v_order.id, 'processing', 'item on hold');
  end if;
  perform private.enqueue('issue_reported', 'issue:' || p_issue_id,
                          jsonb_build_object('order_id', v_order.id, 'issue_id', p_issue_id));
end;
$$;

-- Call after uploading to issue-photos/{order_id}/{issue_id}/{photo_id}.jpg
create function private.register_issue_photo(p_photo_id uuid, p_issue_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_issue public.item_issues;
  v_order public.orders;
  v_path text;
begin
  perform private.require_user();
  select * into v_issue from public.item_issues where id = p_issue_id for update;
  if not found then
    perform private.fail('not_allowed');
  end if;
  select * into v_order from public.orders where id = v_issue.order_id;
  if not private.has_active_job(v_order.id, 'pickup') then
    perform private.require_branch_role(v_order.branch_id, 'branch_manager', 'laundry_staff');
  end if;

  v_path := v_order.id || '/' || p_issue_id || '/' || p_photo_id || '.jpg';
  if v_path = any (v_issue.photo_paths) then
    return;
  end if;
  if v_issue.decision is not null then
    perform private.fail('already_decided');
  end if;
  if not exists (select 1 from storage.objects
                 where bucket_id = 'issue-photos' and name = v_path) then
    perform private.fail('photo_missing');
  end if;
  update public.item_issues set photo_paths = photo_paths || v_path where id = p_issue_id;
end;
$$;

-- A missing item turned up.
create function private.resolve_issue(p_issue_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_branch uuid;
  v_kind public.issue_kind;
begin
  perform private.require_user();
  select o.branch_id, i.kind into v_branch, v_kind
  from public.item_issues i join public.orders o on o.id = i.order_id
  where i.id = p_issue_id;
  if not found then
    perform private.fail('not_allowed');
  end if;
  perform private.require_branch_role(v_branch, 'branch_manager', 'laundry_staff');
  if v_kind <> 'missing' then
    perform private.fail('invalid_decision');
  end if;
  perform private.apply_issue_decision(p_issue_id, 'found');
end;
$$;

-- Laundry floor ----------------------------------------------------------

create function private.floor_step(p_order_id uuid, p_to public.order_status)
returns void
language plpgsql
set search_path = ''
as $$
declare
  v_order public.orders;
begin
  perform private.require_user();
  v_order := private.lock_order(p_order_id);
  perform private.require_branch_role(v_order.branch_id, 'branch_manager', 'laundry_staff');
  if v_order.status = p_to then
    return;
  end if;
  -- A ready order goes back to processing only through a reported issue.
  if p_to = 'processing' and v_order.status = 'ready' then
    perform private.fail('invalid_status');
  end if;
  perform private.set_order_status(p_order_id, p_to);
  if p_to = 'received' then
    perform private.end_jobs(p_order_id, 'pickup', 'completed');
  end if;
end;
$$;

create function private.mark_received(p_order_id uuid) returns void
language sql security definer set search_path = ''
as $$ select private.floor_step(p_order_id, 'received'); $$;

create function private.start_processing(p_order_id uuid) returns void
language sql security definer set search_path = ''
as $$ select private.floor_step(p_order_id, 'processing'); $$;

create function private.mark_ready(p_order_id uuid) returns void
language sql security definer set search_path = ''
as $$ select private.floor_step(p_order_id, 'ready'); $$;

-- Laundry staff read orders only through these: no name, phone or address.
create function private.staff_order_queue()
returns table (
  order_id uuid, order_number text, status public.order_status,
  capture_route public.capture_route, service_id uuid, pickup_date date,
  items_count bigint, open_issues bigint, items_revision integer, updated_at timestamptz)
language sql
stable
security definer
set search_path = ''
as $$
  select o.id, o.order_number, o.status, o.capture_route, o.service_id, o.pickup_date,
         (select count(*) from public.order_items i
          where i.order_id = o.id and i.removed_at is null and i.returned_at is null),
         (select count(*) from public.item_issues s
          where s.order_id = o.id and s.decision is null),
         o.items_revision, o.updated_at
  from public.orders o
  where private.works_in(o.branch_id, 'branch_manager', 'laundry_staff')
    and o.status not in ('delivered', 'cancelled')
  order by o.pickup_date, o.created_at;
$$;

create function private.staff_order_detail(p_order_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_order public.orders;
begin
  select * into v_order from public.orders where id = p_order_id;
  if not found
     or not private.works_in(v_order.branch_id, 'branch_manager', 'laundry_staff') then
    perform private.fail('not_allowed');
  end if;

  return jsonb_build_object(
    'order_id', v_order.id,
    'order_number', v_order.order_number,
    'status', v_order.status,
    'capture_route', v_order.capture_route,
    'service_id', v_order.service_id,
    'items_revision', v_order.items_revision,
    'bags', coalesce((select jsonb_agg(to_jsonb(b) order by b.seal_code)
                      from public.bags b where b.order_id = v_order.id), '[]'),
    'items', coalesce((select jsonb_agg(to_jsonb(i) - 'unit_price_halalas' - 'created_by'
                                        order by i.created_at, i.id)
                       from public.order_items i
                       where i.order_id = v_order.id and i.removed_at is null), '[]'),
    'photos', coalesce((select jsonb_agg(to_jsonb(p) - 'uploaded_by' order by p.item_id, p.view_no, p.version)
                        from public.item_photos p where p.order_id = v_order.id), '[]'),
    'issues', coalesce((select jsonb_agg(to_jsonb(s) - 'reported_by' - 'decided_by' order by s.created_at)
                        from public.item_issues s where s.order_id = v_order.id), '[]'));
end;
$$;

-- Owner sees every branch, a manager their own.
create function private.report_summary(p_from date, p_to date)
returns table (
  branch_id uuid, orders_booked bigint, orders_delivered bigint,
  orders_cancelled bigint, delivered_total_halalas bigint)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if not private.has_role('owner', 'branch_manager') then
    perform private.fail('not_allowed');
  end if;
  return query
    select o.branch_id,
           count(*),
           count(*) filter (where o.status = 'delivered'),
           count(*) filter (where o.status = 'cancelled'),
           coalesce(sum(o.total_halalas) filter (where o.status = 'delivered'), 0)::bigint
    from public.orders o
    where private.works_in(o.branch_id, 'branch_manager')
      and (o.created_at at time zone 'Asia/Riyadh')::date between p_from and p_to
    group by o.branch_id;
end;
$$;

-- Public API: thin wrappers ----------------------------------------------

create function public.book_order(
  p_order_id uuid, p_service_id uuid, p_items jsonb, p_address_id uuid, p_slot_id uuid,
  p_pickup_date date, p_price_list_id uuid, p_payment_method public.payment_method,
  p_notes text default null)
returns jsonb language sql set search_path = ''
as $$ select private.book_order(p_order_id, p_service_id, p_items, p_address_id, p_slot_id,
                                p_pickup_date, p_price_list_id, p_payment_method, p_notes); $$;

create function public.cancel_order(p_order_id uuid, p_reason text default null)
returns void language sql set search_path = ''
as $$ select private.cancel_order(p_order_id, p_reason); $$;

create function public.confirm_order(p_order_id uuid, p_revision integer)
returns void language sql set search_path = ''
as $$ select private.confirm_order(p_order_id, p_revision); $$;

create function public.request_correction(p_order_id uuid, p_note text default null)
returns void language sql set search_path = ''
as $$ select private.request_correction(p_order_id, p_note); $$;

create function public.decide_issue(p_issue_id uuid, p_decision public.issue_decision)
returns void language sql set search_path = ''
as $$ select private.decide_issue(p_issue_id, p_decision); $$;

create function public.issue_delivery_code(p_order_id uuid)
returns text language sql set search_path = ''
as $$ select private.issue_delivery_code(p_order_id); $$;

create function public.file_complaint(p_id uuid, p_order_id uuid, p_message text)
returns void language sql set search_path = ''
as $$ select private.file_complaint(p_id, p_order_id, p_message); $$;

create function public.close_complaint(p_id uuid, p_response text)
returns void language sql set search_path = ''
as $$ select private.close_complaint(p_id, p_response); $$;

create function public.assign_rider(p_order_id uuid, p_rider_id uuid, p_kind public.job_kind)
returns void language sql set search_path = ''
as $$ select private.assign_rider(p_order_id, p_rider_id, p_kind); $$;

create function public.start_itemizing(p_order_id uuid)
returns void language sql set search_path = ''
as $$ select private.start_itemizing(p_order_id); $$;

create function public.receive_bags(p_order_id uuid, p_bags jsonb)
returns void language sql set search_path = ''
as $$ select private.receive_bags(p_order_id, p_bags); $$;

create function public.send_out_for_delivery(p_order_id uuid)
returns void language sql set search_path = ''
as $$ select private.send_out_for_delivery(p_order_id); $$;

create function public.complete_delivery(p_order_id uuid, p_code text)
returns jsonb language sql set search_path = ''
as $$ select private.complete_delivery(p_order_id, p_code); $$;

create function public.record_cash_payment(p_payment_id uuid, p_order_id uuid)
returns integer language sql set search_path = ''
as $$ select private.record_cash_payment(p_payment_id, p_order_id); $$;

create function public.upsert_item(
  p_item_id uuid, p_order_id uuid, p_item_type_id uuid,
  p_conditions text[] default '{}', p_condition_note text default null, p_bag_id uuid default null)
returns void language sql set search_path = ''
as $$ select private.upsert_item(p_item_id, p_order_id, p_item_type_id,
                                 p_conditions, p_condition_note, p_bag_id); $$;

create function public.remove_item(p_item_id uuid)
returns void language sql set search_path = ''
as $$ select private.remove_item(p_item_id); $$;

create function public.register_item_photo(p_photo_id uuid, p_item_id uuid, p_view_no smallint default 1)
returns integer language sql set search_path = ''
as $$ select private.register_item_photo(p_photo_id, p_item_id, p_view_no); $$;

create function public.submit_items(p_order_id uuid)
returns integer language sql set search_path = ''
as $$ select private.submit_items(p_order_id); $$;

create function public.report_issue(
  p_issue_id uuid, p_item_id uuid, p_kind public.issue_kind, p_note text default null)
returns void language sql set search_path = ''
as $$ select private.report_issue(p_issue_id, p_item_id, p_kind, p_note); $$;

create function public.register_issue_photo(p_photo_id uuid, p_issue_id uuid)
returns void language sql set search_path = ''
as $$ select private.register_issue_photo(p_photo_id, p_issue_id); $$;

create function public.resolve_issue(p_issue_id uuid)
returns void language sql set search_path = ''
as $$ select private.resolve_issue(p_issue_id); $$;

create function public.mark_received(p_order_id uuid)
returns void language sql set search_path = ''
as $$ select private.mark_received(p_order_id); $$;

create function public.start_processing(p_order_id uuid)
returns void language sql set search_path = ''
as $$ select private.start_processing(p_order_id); $$;

create function public.mark_ready(p_order_id uuid)
returns void language sql set search_path = ''
as $$ select private.mark_ready(p_order_id); $$;

create function public.staff_order_queue()
returns table (
  order_id uuid, order_number text, status public.order_status,
  capture_route public.capture_route, service_id uuid, pickup_date date,
  items_count bigint, open_issues bigint, items_revision integer, updated_at timestamptz)
language sql stable set search_path = ''
as $$ select * from private.staff_order_queue(); $$;

create function public.staff_order_detail(p_order_id uuid)
returns jsonb language sql stable set search_path = ''
as $$ select private.staff_order_detail(p_order_id); $$;

create function public.report_summary(p_from date, p_to date)
returns table (
  branch_id uuid, orders_booked bigint, orders_delivered bigint,
  orders_cancelled bigint, delivered_total_halalas bigint)
language sql stable set search_path = ''
as $$ select * from private.report_summary(p_from, p_to); $$;

-- Grant signed-in users the public wrappers and the checked functions behind them.
do $$
declare
  v_name text;
  v_function regprocedure;
begin
  foreach v_name in array array[
    'book_order', 'cancel_order', 'confirm_order', 'request_correction', 'decide_issue',
    'issue_delivery_code', 'file_complaint', 'close_complaint', 'assign_rider',
    'start_itemizing', 'receive_bags', 'send_out_for_delivery', 'complete_delivery',
    'record_cash_payment', 'upsert_item', 'remove_item', 'register_item_photo',
    'submit_items', 'report_issue', 'register_issue_photo', 'resolve_issue',
    'mark_received', 'start_processing', 'mark_ready', 'staff_order_queue',
    'staff_order_detail', 'report_summary']
  loop
    for v_function in
      select p.oid::regprocedure from pg_catalog.pg_proc p
      where p.proname = v_name
        and p.pronamespace in ('public'::regnamespace, 'private'::regnamespace)
    loop
      execute format('revoke execute on function %s from public, anon', v_function);
      execute format('grant execute on function %s to authenticated', v_function);
    end loop;
  end loop;
end;
$$;
