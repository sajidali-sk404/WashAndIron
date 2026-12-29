begin;
select plan(19);

\set o '''10000000-0000-4000-8000-000000000006'''

-- Count-only items need no photo; ordinary ones still do.
select tests.book(:o);
select tests.act_as(tests.uid(3));
select public.assign_rider(:o, tests.uid(5), 'pickup');
select tests.act_as(tests.uid(5));
select public.start_itemizing(:o);
select public.upsert_item(tests.item(:o, 1), :o, tests.ref('e1'), '{}', null, null, true);
select public.upsert_item(tests.item(:o, 2), :o, tests.ref('e2'));
select throws_ok($$ select public.submit_items('10000000-0000-4000-8000-000000000006') $$,
                 'P0001', 'photo_missing', 'an ordinary item still needs a photo');
select public.upsert_item(tests.item(:o, 2), :o, tests.ref('e2'), '{}', null, null, true);
select lives_ok($$ select public.submit_items('10000000-0000-4000-8000-000000000006') $$,
                'count-only items can be submitted without photos');
select is(tests.total(:o), 2900, 'and are priced as usual');
select tests.act_as(tests.uid(101));
select public.confirm_order(:o, tests.revision(:o));
select is((select snapshot -> 'items' -> 0 ->> 'count_only' from public.confirmations where order_id = :o),
          'true', 'the confirmation records that there was no photo');

-- Free pickup windows.
select ok((select count(*) from public.available_slots(tests.ref('c1'))) > 0, 'customers see free slots');
select is((select count(*) from public.available_slots(tests.ref('c1'), 30)
           where pickup_date + starts_at <= now() at time zone 'Asia/Riyadh'), 0::bigint,
          'none in the past');
select is((select remaining from public.available_slots(tests.ref('c1'))
           where pickup_date = tests.pickup_date() and slot_id = tests.slot(tests.ref('b1'))), 19,
          'a booking takes a place');
select tests.reset();
update public.time_slots set capacity = 1 where id = tests.slot(tests.ref('b1'));
select tests.act_as(tests.uid(101));
select is((select count(*) from public.available_slots(tests.ref('c1'))
           where pickup_date = tests.pickup_date() and slot_id = tests.slot(tests.ref('b1'))), 0::bigint,
          'a full slot is hidden');
select tests.act_as_guest();
select throws_ok($$ select * from public.available_slots(tests.ref('c1')) $$, '42501', null,
                 'guests cannot call it');

-- Account deletion.
select throws_ok($$ select public.delete_account() $$, '42501', null, 'guests have no account to delete');
select tests.act_as(tests.uid(5));
select throws_ok($$ select public.delete_account() $$, '42501', 'not_allowed', 'staff cannot delete theirs');
select tests.act_as(tests.uid(101));
select throws_ok($$ select public.delete_account() $$, 'P0001', 'open_orders', 'not with an open order');
select tests.reset();
select set_config('app.status_change', 'on', true);
update public.orders set status = 'delivered' where customer_id = tests.uid(101);
select set_config('app.status_change', 'off', true);
select tests.act_as(tests.uid(101));
select lives_ok($$ select public.delete_account() $$, 'a customer can delete the account');
select tests.reset();
select is((select count(*) from public.profiles where id = tests.uid(101)
           and full_name is null and phone is null), 1::bigint, 'name and phone are gone');
select is((select count(*) from public.addresses where customer_id = tests.uid(101)), 0::bigint,
          'addresses are gone');
select is((select address from public.orders where id = :o), '{}'::jsonb,
          'also from past orders');
select is((select count(*) from public.confirmations where order_id = :o), 1::bigint,
          'the business record stays');
select is((select count(*) from auth.identities where user_id = tests.uid(101)), 0::bigint,
          'the sign-in is removed');
select ok(tests.total(:o) = 2900, 'and the order keeps its total');

select * from finish();
rollback;
