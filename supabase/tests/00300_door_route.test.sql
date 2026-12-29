begin;
select plan(51);

\set o '''10000000-0000-4000-8000-000000000002'''

-- Booking.
select tests.book(:o);
select tests.book(:o);
select is((select count(*) from public.orders where id = :o), 1::bigint,
          'booking twice makes one order');
select is(tests.total(:o), 2900, 'the server prices the basket');

select tests.act_as(tests.uid(101));
select throws_ok(
  $$ select public.book_order(gen_random_uuid(), tests.ref('d3'),
       jsonb_build_array(jsonb_build_object('item_type_id', tests.ref('e8'), 'quantity', 1)),
       tests.ref('a1'), tests.slot(tests.ref('b1')), tests.pickup_date(), tests.ref('f1'), 'cash') $$,
  'P0001', 'item_not_offered', 'an unpriced item is not offered');
select throws_ok(
  $$ select public.book_order(gen_random_uuid(), tests.ref('d1'),
       jsonb_build_array(jsonb_build_object('item_type_id', tests.ref('e1'), 'quantity', 1)),
       tests.ref('a1'), tests.slot(tests.ref('b2')), tests.pickup_date(), tests.ref('f1'), 'cash') $$,
  'P0001', 'slot_unavailable', 'a slot of another branch is refused');
select throws_ok(
  $$ select public.book_order(gen_random_uuid(), tests.ref('d1'),
       jsonb_build_array(jsonb_build_object('item_type_id', tests.ref('e1'), 'quantity', 1)),
       tests.ref('a2'), tests.slot(tests.ref('b2')), tests.pickup_date(), tests.ref('f1'), 'cash') $$,
  'P0001', 'address_not_found', 'another customer''s address is refused');
select throws_ok(
  $$ update public.orders set status = 'processing' where id = '10000000-0000-4000-8000-000000000002' $$,
  '42501', null, 'clients cannot set status');
select throws_ok(
  $$ update public.orders set total_halalas = 1 where id = '10000000-0000-4000-8000-000000000002' $$,
  '42501', null, 'clients cannot set totals');

-- Assignment and itemizing.
select tests.act_as(tests.uid(5));
select throws_ok($$ select public.start_itemizing('10000000-0000-4000-8000-000000000002') $$,
                 '42501', 'not_allowed', 'an unassigned rider cannot start');
select throws_ok(
  $$ select public.assign_rider('10000000-0000-4000-8000-000000000002', tests.uid(5), 'pickup') $$,
  '42501', 'not_allowed', 'riders cannot assign themselves');
select tests.act_as(tests.uid(3));
select throws_ok(
  $$ select public.assign_rider('10000000-0000-4000-8000-000000000002', tests.uid(15), 'pickup') $$,
  'P0001', 'invalid_rider', 'a rider of another branch is refused');
select public.assign_rider(:o, tests.uid(5), 'pickup');
select is(tests.status(:o), 'rider_assigned', 'assigned');

select tests.act_as(tests.uid(5));
select public.start_itemizing(:o);
select throws_ok($$ select public.submit_items('10000000-0000-4000-8000-000000000002') $$,
                 'P0001', 'no_items', 'nothing to confirm yet');
select public.upsert_item(tests.item(:o, 1), :o, tests.ref('e1'));
select public.upsert_item(tests.item(:o, 2), :o, tests.ref('e2'), '{stain}', 'collar');
select public.upsert_item(tests.item(:o, 3), :o, tests.ref('e3'));
select public.remove_item(tests.item(:o, 3));
select is(tests.total(:o), 2900, 'totals follow the listed items');
select throws_ok($$ select public.submit_items('10000000-0000-4000-8000-000000000002') $$,
                 'P0001', 'photo_missing', 'every item needs a photo');
select tests.reset();
select tests.photo(tests.uid(5), :o, tests.item(:o, 1), '20000000-0000-4000-8000-000000000001');
select tests.photo(tests.uid(5), :o, tests.item(:o, 2), '20000000-0000-4000-8000-000000000002');
select tests.photo(tests.uid(5), :o, tests.item(:o, 1), '20000000-0000-4000-8000-000000000003');
select results_eq(
  $$ select version from public.item_photos
     where item_id = tests.item('10000000-0000-4000-8000-000000000002', 1) order by version $$,
  $$ values (1), (2) $$, 'a retake adds a version');

-- Photos are evidence.
select throws_ok($$ update public.item_photos set view_no = 2 $$, 'P0001', 'immutable_record',
                 'photos cannot be edited, even by the database owner');
select throws_ok($$ delete from public.item_photos $$, 'P0001', 'immutable_record',
                 'photos cannot be deleted outside the retention job');
select tests.act_as(tests.uid(1));
select throws_ok($$ delete from public.item_photos $$, '42501', null, 'not even by the owner role');

select tests.act_as(tests.uid(5));
select public.submit_items(:o);
select is(tests.status(:o), 'awaiting_confirmation', 'submitted');
select throws_ok(
  $$ select public.confirm_order('10000000-0000-4000-8000-000000000002',
                                 tests.revision('10000000-0000-4000-8000-000000000002')) $$,
  '42501', 'not_allowed', 'a rider cannot confirm for the customer');
select tests.act_as(tests.uid(4));
select throws_ok($$ select public.mark_received('10000000-0000-4000-8000-000000000002') $$,
                 'P0001', 'invalid_status', 'nothing moves without approval');
