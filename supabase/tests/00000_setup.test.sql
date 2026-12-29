-- Helpers shared by the other test files. Committed on purpose (local database only).
create extension if not exists pgtap with schema extensions;
grant execute on all functions in schema extensions to anon, authenticated, service_role;

create schema if not exists tests;
grant usage on schema tests to anon, authenticated, service_role;

-- Short names for the seeded ids: 1 owner, 2 manager, 3 dispatcher, 4 laundry, 5 rider,
-- 12/14/15 the second branch, 101/102 customers.
create or replace function tests.uid(n integer) returns uuid language sql immutable
as $$ select ('00000000-0000-4000-8000-' || lpad(n::text, 12, '0'))::uuid $$;

create or replace function tests.ref(code text) returns uuid language sql immutable
as $$ select ('00000000-0000-4000-8000-0000000000' || code)::uuid $$;

create or replace function tests.act_as(p_user uuid) returns void language plpgsql
as $$
begin
  perform set_config('request.jwt.claims',
                     json_build_object('sub', p_user, 'role', 'authenticated')::text, true);
  perform set_config('role', 'authenticated', true);
end $$;

create or replace function tests.act_as_guest() returns void language plpgsql
as $$
begin
  perform set_config('request.jwt.claims', '{"role":"anon"}', true);
  perform set_config('role', 'anon', true);
end $$;

create or replace function tests.act_as_server() returns void language plpgsql
as $$
begin
  perform set_config('request.jwt.claims', '{"role":"service_role"}', true);
  perform set_config('role', 'service_role', true);
end $$;

-- Back to the database owner.
create or replace function tests.reset() returns void language plpgsql
as $$
begin
  perform set_config('request.jwt.claims', '', true);
  perform set_config('role', 'none', true);
end $$;

create or replace function tests.pickup_date() returns date language sql stable
as $$ select (now() at time zone 'Asia/Riyadh')::date + 2 $$;

create or replace function tests.slot(p_branch uuid) returns uuid language sql stable security definer
as $$
  select id from public.time_slots
  where branch_id = p_branch and weekday = extract(dow from tests.pickup_date())
  order by starts_at limit 1
$$;

create or replace function tests.current_list() returns uuid language sql stable security definer
as $$ select private.current_price_list_id() $$;

-- Books one thobe and one shirt: 900 + 800 + 1200 delivery = 2900.
create or replace function tests.book(p_order uuid, p_method text default 'cash')
returns void language plpgsql
as $$
begin
  perform tests.act_as(tests.uid(101));
  perform public.book_order(
    p_order, tests.ref('d1'),
    jsonb_build_array(
      jsonb_build_object('item_type_id', tests.ref('e1'), 'quantity', 1),
      jsonb_build_object('item_type_id', tests.ref('e2'), 'quantity', 1)),
    tests.ref('a1'), tests.slot(tests.ref('b1')), tests.pickup_date(),
    tests.current_list(), p_method::public.payment_method);
  perform tests.reset();
end $$;

-- Uploads (through the storage policy) and registers one photo as the given user.
create or replace function tests.photo(p_user uuid, p_order uuid, p_item uuid, p_photo uuid)
returns void language plpgsql
as $$
begin
  perform tests.act_as(p_user);
  insert into storage.objects (bucket_id, name)
  values ('item-photos', p_order || '/' || p_item || '/' || p_photo || '.jpg');
  perform public.register_item_photo(p_photo, p_item);
  perform tests.reset();
end $$;

-- Item ids are derived from the order id so tests can name them.
create or replace function tests.item(p_order uuid, n integer) returns uuid language sql immutable
as $$ select md5(p_order::text || ':' || n)::uuid $$;

-- Door route up to awaiting_confirmation, with a thobe (item 1) and a shirt (item 2).
create or replace function tests.to_confirmation(p_order uuid, p_method text default 'cash')
returns void language plpgsql
as $$
declare
  v_rider uuid := tests.uid(5);
begin
  perform tests.book(p_order, p_method);
  perform tests.act_as(tests.uid(3));
  perform public.assign_rider(p_order, v_rider, 'pickup');
  perform tests.act_as(v_rider);
  perform public.start_itemizing(p_order);
  perform public.upsert_item(tests.item(p_order, 1), p_order, tests.ref('e1'));
  perform public.upsert_item(tests.item(p_order, 2), p_order, tests.ref('e2'));
  perform tests.reset();
  perform tests.photo(v_rider, p_order, tests.item(p_order, 1), gen_random_uuid());
  perform tests.photo(v_rider, p_order, tests.item(p_order, 2), gen_random_uuid());
  perform tests.act_as(v_rider);
  perform public.submit_items(p_order);
  perform tests.reset();
end $$;

create or replace function tests.revision(p_order uuid) returns integer
language sql stable security definer
as $$ select items_revision from public.orders where id = p_order $$;

create or replace function tests.status(p_order uuid) returns text
language sql stable security definer
as $$ select status::text from public.orders where id = p_order $$;

create or replace function tests.total(p_order uuid) returns integer
language sql stable security definer
as $$ select total_halalas from public.orders where id = p_order $$;

create or replace function tests.to_processing(p_order uuid, p_method text default 'cash')
returns void language plpgsql
as $$
begin
  perform tests.to_confirmation(p_order, p_method);
  perform tests.act_as(tests.uid(101));
  perform public.confirm_order(p_order, tests.revision(p_order));
  perform tests.act_as(tests.uid(4));
  perform public.mark_received(p_order);
  perform public.start_processing(p_order);
  perform tests.reset();
end $$;

grant execute on all functions in schema tests to anon, authenticated, service_role;

begin;
select plan(1);
select pass('test helpers installed');
select * from finish();
rollback;
