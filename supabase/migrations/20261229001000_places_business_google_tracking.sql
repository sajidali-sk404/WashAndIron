-- Map pins and served areas, business customers, Google sign-in and order tracking for guests.

-- Served areas -------------------------------------------------------------

-- A circle on the map. Null means the area is chosen from the list instead.
alter table public.zones
  add column latitude numeric(9, 6) check (latitude between -90 and 90),
  add column longitude numeric(9, 6) check (longitude between -180 and 180),
  add column radius_m integer check (radius_m between 100 and 100000),
  add constraint zones_area_complete check (num_nonnulls(latitude, longitude, radius_m) in (0, 3));

create function private.zone_at(p_latitude numeric, p_longitude numeric)
returns uuid
language sql
stable
security definer
set search_path = ''
as $$
  select z.id
  from public.zones z
  join public.branches b on b.id = z.branch_id and b.active
  cross join lateral (
    select 2 * 6371000 * asin(least(1, sqrt(
      power(sin(radians((z.latitude - p_latitude)::double precision) / 2), 2)
      + cos(radians(p_latitude::double precision)) * cos(radians(z.latitude::double precision))
        * power(sin(radians((z.longitude - p_longitude)::double precision) / 2), 2)))) as metres) d
  where z.active and d.metres <= z.radius_m
  order by d.metres
  limit 1;
$$;

create function public.zone_at(p_latitude numeric, p_longitude numeric)
returns uuid language sql stable set search_path = ''
as $$ select private.zone_at(p_latitude, p_longitude); $$;

-- The pin decides the area, so a customer cannot pin one place and pick another.
create function private.place_address()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_zone uuid;
begin
  if (new.latitude is null) <> (new.longitude is null) then
    perform private.fail('invalid_input');
  end if;
  if new.latitude is null then
    return new;
  end if;
  v_zone := private.zone_at(new.latitude, new.longitude);
  if v_zone is not null then
    new.zone_id := v_zone;
  elsif new.zone_id is null
     or exists (select 1 from public.zones where id = new.zone_id and radius_m is not null) then
    perform private.fail('outside_area');
  end if;
  return new;
end;
$$;
create trigger addresses_place
  before insert or update of zone_id, latitude, longitude on public.addresses
  for each row execute function private.place_address();

-- Business customers -------------------------------------------------------

create table public.organizations (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null unique default auth.uid() references public.profiles (id) on delete cascade,
  name text not null check (char_length(btrim(name)) between 2 and 160),
  -- Commercial registration or unified (700) number.
  cr_number text not null check (cr_number ~ '^[0-9]{10}$'),
  vat_number text check (vat_number ~ '^3[0-9]{13}3$'),
  created_at timestamptz not null default now()
);

alter table public.organizations enable row level security;
revoke all on table public.organizations from anon, authenticated;
grant select, insert on public.organizations to authenticated;
grant update (name, cr_number, vat_number) on public.organizations to authenticated;
grant select on public.organizations to service_role;

create policy "read own business" on public.organizations
  for select to authenticated
  using (owner_id = (select auth.uid()) or (select private.has_role('owner')));
create policy "add own business" on public.organizations
  for insert to authenticated with check (owner_id = (select auth.uid()));
create policy "change own business" on public.organizations
  for update to authenticated
  using (owner_id = (select auth.uid())) with check (owner_id = (select auth.uid()));

-- `business` is copied at booking, like the address, for the rider and the invoice.
alter table public.orders
  add column organization_id uuid references public.organizations (id) on delete set null,
  add column business jsonb;
create index on public.orders (organization_id);

drop function public.book_order(uuid, uuid, jsonb, uuid, uuid, date, uuid, public.payment_method, text);
drop function private.book_order(uuid, uuid, jsonb, uuid, uuid, date, uuid, public.payment_method, text);

