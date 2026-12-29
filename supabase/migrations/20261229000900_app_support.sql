-- What the apps need beyond the core workflow: count-only items, free pickup
-- windows, turnaround times and account deletion.

alter table public.services add column turnaround_hours integer check (turnaround_hours > 0);

-- Private clothing may be counted without a photo.
alter table public.order_items add column count_only boolean not null default false;

drop function public.upsert_item(uuid, uuid, uuid, text[], text, uuid);
drop function private.upsert_item(uuid, uuid, uuid, text[], text, uuid);

create function private.upsert_item(
  p_item_id uuid, p_order_id uuid, p_item_type_id uuid,
  p_conditions text[], p_condition_note text, p_bag_id uuid, p_count_only boolean)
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
  v_count_only boolean := coalesce(p_count_only, false);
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
                                    conditions, condition_note, count_only, created_by)
    values (p_item_id, p_order_id, p_item_type_id, p_bag_id, v_price,
            v_conditions, p_condition_note, v_count_only, auth.uid());
  elsif v_item.order_id <> p_order_id then
    perform private.fail('not_allowed');
  elsif v_item.item_type_id = p_item_type_id and v_item.conditions = v_conditions
        and v_item.condition_note is not distinct from p_condition_note
        and v_item.bag_id is not distinct from p_bag_id
        and v_item.count_only = v_count_only and v_item.removed_at is null then
    return;
  else
    update public.order_items
    set item_type_id = p_item_type_id, unit_price_halalas = v_price, bag_id = p_bag_id,
        conditions = v_conditions, condition_note = p_condition_note,
        count_only = v_count_only, removed_at = null
    where id = p_item_id;
  end if;

  perform private.bump_revision(p_order_id);
end;
$$;

create function public.upsert_item(
  p_item_id uuid, p_order_id uuid, p_item_type_id uuid,
  p_conditions text[] default '{}', p_condition_note text default null,
  p_bag_id uuid default null, p_count_only boolean default false)
returns void language sql set search_path = ''
as $$ select private.upsert_item(p_item_id, p_order_id, p_item_type_id,
                                 p_conditions, p_condition_note, p_bag_id, p_count_only); $$;

create or replace function private.submit_items(p_order_id uuid)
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
             where i.order_id = p_order_id and i.removed_at is null and not i.count_only
               and not exists (select 1 from public.item_photos p where p.item_id = i.id)) then
    perform private.fail('photo_missing');
  end if;

  perform private.set_order_status(p_order_id, 'awaiting_confirmation');
  return v_order.items_revision;
end;
$$;

-- The confirmation records which items the customer accepted without a photo.
create or replace function private.confirm_order(p_order_id uuid, p_revision integer)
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
      'count_only', i.count_only,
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

-- Pickup windows a customer can still choose, without exposing other orders.
create function private.available_slots(p_zone_id uuid, p_days integer)
returns table (pickup_date date, slot_id uuid, starts_at time, ends_at time, remaining integer)
language sql
stable
security definer
set search_path = ''
as $$
  select d.day, s.id, s.starts_at, s.ends_at, s.capacity - b.booked
  from public.zones z
  join public.time_slots s on s.branch_id = z.branch_id and s.active
  cross join lateral (
    select ((now() at time zone 'Asia/Riyadh')::date + n) as day
    from generate_series(0, least(greatest(coalesce(p_days, 7), 1), 30)) n) d
  cross join lateral (
    select count(*)::integer as booked from public.orders o
    where o.pickup_slot_id = s.id and o.pickup_date = d.day and o.status <> 'cancelled') b
  where z.id = p_zone_id and z.active
    and extract(dow from d.day) = s.weekday
    and d.day + s.starts_at > now() at time zone 'Asia/Riyadh'
    and b.booked < s.capacity
  order by d.day, s.starts_at;
$$;

create function public.available_slots(p_zone_id uuid, p_days integer default 7)
returns table (pickup_date date, slot_id uuid, starts_at time, ends_at time, remaining integer)
language sql stable set search_path = ''
as $$ select * from private.available_slots(p_zone_id, p_days); $$;

-- Removes the person, keeps the business record: orders, invoices and photos stay
-- without a name, phone number or address.
create function private.delete_account()
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := private.require_user();
begin
  -- Staff accounts are closed by the owner.
  if exists (select 1 from public.staff_members where user_id = v_uid and active) then
    perform private.fail('not_allowed');
  end if;
  perform 1 from public.profiles where id = v_uid for update;
  if exists (select 1 from public.orders
             where customer_id = v_uid and status not in ('delivered', 'cancelled'))
     or exists (select 1 from public.refunds r join public.orders o on o.id = r.order_id
                where o.customer_id = v_uid and r.status = 'pending') then
    perform private.fail('open_orders');
  end if;

  delete from public.device_tokens where user_id = v_uid;
  delete from public.addresses where customer_id = v_uid;
  update public.orders set address = '{}', notes = null where customer_id = v_uid;
  update public.profiles set full_name = null where id = v_uid;

  delete from auth.sessions where user_id = v_uid;
  delete from auth.identities where user_id = v_uid;
  -- The trigger on auth.users clears the profile's phone number too, so the
  -- number can register again as a new customer.
  update auth.users
  set phone = null, raw_user_meta_data = '{}', banned_until = now() + interval '100 years'
  where id = v_uid;

  insert into public.audit_log (actor_id, action, table_name, row_id)
  values (v_uid, 'ACCOUNT_DELETED', 'profiles', v_uid);
end;
$$;

create function public.delete_account()
returns void language sql set search_path = ''
as $$ select private.delete_account(); $$;

-- What is still to pay. The delivery rider needs the amount, not the payment records.
create function private.amount_due(p_order_id uuid)
returns integer
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_order public.orders;
begin
  if not (private.has_active_job(p_order_id, 'delivery') or private.can_view_money(p_order_id)) then
    perform private.fail('not_allowed');
  end if;
  select * into v_order from public.orders where id = p_order_id;
  return case when v_order.status = 'cancelled' then 0
              else greatest(v_order.total_halalas - private.net_paid(p_order_id), 0) end;
end;
$$;

create function public.amount_due(p_order_id uuid)
returns integer language sql stable set search_path = ''
as $$ select private.amount_due(p_order_id); $$;

revoke execute on function private.upsert_item, public.upsert_item,
  private.available_slots, public.available_slots,
  private.amount_due, public.amount_due,
  private.delete_account, public.delete_account from public, anon;
grant execute on function private.upsert_item, public.upsert_item,
  private.available_slots, public.available_slots,
  private.amount_due, public.amount_due,
  private.delete_account, public.delete_account to authenticated;
