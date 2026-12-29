begin;
select plan(27);

-- Guests browse.
select tests.act_as_guest();
select is((select count(*) from public.services), 3::bigint, 'guest reads services');
select is((select count(*) from public.item_types), 8::bigint, 'guest reads item types');
select is((select count(*) from public.price_lists), 1::bigint, 'guest reads the current list');
select ok((select count(*) from public.price_list_entries) > 0, 'guest reads current prices');
select is((select count(*) from public.zones), 2::bigint, 'guest reads zones');
select throws_ok($$ select * from public.orders $$, '42501', null, 'guest cannot read orders');
select throws_ok($$ select * from public.profiles $$, '42501', null, 'guest cannot read profiles');
select throws_ok(
  $$ select public.book_order(gen_random_uuid(), tests.ref('d1'), '[]', tests.ref('a1'),
                              gen_random_uuid(), current_date, tests.ref('f1'), 'cash') $$,
  '42501', null, 'guest cannot book');

-- Every role except the owner is refused.
select tests.act_as(tests.uid(2));
select throws_ok($$ select public.publish_price_list(tests.ref('f1')) $$,
                 '42501', 'not_allowed', 'manager cannot publish prices');
select throws_ok(
  $$ insert into storage.objects (bucket_id, name) values ('catalogue', 'x/y.webp') $$,
  '42501', null, 'manager cannot upload catalogue images');
select tests.act_as(tests.uid(3));
select throws_ok($$ select public.publish_price_list(tests.ref('f1')) $$,
                 '42501', 'not_allowed', 'dispatcher cannot publish prices');
select throws_ok(
  $$ insert into storage.objects (bucket_id, name) values ('catalogue', 'x/y.webp') $$,
  '42501', null, 'dispatcher cannot upload catalogue images');
select tests.act_as(tests.uid(4));
select throws_ok($$ select public.save_price_list(gen_random_uuid(), 'x', 0, now(), '[]') $$,
                 '42501', 'not_allowed', 'laundry staff cannot draft prices');
select throws_ok(
  $$ insert into storage.objects (bucket_id, name) values ('catalogue', 'x/y.webp') $$,
  '42501', null, 'laundry staff cannot upload catalogue images');
select tests.act_as(tests.uid(5));
select throws_ok($$ select public.publish_price_list(tests.ref('f1')) $$,
                 '42501', 'not_allowed', 'rider cannot publish prices');
select throws_ok(
  $$ insert into storage.objects (bucket_id, name) values ('catalogue', 'x/y.webp') $$,
  '42501', null, 'rider cannot upload catalogue images');
select tests.act_as(tests.uid(101));
select throws_ok($$ select public.publish_price_list(tests.ref('f1')) $$,
                 '42501', 'not_allowed', 'customer cannot publish prices');
select throws_ok(
  $$ insert into public.services (code, name_ar, name_en) values ('x', 'x', 'x') $$,
  '42501', null, 'customer cannot add services');

-- An order booked before a price change keeps its total.
select tests.book('10000000-0000-4000-8000-000000000001');

select tests.act_as(tests.uid(1));
select lives_ok(
  $$ insert into storage.objects (bucket_id, name) values ('catalogue', 'x/y.webp') $$,
  'owner uploads catalogue images');
select throws_ok(
  $$ select public.save_price_list(tests.ref('f1'), 'x', 0, now(), '[]') $$,
  'P0001', 'price_list_published', 'a published list cannot be rewritten');
select public.save_price_list(
  tests.ref('f2'), 'New', 2000, now(),
  jsonb_build_array(jsonb_build_object(
    'service_id', tests.ref('d1'), 'item_type_id', tests.ref('e1'), 'price_halalas', 1200)));
select throws_ok($$ select public.publish_price_list(tests.ref('f2')) $$,
                 'P0001', 'service_without_price', 'every service needs a priced item');
select public.save_price_list(
  tests.ref('f2'), 'New', 2000, now(),
  (select jsonb_agg(jsonb_build_object(
     'service_id', s.id, 'item_type_id', tests.ref('e1'), 'price_halalas', 1200))
   from public.services s));
select lives_ok($$ select public.publish_price_list(tests.ref('f2')) $$, 'owner publishes');
select tests.reset();

select is(tests.current_list(), tests.ref('f2'), 'the new list is current');
select is(tests.total('10000000-0000-4000-8000-000000000001'), 2900,
          'the existing order keeps its total');

select throws_ok(
  $$ update public.price_list_entries set price_halalas = 1 where price_list_id = tests.ref('f1') $$,
  'P0001', 'price_list_published', 'published prices cannot change, even by the database owner');

-- A booking with the old list is refused.
select tests.act_as(tests.uid(101));
select throws_ok(
  $$ select public.book_order(gen_random_uuid(), tests.ref('d1'),
       jsonb_build_array(jsonb_build_object('item_type_id', tests.ref('e1'), 'quantity', 1)),
       tests.ref('a1'), tests.slot(tests.ref('b1')), tests.pickup_date(), tests.ref('f1'), 'cash') $$,
  'P0001', 'price_changed', 'booking with an old price list is refused');
select is(
  (select delivery_fee_halalas from public.price_lists), 2000, 'customers now see the new fee');

select * from finish();
rollback;
