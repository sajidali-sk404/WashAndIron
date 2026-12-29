begin;
select plan(27);

\set o '''10000000-0000-4000-8000-000000000004'''
\set p '''40000000-0000-4000-8000-000000000002'''

select tests.to_confirmation(:o, 'online');

select tests.act_as_server();
select throws_ok(
  $$ select public.create_payment('40000000-0000-4000-8000-000000000002',
       '10000000-0000-4000-8000-000000000004', tests.uid(101)) $$,
  'P0001', 'invalid_status', 'no charge before confirmation');
select tests.act_as(tests.uid(101));
select throws_ok(
  $$ select public.create_payment(gen_random_uuid(),
       '10000000-0000-4000-8000-000000000004', tests.uid(101)) $$,
  '42501', null, 'clients cannot call server functions');
select throws_ok(
  $$ select public.record_payment_result(gen_random_uuid(), 'x', 'paid', 1, 'SAR') $$,
  '42501', null, 'clients cannot set payment state');
select public.confirm_order(:o, tests.revision(:o));

select tests.act_as_server();
select throws_ok(
  $$ select public.create_payment(gen_random_uuid(),
       '10000000-0000-4000-8000-000000000004', tests.uid(102)) $$,
  '42501', 'not_allowed', 'another customer cannot pay-attach to the order');
select is(public.create_payment(:p, :o, tests.uid(101)) ->> 'amount_halalas', '2900',
          'the server sets the amount');
select throws_ok(
  $$ select public.record_payment_result('40000000-0000-4000-8000-000000000002', 'pay_1',
       'paid', 100, 'SAR', 'evt_0') $$,
  'P0001', 'payment_mismatch', 'a wrong amount is refused');
select is(public.record_payment_result(:p, 'pay_1', 'paid', 2900, 'SAR', 'evt_1'), 'paid', 'paid');
select is(public.record_payment_result(:p, 'pay_1', 'paid', 2900, 'SAR', 'evt_1'), 'paid',
          'the same webhook again');
select tests.reset();
select is((select count(*) from public.outbox where topic = 'payment_received'), 1::bigint,
          'changes nothing the second time');

-- Return after payment: refund.
select tests.act_as(tests.uid(4));
select public.mark_received(:o);
select public.start_processing(:o);
select public.report_issue('30000000-0000-4000-8000-000000000002', tests.item(:o, 2), 'tear');

select tests.act_as(tests.uid(2));
select lives_ok($$ select public.request_invoice('10000000-0000-4000-8000-000000000004') $$,
                'a manager requests the invoice');
select is((select vat_halalas from public.invoices where order_id = :o), 378,
          'VAT is the 15% inside the price');

select tests.act_as(tests.uid(101));
select public.decide_issue('30000000-0000-4000-8000-000000000002', 'return');
select public.decide_issue('30000000-0000-4000-8000-000000000002', 'return');
select is((select sum(amount_halalas) from public.refunds where order_id = :o), 800::bigint,
          'the returned item is refunded once');
select is(
  (select amount_halalas from public.invoices where order_id = :o and kind = 'credit_note'), 800,
  'with a credit note');
select throws_ok(
  $$ select public.decide_issue('30000000-0000-4000-8000-000000000002', 'proceed') $$,
  'P0001', 'already_decided', 'a decision is final');
select throws_ok($$ select public.request_invoice('10000000-0000-4000-8000-000000000004') $$,
                 '42501', 'not_allowed', 'customers cannot request invoices');

select throws_ok(
  $$ select public.record_cash_refund((select id from public.refunds limit 1)) $$,
  '42501', 'not_allowed', 'customers cannot record refunds');

-- Outbox hands each row out once.
select tests.act_as_server();
select ok((select count(*) from public.claim_outbox(100)) > 0, 'rows are claimed');
select is((select count(*) from public.claim_outbox(100)), 0::bigint, 'and not handed out twice');
select public.set_invoice_result(id, true, 'fake-1') from public.invoices where kind = 'invoice';
select tests.reset();
select throws_ok($$ update public.invoices set amount_halalas = 1 where status = 'issued' $$,
                 'P0001', 'immutable_record', 'issued invoices never change');

-- SMS limit.
select tests.act_as_server();
select is(public.register_sms_send('+966500000199'), true, 'first code is allowed');
select is(public.register_sms_send('966500000199'), false, 'a second within a minute is not');

-- Retention: nothing is deleted until a period is set.
select is((select count(*) from public.expired_photos()), 0::bigint, 'no period, no deletion');
select throws_ok(
  $$ select public.purge_photo((select id from public.item_photos limit 1)) $$,
  '42501', 'not_allowed', 'the job cannot delete unexpired photos');

select tests.reset();
insert into private.app_settings (key, value) values ('photo_retention_days', '30');
alter table public.item_photos disable trigger item_photos_immutable;
update public.item_photos set created_at = now() - interval '90 days' where order_id = :o;
alter table public.item_photos enable trigger item_photos_immutable;
select is((select count(*) from private.expired_photos(10)), 0::bigint,
          'open orders keep their photos');
-- A cancelled order, old enough.
alter table public.orders disable trigger orders_guard;
update public.orders set status = 'cancelled', updated_at = now() - interval '90 days' where id = :o;
alter table public.orders enable trigger orders_guard;
select tests.act_as_server();
select is((select count(*) from public.expired_photos()), 2::bigint, 'expired after the period');
select lives_ok($$ select public.purge_photo(photo_id) from public.expired_photos() $$,
                'the retention job deletes them');
select tests.reset();
select is((select count(*) from public.item_photos where order_id = :o), 0::bigint, 'gone');

select * from finish();
rollback;
