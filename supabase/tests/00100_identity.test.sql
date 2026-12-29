begin;
select plan(18);

-- Every table in public has Row Level Security.
select is(
  (select count(*) from pg_class c join pg_namespace n on n.oid = c.relnamespace
   where n.nspname = 'public' and c.relkind = 'r' and not c.relrowsecurity),
  0::bigint, 'all public tables have RLS');

-- Guests may run nothing in public except order tracking.
select is(
  (select string_agg(p.proname, ',') from pg_proc p join pg_namespace n on n.oid = p.pronamespace
   where n.nspname = 'public' and has_function_privilege('anon', p.oid, 'execute')),
  'track_order', 'guests can execute order tracking only');

-- A new sign-up is a customer, whatever its metadata says.
insert into auth.users (instance_id, id, aud, role, phone, raw_user_meta_data)
values ('00000000-0000-0000-0000-000000000000', tests.uid(103), 'authenticated', 'authenticated',
        '966500000103', '{"role":"owner"}');
select is((select phone from public.profiles where id = tests.uid(103)), '+966500000103',
          'sign-up creates a profile with a normalised phone');

select tests.act_as(tests.uid(103));
select throws_ok(
  $$ insert into public.staff_members (user_id, role) values (tests.uid(103), 'owner') $$,
  '42501', null, 'a new sign-up cannot give itself a staff role');
select is((select count(*) from public.staff_members), 0::bigint, 'and sees no staff rows');
select throws_ok(
  $$ update public.profiles set phone = '+966511111111' where id = tests.uid(103) $$,
  '42501', null, 'the phone number cannot be edited directly');
select lives_ok(
  $$ update public.profiles set full_name = 'New Person' where id = tests.uid(103) $$,
  'the name can');
select tests.reset();

select throws_ok(
  $$ update public.profiles set phone = '0501234567' where id = tests.uid(103) $$,
  '23514', null, 'phones must be stored as +9665XXXXXXXX');

-- Only the owner writes staff.
select tests.act_as(tests.uid(2));
select throws_ok(
  $$ insert into public.staff_members (user_id, role, branch_id)
     values (tests.uid(103), 'rider', tests.ref('b1')) $$,
  '42501', null, 'a manager cannot add staff');

select tests.act_as(tests.uid(1));
select lives_ok(
  $$ insert into public.staff_members (user_id, role, branch_id)
     values (tests.uid(103), 'laundry_staff', tests.ref('b1')) $$,
  'the owner can add staff');
select throws_ok(
  $$ insert into public.staff_members (user_id, role) values (tests.uid(102), 'rider') $$,
  '23514', null, 'every role except owner needs a branch');
select ok(
  (select count(*) from public.audit_log where table_name = 'staff_members') > 0,
  'staff changes are audited');
select throws_ok(
  $$ update public.staff_members set active = false where user_id = tests.uid(1) $$,
  'P0001', 'last_owner', 'the last active owner cannot be removed');

-- Removing a role takes effect on the next request.
select tests.act_as(tests.uid(4));
select lives_ok($$ select * from public.staff_order_queue() $$, 'laundry staff read the queue');
select tests.book(gen_random_uuid());
select tests.act_as(tests.uid(4));
select ok((select count(*) from public.staff_order_queue()) > 0, 'and see branch orders');
select tests.act_as(tests.uid(1));
update public.staff_members set active = false where user_id = tests.uid(4);
select tests.act_as(tests.uid(4));
select is((select count(*) from public.staff_order_queue()), 0::bigint,
          'a removed staff member loses access at once');
select tests.reset();

select throws_ok($$ update public.audit_log set action = 'x' $$, 'P0001', 'immutable_record',
                 'the audit log is append-only');
select is(private.normalise_digits('١٢٣۴۵6'), '123456', 'Arabic and Persian digits are accepted');

select * from finish();
rollback;
