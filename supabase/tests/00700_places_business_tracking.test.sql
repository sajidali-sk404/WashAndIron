begin;
select plan(38);

\set o '''10000000-0000-4000-8000-000000000071'''
\set b '''10000000-0000-4000-8000-000000000072'''
\set org '''20000000-0000-4000-8000-000000000001'''

-- Map pins -----------------------------------------------------------------
select tests.act_as(tests.uid(101));
select is(public.zone_at(24.70, 46.68), tests.ref('c1'), 'a pin finds its area');
select is(public.zone_at(24.84, 46.68), tests.ref('c2'), 'and another area');
select is(public.zone_at(21.54, 39.17), null::uuid, 'Jeddah is not served');
select lives_ok($$ insert into public.addresses (id, zone_id, district, street, latitude, longitude)
  values ('30000000-0000-4000-8000-000000000001', tests.ref('c1'), 'x', 'y', 24.84, 46.68) $$, 'a pinned address is saved');
select is((select zone_id from public.addresses where id = '30000000-0000-4000-8000-000000000001'),
          tests.ref('c2'), 'the pin decides the area, not the client');
select throws_ok($$ insert into public.addresses (zone_id, district, street, latitude, longitude)
  values (tests.ref('c1'), 'x', 'y', 21.54, 39.17) $$, 'P0001', 'outside_area', 'a pin outside every area is refused');
select throws_ok($$ insert into public.addresses (zone_id, district, street, latitude)
  values (tests.ref('c1'), 'x', 'y', 24.70) $$, 'P0001', 'invalid_input', 'half a pin is refused');
select throws_ok($$ update public.addresses set latitude = 21.54, longitude = 39.17
  where id = '30000000-0000-4000-8000-000000000001' $$, 'P0001', 'outside_area', 'an address cannot move outside');
select lives_ok($$ insert into public.addresses (zone_id, district, street) values (tests.ref('c1'), 'x', 'y') $$,
                'an address without a pin still works');
select tests.reset();
insert into public.zones (id, branch_id, name_ar, name_en)
values ('30000000-0000-4000-8000-000000000009', tests.ref('b1'), 'حي', 'No circle');
select tests.act_as(tests.uid(101));
select lives_ok($$ insert into public.addresses (zone_id, district, street, latitude, longitude)
  values ('30000000-0000-4000-8000-000000000009', 'x', 'y', 21.54, 39.17) $$, 'an area without a circle can be chosen by hand');
select tests.reset();
select throws_ok($$ update public.zones set radius_m = null where id = tests.ref('c1') $$, '23514', null,
                 'a circle needs a centre and a radius');
select tests.act_as_guest();
select throws_ok($$ select public.zone_at(24.70, 46.68) $$, '42501', null, 'guests cannot call zone_at');
select throws_ok($$ select * from public.organizations $$, '42501', null, 'or read businesses');

-- Business customers -------------------------------------------------------
select tests.act_as(tests.uid(101));
select throws_ok($$ insert into public.organizations (name, cr_number) values ('Test Hotel', '123') $$, '23514', null,
                 'the registration number has ten digits');
select throws_ok($$ insert into public.organizations (name, cr_number, vat_number)
  values ('Test Hotel', '1010000001', '123456789012345') $$, '23514', null, 'the VAT number starts and ends with 3');
select throws_ok($$ insert into public.organizations (owner_id, name, cr_number)
  values (tests.uid(102), 'Test Hotel', '1010000001') $$, '42501', null, 'not for another person');
select lives_ok($$ insert into public.organizations (id, name, cr_number, vat_number)
  values ('20000000-0000-4000-8000-000000000001', 'Test Hotel', '1010000001', '300000000000003') $$, 'a customer registers a business');
select tests.act_as(tests.uid(102));
select is((select count(*) from public.organizations), 0::bigint, 'another customer cannot see it');
select tests.act_as(tests.uid(4));
select is((select count(*) from public.organizations), 0::bigint, 'nor can laundry staff');
select tests.act_as(tests.uid(1));
select is((select count(*) from public.organizations), 1::bigint, 'the owner can');