-- p_items: [{item_type_id, quantity}]. Client prices are never read.
create function private.book_order(
  p_order_id uuid, p_service_id uuid, p_items jsonb, p_address_id uuid,
  p_slot_id uuid, p_pickup_date date, p_price_list_id uuid,
  p_payment_method public.payment_method, p_notes text, p_organization_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := private.require_user();
  v_order public.orders;
  v_address public.addresses;
  v_business public.organizations;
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

  if p_organization_id is not null then
    select * into v_business from public.organizations
    where id = p_organization_id and owner_id = v_uid;
    if not found then
      perform private.fail('business_not_found');
    end if;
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
             where x.quantity is null or x.quantity < 1
                or x.quantity > case when p_organization_id is null then 200 else 2000 end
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

  -- One million riyals is a typing mistake, not an order.
  if v_subtotal > 100000000 then
    perform private.fail('invalid_items');
  end if;

  insert into public.orders (
    id, customer_id, branch_id, zone_id, service_id, price_list_id, pickup_date,
    pickup_slot_id, address, notes, payment_method, estimate,
    estimated_total_halalas, delivery_fee_halalas, total_halalas, organization_id, business)
  values (
    p_order_id, v_uid, v_zone.branch_id, v_zone.id, p_service_id, v_current, p_pickup_date,
    p_slot_id,
    jsonb_build_object('district', v_address.district, 'street', v_address.street,
                       'building', v_address.building, 'notes', v_address.notes,
                       'latitude', v_address.latitude, 'longitude', v_address.longitude),
    p_notes, p_payment_method, v_estimate,
    v_subtotal + v_list.delivery_fee_halalas, v_list.delivery_fee_halalas,
    v_subtotal + v_list.delivery_fee_halalas, p_organization_id,
    case when p_organization_id is not null then
      jsonb_build_object('name', v_business.name, 'cr_number', v_business.cr_number,
                         'vat_number', v_business.vat_number) end)
  returning * into v_order;

  insert into public.order_events (order_id, to_status, actor_id)
  values (v_order.id, 'booked', v_uid);
  perform private.enqueue('order_status_changed', 'status:' || v_order.id || ':booked',
                          jsonb_build_object('order_id', v_order.id, 'status', 'booked'));

  return jsonb_build_object('order_id', v_order.id, 'order_number', v_order.order_number,
                            'total_halalas', v_order.estimated_total_halalas);
end;
$$;

create function public.book_order(
  p_order_id uuid, p_service_id uuid, p_items jsonb, p_address_id uuid, p_slot_id uuid,
  p_pickup_date date, p_price_list_id uuid, p_payment_method public.payment_method,
  p_notes text default null, p_organization_id uuid default null)
returns jsonb language sql set search_path = ''
as $$ select private.book_order(p_order_id, p_service_id, p_items, p_address_id, p_slot_id,
                                p_pickup_date, p_price_list_id, p_payment_method, p_notes,
                                p_organization_id); $$;

-- Google sign-in -----------------------------------------------------------

-- A Google account starts without a phone number, and has an email address that
-- account deletion must remove as well.
create or replace function private.delete_account()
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
  delete from public.organizations where owner_id = v_uid;
  delete from public.addresses where customer_id = v_uid;
  update public.orders set address = '{}', notes = null where customer_id = v_uid;
  update public.profiles set full_name = null where id = v_uid;

  delete from auth.sessions where user_id = v_uid;
  delete from auth.identities where user_id = v_uid;
  -- The trigger on auth.users clears the profile's phone number too, so the
  -- number can register again as a new customer.
  update auth.users
  set phone = null, email = null, raw_user_meta_data = '{}', banned_until = now() + interval '100 years'
  where id = v_uid;

  insert into public.audit_log (actor_id, action, table_name, row_id)
  values (v_uid, 'ACCOUNT_DELETED', 'profiles', v_uid);
end;
$$;

-- Tracking without an account ----------------------------------------------

create table private.track_misses (
  id uuid primary key default gen_random_uuid(),
  key_hash text not null,
  created_at timestamptz not null default now()
);
create index on private.track_misses (key_hash, created_at);
alter table private.track_misses enable row level security;

-- Needs both the order number and its phone number, and returns progress only: no name,
-- address, items, photos or price. Wrong guesses are limited for each phone number and
-- for each order. They are returned, not raised, so that the count is kept.
create function private.track_order(p_order_number text, p_phone text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_number text := 'WI-' || regexp_replace(private.normalise_digits(coalesce(p_order_number, '')), '\D', '', 'g');
  v_phone text := private.normalise_digits(coalesce(p_phone, ''));
  v_keys text[];
  v_order public.orders;
begin
  if v_number !~ '^WI-[0-9]{1,12}$' or v_phone !~ '^\+9665[0-9]{8}$' then
    return jsonb_build_object('result', 'not_found');
  end if;
  v_keys := array[encode(extensions.digest('phone:' || v_phone, 'sha256'), 'hex'),
                  encode(extensions.digest('order:' || v_number, 'sha256'), 'hex')];
  -- Always in the same order, so two guesses cannot wait for each other.
  perform pg_advisory_xact_lock(hashtext(k)) from (select unnest(v_keys) as k order by 1) s;
  delete from private.track_misses where created_at < now() - interval '1 hour';
  if exists (select 1 from private.track_misses where key_hash = any (v_keys)
             group by key_hash having count(*) >= 10) then
    return jsonb_build_object('result', 'too_many_tries');
  end if;

  select o.* into v_order from public.orders o
  join public.profiles p on p.id = o.customer_id
  where o.order_number = v_number and p.phone = v_phone;
  if not found then
    insert into private.track_misses (key_hash) select unnest(v_keys);
    return jsonb_build_object('result', 'not_found');
  end if;

  return jsonb_build_object(
    'result', 'found',
    'order_number', v_order.order_number,
    'status', v_order.status,
    'capture_route', v_order.capture_route,
    'pickup_date', v_order.pickup_date,
    'service', (select jsonb_build_object('name_ar', s.name_ar, 'name_en', s.name_en)
                from public.services s where s.id = v_order.service_id),
    'updated_at', (select max(e.created_at) from public.order_events e
                   where e.order_id = v_order.id));
end;
$$;

create function public.track_order(p_order_number text, p_phone text)
returns jsonb language sql set search_path = ''
as $$ select private.track_order(p_order_number, p_phone); $$;

revoke execute on function private.zone_at, public.zone_at, private.place_address,
  private.book_order, public.book_order, private.track_order, public.track_order from public, anon;
grant execute on function private.zone_at, public.zone_at,
  private.book_order, public.book_order to authenticated;
-- The only function a guest may call.
grant execute on function private.track_order, public.track_order to anon, authenticated;
