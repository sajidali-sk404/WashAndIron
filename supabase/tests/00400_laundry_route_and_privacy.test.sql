begin;
select plan(28);

\set o '''10000000-0000-4000-8000-000000000003'''

select tests.book(:o);
select tests.act_as(tests.uid(3));
select public.assign_rider(:o, tests.uid(5), 'pickup');

-- The assigned rider sees the customer.
select tests.act_as(tests.uid(5));
select is((select count(*) from public.orders where id = :o), 1::bigint, 'rider sees own job');
select is((select phone from public.profiles where id = tests.uid(101)), '+966500000101',
          'and the customer during the job');
select tests.act_as(tests.uid(15));
select is((select count(*) from public.orders where id = :o), 0::bigint,
          'another rider sees nothing');
select is((select count(*) from public.profiles where id = tests.uid(101)), 0::bigint,
          'including the customer');
select is((select count(*) from public.rider_jobs), 0::bigint, 'and no jobs');

-- Sealed bags.
select tests.act_as(tests.uid(5));
select public.receive_bags(:o, jsonb_build_array(
  jsonb_build_object('id', '50000000-0000-4000-8000-000000000001', 'seal_code', 'BAG-١')));
select is((select seal_code from public.bags where order_id = :o), 'BAG-1', 'bag recorded');
select throws_ok($$ select public.start_itemizing('10000000-0000-4000-8000-000000000003') $$,
                 '42501', 'not_allowed', 'the rider does not itemize sealed bags');
select tests.act_as(tests.uid(4));
select public.mark_received(:o);
select is(tests.status(:o), 'received', 'received at the laundry');
select tests.act_as(tests.uid(14));
select throws_ok($$ select public.start_itemizing('10000000-0000-4000-8000-000000000003') $$,
                 '42501', 'not_allowed', 'staff of another branch cannot itemize');
select tests.act_as(tests.uid(4));
select public.start_itemizing(:o);
select public.upsert_item(tests.item(:o, 1), :o, tests.ref('e1'), '{}', null,
                          '50000000-0000-4000-8000-000000000001');
select tests.reset();

-- Storage rules.
select tests.act_as(tests.uid(5));
select throws_ok(
  $$ insert into storage.objects (bucket_id, name) values ('item-photos',
       '10000000-0000-4000-8000-000000000003/' ||
       tests.item('10000000-0000-4000-8000-000000000003', 1) || '/' || gen_random_uuid() || '.jpg') $$,
  '42501', null, 'the rider cannot photograph sealed bags');
select tests.act_as(tests.uid(2));
select throws_ok(
  $$ insert into storage.objects (bucket_id, name) values ('item-photos',
       '10000000-0000-4000-8000-000000000003/' ||
       tests.item('10000000-0000-4000-8000-000000000003', 1) || '/' || gen_random_uuid() || '.jpg') $$,
  '42501', null, 'a manager cannot upload pickup photos');
select tests.reset();
select tests.photo(tests.uid(4), :o, tests.item(:o, 1), '20000000-0000-4000-8000-000000000004');

select tests.act_as(tests.uid(4));
select is((select count(*) from storage.objects where bucket_id = 'item-photos'), 1::bigint,
          'branch laundry staff read the photo');
with changed as (
  update storage.objects set name = name || 'x' where bucket_id = 'item-photos' returning 1)
select is((select count(*) from changed), 0::bigint, 'no one can overwrite a photo');
select tests.act_as(tests.uid(1));
with changed as (
  update storage.objects set name = name || 'x' where bucket_id = 'item-photos' returning 1)
select is((select count(*) from changed), 0::bigint, 'not even the owner');
select tests.act_as(tests.uid(102));
select is((select count(*) from storage.objects where bucket_id = 'item-photos'), 0::bigint,
          'another customer cannot read the photo');
select is((select count(*) from public.orders where id = :o), 0::bigint, 'nor the order');
select is((select count(*) from public.item_photos), 0::bigint, 'nor photo rows');
select is((select count(*) from public.addresses where id = tests.ref('a1')), 0::bigint,
          'nor the address');
select tests.act_as(tests.uid(14));
select is((select count(*) from storage.objects where bucket_id = 'item-photos'), 0::bigint,
          'staff of another branch cannot read the photo');
select is((select count(*) from public.order_items), 0::bigint, 'nor items');
select throws_ok($$ select public.staff_order_detail('10000000-0000-4000-8000-000000000003') $$,
                 '42501', 'not_allowed', 'nor the order detail');

-- Laundry staff never get phone or address.
select tests.act_as(tests.uid(4));
select is((select count(*) from public.orders), 0::bigint, 'laundry staff cannot read orders');
select is((select count(*) from public.profiles where id = tests.uid(101)), 0::bigint,
          'nor phone numbers');
select is((select count(*) from public.addresses), 0::bigint, 'nor addresses');
select unalike(public.staff_order_detail(:o)::text, '%966500000101%', 'detail has no phone');
select unalike(public.staff_order_detail(:o)::text, '%Invented Street%', 'detail has no address');

-- Then confirm and clean: laundry route goes confirmed > processing.
select public.submit_items(:o);
select tests.act_as(tests.uid(101));
select public.confirm_order(:o, tests.revision(:o));
select tests.act_as(tests.uid(4));
select public.start_processing(:o);
select is(tests.status(:o), 'processing', 'laundry route reaches processing after approval');
select tests.act_as(tests.uid(101));
select throws_ok($$ select public.cancel_order('10000000-0000-4000-8000-000000000003') $$,
                 'P0001', 'invalid_status', 'no cancelling after pickup');

select * from finish();
rollback;