select tests.reset();
create function tests.order_for(p_order uuid, p_quantity integer, p_org uuid) returns jsonb language sql as $$
  select public.book_order(p_order, tests.ref('d1'),
    jsonb_build_array(jsonb_build_object('item_type_id', tests.ref('e1'), 'quantity', p_quantity)),
    case when auth.uid() = tests.uid(101) then tests.ref('a1') else tests.ref('a2') end,
    tests.slot(case when auth.uid() = tests.uid(101) then tests.ref('b1') else tests.ref('b2') end),
    tests.pickup_date(), tests.current_list(), 'cash', null, p_org) $$;
grant execute on function tests.order_for to authenticated;
select tests.act_as(tests.uid(102));
select throws_ok(format('select tests.order_for(%L, 5, %L)', gen_random_uuid(), :org), 'P0001', 'business_not_found',
                 'nobody books for a business they do not own');
select tests.act_as(tests.uid(101));
select throws_ok(format('select tests.order_for(%L, 201, null)', gen_random_uuid()), 'P0001', 'invalid_items',
                 'a personal order stops at 200 of an item');
select throws_ok(format('select tests.order_for(%L, 2001, %L)', gen_random_uuid(), :org), 'P0001', 'invalid_items',
                 'a business order at 2000');
select lives_ok(format('select tests.order_for(%L, 500, %L)', :b, :org), 'a business books 500');
select is((select estimated_total_halalas from public.orders where id = :b), 500 * 900 + 1200, 'at the normal price');
update public.organizations set name = 'New Name' where id = :org;
select is((select business ->> 'name' from public.orders where id = :b), 'Test Hotel', 'the order keeps the details it was booked with');
select tests.act_as(tests.uid(3));
select public.assign_rider(:b, tests.uid(5), 'pickup');
select tests.act_as(tests.uid(5));
select is((select business ->> 'name' from public.orders where id = :b), 'Test Hotel', 'the assigned rider sees the business');
select tests.act_as(tests.uid(4));
select ok(not (public.staff_order_detail(:b) ? 'business'), 'laundry staff do not');

-- Tracking without an account ----------------------------------------------
select tests.book(:o);
select order_number as num from public.orders where id = :o \gset
select tests.act_as_guest();
select is(public.track_order(:'num', '+966500000101') ->> 'status', 'booked', 'number and phone show the status');
select is(public.track_order(translate(replace(:'num', 'WI-', ''), '0123456789', '٠١٢٣٤٥٦٧٨٩'), '+966500000101') ->> 'result',
          'found', 'Arabic digits work, and WI- can be left out');
select is((select string_agg(k, ',' order by k) from jsonb_object_keys(public.track_order(:'num', '+966500000101')) k),
          'capture_route,order_number,pickup_date,result,service,status,updated_at', 'nothing personal is returned');
select is(public.track_order(:'num', '+966500000102'), '{"result":"not_found"}', 'the wrong phone shows nothing');
select is(public.track_order('WI-0', '+966500000101'), '{"result":"not_found"}', 'a wrong number gives the same answer');
select count(public.track_order('WI-0', '+966500000101')) from generate_series(1, 12);
select is(public.track_order(:'num', '+966500000101') ->> 'result', 'too_many_tries', 'guessing is stopped');
select throws_ok($$ select * from public.orders $$, '42501', null, 'guests still cannot read orders');

-- A Google account has no phone, so it cannot book until one is confirmed.
select tests.reset();
insert into auth.users (instance_id, id, aud, role, email) values
  ('00000000-0000-0000-0000-000000000000', tests.uid(109), 'authenticated', 'authenticated', 'test.google@example.com');
update public.profiles set full_name = 'Test Google' where id = tests.uid(109);
select tests.act_as(tests.uid(109));
select throws_ok(format('select tests.order_for(%L, 1, null)', gen_random_uuid()), 'P0001', 'profile_incomplete',
                 'a Google account needs a phone number before booking');
select lives_ok($$ select public.delete_account() $$, 'and can be deleted');
select tests.reset();
select is((select email::text from auth.users where id = tests.uid(109)), null, 'which removes the email address');

select * from finish();
rollback;
