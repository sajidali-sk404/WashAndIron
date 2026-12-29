-- Invented data for local and hosted development. Never load into production.

insert into public.branches (id, name_ar, name_en) values
  ('00000000-0000-4000-8000-0000000000b1', 'فرع العليا', 'Olaya Branch'),
  ('00000000-0000-4000-8000-0000000000b2', 'فرع النرجس', 'Narjis Branch');

insert into public.zones (id, branch_id, name_ar, name_en, latitude, longitude, radius_m) values
  ('00000000-0000-4000-8000-0000000000c1', '00000000-0000-4000-8000-0000000000b1', 'العليا', 'Olaya', 24.690000, 46.685000, 6000),
  ('00000000-0000-4000-8000-0000000000c2', '00000000-0000-4000-8000-0000000000b2', 'النرجس', 'An Narjis', 24.835000, 46.680000, 6000);

insert into public.time_slots (id, branch_id, weekday, starts_at, ends_at, capacity)
select md5(b.id::text || d::text || s.starts_at::text)::uuid, b.id, d, s.starts_at, s.ends_at, 20
from public.branches b
cross join generate_series(0, 6) d
cross join (values (time '10:00', time '13:00'), (time '17:00', time '21:00')) s(starts_at, ends_at);

-- Users: phone sign-in with code 123456 (see config.toml).
with people(id, phone, full_name) as (
  values
    ('00000000-0000-4000-8000-000000000001'::uuid, '966500000001', 'Test Owner'),
    ('00000000-0000-4000-8000-000000000002', '966500000002', 'Test Manager One'),
    ('00000000-0000-4000-8000-000000000003', '966500000003', 'Test Dispatcher One'),
    ('00000000-0000-4000-8000-000000000004', '966500000004', 'Test Laundry One'),
    ('00000000-0000-4000-8000-000000000005', '966500000005', 'Test Rider One'),
    ('00000000-0000-4000-8000-000000000012', '966500000012', 'Test Manager Two'),
    ('00000000-0000-4000-8000-000000000014', '966500000014', 'Test Laundry Two'),
    ('00000000-0000-4000-8000-000000000015', '966500000015', 'Test Rider Two'),
    ('00000000-0000-4000-8000-000000000101', '966500000101', 'Test Customer One'),
    ('00000000-0000-4000-8000-000000000102', '966500000102', 'Test Customer Two')
), users as (
  insert into auth.users (
    instance_id, id, aud, role, phone, phone_confirmed_at, raw_app_meta_data,
    raw_user_meta_data, created_at, updated_at, confirmation_token, recovery_token,
    email_change_token_new, email_change, email_change_token_current, phone_change,
    phone_change_token, reauthentication_token)
  select '00000000-0000-0000-0000-000000000000', id, 'authenticated', 'authenticated', phone, now(),
         '{"provider":"phone","providers":["phone"]}', '{}', now(), now(),
         '', '', '', '', '', '', '', ''
  from people
  returning id
)
insert into auth.identities (user_id, provider_id, provider, identity_data, created_at, updated_at, last_sign_in_at)
select p.id, p.id::text, 'phone', jsonb_build_object('sub', p.id::text, 'phone', p.phone), now(), now(), now()
from people p join users u on u.id = p.id;

update public.profiles p set full_name = v.full_name
from (values
  ('00000000-0000-4000-8000-000000000001'::uuid, 'Test Owner'),
  ('00000000-0000-4000-8000-000000000002', 'Test Manager One'),
  ('00000000-0000-4000-8000-000000000003', 'Test Dispatcher One'),
  ('00000000-0000-4000-8000-000000000004', 'Test Laundry One'),
  ('00000000-0000-4000-8000-000000000005', 'Test Rider One'),
  ('00000000-0000-4000-8000-000000000012', 'Test Manager Two'),
  ('00000000-0000-4000-8000-000000000014', 'Test Laundry Two'),
  ('00000000-0000-4000-8000-000000000015', 'Test Rider Two'),
  ('00000000-0000-4000-8000-000000000101', 'Test Customer One'),
  ('00000000-0000-4000-8000-000000000102', 'Test Customer Two')
) v(id, full_name)
where p.id = v.id;