select throws_ok($$ select public.start_processing('10000000-0000-4000-8000-000000000002') $$,
                 'P0001', 'invalid_status', 'cleaning cannot start without approval');

-- Correction, then a stale confirmation.
select tests.act_as(tests.uid(101));
select public.request_correction(:o, 'one more thobe condition');
select is(tests.status(:o), 'itemizing', 'a correction returns to itemizing');
select tests.act_as(tests.uid(5));
select public.upsert_item(tests.item(:o, 1), :o, tests.ref('e1'), '{tear}');
select public.submit_items(:o);
select tests.act_as(tests.uid(101));
select throws_ok(
  $$ select public.confirm_order('10000000-0000-4000-8000-000000000002', 1) $$,
  'P0001', 'stale_revision', 'an old revision cannot be confirmed');
select public.confirm_order(:o, tests.revision(:o));
select public.confirm_order(:o, tests.revision(:o));
select is((select count(*) from public.confirmations where order_id = :o), 1::bigint,
          'confirming twice changes nothing');
select is(
  (select jsonb_array_length(snapshot -> 'items') from public.confirmations where order_id = :o),
  2, 'the confirmation stores the exact items');

-- Even the database owner cannot start cleaning on a changed order.
select tests.reset();
select throws_ok(
  $$ update public.orders set status = 'processing' where id = '10000000-0000-4000-8000-000000000002' $$,
  'P0001', 'invalid_status', 'status only changes through the workflow');

-- Floor.
select tests.act_as(tests.uid(4));
select public.mark_received(:o);
select public.start_processing(:o);
select is(tests.status(:o), 'processing', 'cleaning after approval');

-- One item has a problem: only it is held.
select public.report_issue('30000000-0000-4000-8000-000000000001', tests.item(:o, 2),
                           'stain', 'new mark');
select is(tests.status(:o), 'processing', 'the order carries on');
select throws_ok($$ select public.mark_ready('10000000-0000-4000-8000-000000000002') $$,
                 'P0001', 'item_on_hold', 'but cannot be ready');
select throws_ok(
  $$ select public.decide_issue('30000000-0000-4000-8000-000000000001', 'proceed') $$,
  '42501', 'not_allowed', 'only the customer decides');
select tests.act_as(tests.uid(101));
select public.decide_issue('30000000-0000-4000-8000-000000000001', 'return');
select is(tests.total(:o), 2100, 'a returned item leaves the total');
select is((select count(*) from public.refunds where order_id = :o), 0::bigint,
          'nothing was paid, so nothing is refunded');
select is((select confirmed_revision from public.orders where id = :o), tests.revision(:o),
          'the rest of the order stays approved');

select tests.act_as(tests.uid(4));
select public.mark_ready(:o);
select is(tests.status(:o), 'ready', 'ready');

-- Delivery.
select tests.act_as(tests.uid(3));
select throws_ok(
  $$ select public.send_out_for_delivery('10000000-0000-4000-8000-000000000002') $$,
  'P0001', 'rider_required', 'a delivery needs a rider');
select public.assign_rider(:o, tests.uid(5), 'delivery');
select tests.act_as(tests.uid(5));
select public.send_out_for_delivery(:o);
select is(public.complete_delivery(:o, '000000') ->> 'code', 'payment_required',
          'cannot deliver unpaid');
select is(public.amount_due(:o), 2100, 'the rider sees what to collect');
select is((select count(*) from public.payments), 0::bigint, 'but not the payment records');
select is(public.record_cash_payment('40000000-0000-4000-8000-000000000001', :o), 2100,
          'cash equals what is owed');
select is(public.amount_due(:o), 0, 'and nothing once it is paid');
select tests.act_as(tests.uid(15));
select throws_ok($$ select public.amount_due('10000000-0000-4000-8000-000000000002') $$,
                 '42501', 'not_allowed', 'another rider cannot ask');
select tests.act_as(tests.uid(101));
select set_config('tests.code', public.issue_delivery_code(:o), true);
select tests.act_as(tests.uid(5));
select throws_ok($$ select * from private.delivery_codes $$, '42501', null,
                 'the rider cannot read the code');
select is(
  public.complete_delivery(:o, case current_setting('tests.code')
                                when '000000' then '000001' else '000000' end) ->> 'code',
  'wrong_code', 'a wrong code is refused');
select is(
  public.complete_delivery(:o, translate(current_setting('tests.code'),
                                         '0123456789', '٠١٢٣٤٥٦٧٨٩')) ->> 'ok',
  'true', 'the right code, in Arabic digits, delivers');
select is(tests.status(:o), 'delivered', 'delivered');
select is((select count(*) from public.profiles where id = tests.uid(101)), 0::bigint,
          'the rider loses customer details when the job ends');

select tests.reset();
select throws_ok($$ update public.confirmations set total_halalas = 1 $$,
                 'P0001', 'immutable_record', 'confirmations are append-only');
select throws_ok($$ delete from public.order_events $$,
                 'P0001', 'immutable_record', 'order events are append-only');
select ok((select count(*) from public.order_events where order_id = :o) >= 11,
          'every step is recorded');
select is((select count(*) from public.outbox where payload::text ~ '9665|Invented'), 0::bigint,
          'the outbox holds no personal data');

select * from finish();
rollback;