insert into public.staff_members (user_id, role, branch_id) values
  ('00000000-0000-4000-8000-000000000001', 'owner', null),
  ('00000000-0000-4000-8000-000000000002', 'branch_manager', '00000000-0000-4000-8000-0000000000b1'),
  ('00000000-0000-4000-8000-000000000003', 'dispatcher', '00000000-0000-4000-8000-0000000000b1'),
  ('00000000-0000-4000-8000-000000000004', 'laundry_staff', '00000000-0000-4000-8000-0000000000b1'),
  ('00000000-0000-4000-8000-000000000005', 'rider', '00000000-0000-4000-8000-0000000000b1'),
  ('00000000-0000-4000-8000-000000000012', 'branch_manager', '00000000-0000-4000-8000-0000000000b2'),
  ('00000000-0000-4000-8000-000000000014', 'laundry_staff', '00000000-0000-4000-8000-0000000000b2'),
  ('00000000-0000-4000-8000-000000000015', 'rider', '00000000-0000-4000-8000-0000000000b2');

insert into public.addresses (id, customer_id, zone_id, label, district, street, building, latitude, longitude) values
  ('00000000-0000-4000-8000-0000000000a1', '00000000-0000-4000-8000-000000000101',
   '00000000-0000-4000-8000-0000000000c1', 'Home', 'Olaya', 'Invented Street 1', '10', 24.691000, 46.686000),
  ('00000000-0000-4000-8000-0000000000a2', '00000000-0000-4000-8000-000000000102',
   '00000000-0000-4000-8000-0000000000c2', 'Home', 'An Narjis', 'Invented Street 2', '20', 24.836000, 46.681000);

insert into public.services (id, code, name_ar, name_en, sort_order, turnaround_hours) values
  ('00000000-0000-4000-8000-0000000000d1', 'wash_iron', 'غسيل وكوي عادي', 'Wash and iron', 1, 24),
  ('00000000-0000-4000-8000-0000000000d2', 'express', 'غسيل وكوي مستعجل', 'Express wash and iron', 2, 12),
  ('00000000-0000-4000-8000-0000000000d3', 'iron_only', 'كوي فقط', 'Iron only', 3, 24);

insert into public.item_types (id, name_ar, name_en, sort_order) values
  ('00000000-0000-4000-8000-0000000000e1', 'ثوب', 'Thobe', 1),
  ('00000000-0000-4000-8000-0000000000e2', 'قميص', 'Shirt', 2),
  ('00000000-0000-4000-8000-0000000000e3', 'شماغ', 'Shemagh', 3),
  ('00000000-0000-4000-8000-0000000000e4', 'غترة', 'Ghutra', 4),
  ('00000000-0000-4000-8000-0000000000e5', 'بشت', 'Bisht', 5),
  ('00000000-0000-4000-8000-0000000000e6', 'بدلة', 'Suit', 6),
  ('00000000-0000-4000-8000-0000000000e7', 'عباية', 'Abaya', 7),
  ('00000000-0000-4000-8000-0000000000e8', 'بطانية', 'Blanket', 8);

-- Prices published on the client's demo site.
insert into public.price_lists (id, name, delivery_fee_halalas, effective_from)
values ('00000000-0000-4000-8000-0000000000f1', 'Starting prices', 1200, now() - interval '1 day');

insert into public.price_list_entries (price_list_id, service_id, item_type_id, price_halalas)
select '00000000-0000-4000-8000-0000000000f1', s.service_id::uuid,
       ('00000000-0000-4000-8000-0000000000e' || v.n)::uuid, v.price
from (values
  (1, 900, 1300, 300), (2, 800, 1200, 300), (3, 800, 1200, 300), (4, 800, 1200, 300),
  (5, 3900, 5900, 1500), (6, 3900, 5200, 1500), (7, 2300, 3000, 900), (8, 2600, 3900, null)
) t(n, wash_iron, express, iron_only)
cross join lateral (values (t.wash_iron, '00000000-0000-4000-8000-0000000000d1'),
                           (t.express, '00000000-0000-4000-8000-0000000000d2'),
                           (t.iron_only, '00000000-0000-4000-8000-0000000000d3')) s(price, service_id)
cross join lateral (select t.n, s.price) v
where v.price is not null;

update public.price_lists set published_at = now()
where id = '00000000-0000-4000-8000-0000000000f1';
