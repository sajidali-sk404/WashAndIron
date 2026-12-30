// The tables of supabase/migrations/, in SQLite. Times are UTC ISO-8601 text, money is
// whole halalas, ids are UUID text. Rules that must hold whatever the code does are
// also triggers, at the end.
export const schema = /* sql */ `
create table if not exists branches (id text primary key, name_ar text not null, name_en text not null,
  active integer not null default 1, created_at text not null);
create table if not exists zones (id text primary key, branch_id text not null references branches(id),
  name_ar text not null, name_en text not null, active integer not null default 1,
  latitude real, longitude real, radius_m integer check (radius_m between 100 and 100000), created_at text not null,
  check ((latitude is null) = (radius_m is null) and (longitude is null) = (radius_m is null)));
create table if not exists time_slots (id text primary key, branch_id text not null references branches(id),
  weekday integer not null check (weekday between 0 and 6), starts_at text not null, ends_at text not null,
  capacity integer not null check (capacity > 0), active integer not null default 1, created_at text not null,
  check (ends_at > starts_at), unique (branch_id, weekday, starts_at));
create table if not exists profiles (id text primary key,
  full_name text check (length(full_name) between 1 and 120),
  phone text unique check (phone glob '+9665[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]'),
  email text, google_sub text unique, locale text not null default 'ar' check (locale in ('ar','en')),
  banned integer not null default 0, created_at text not null);
create table if not exists staff_members (id text primary key, user_id text not null unique references profiles(id),
  role text not null check (role in ('rider','laundry_staff','dispatcher','branch_manager','owner')),
  branch_id text references branches(id), active integer not null default 1, created_at text not null,
  check ((role = 'owner') = (branch_id is null)));
create table if not exists sessions (token_hash text primary key, user_id text not null references profiles(id),
  expires_at text not null, created_at text not null);
create index if not exists sessions_user on sessions(user_id);
create table if not exists otp_codes (phone text primary key, code_hash text not null, user_id text,
  attempts integer not null default 0, expires_at text not null);
create table if not exists otp_sends (key text not null, created_at text not null);
create index if not exists otp_sends_key on otp_sends(key, created_at);
create table if not exists auth_codes (code_hash text primary key, user_id text not null, expires_at text not null);
create table if not exists addresses (id text primary key, customer_id text not null references profiles(id),
  zone_id text not null references zones(id), label text check (length(label) <= 60),
  district text not null check (length(district) between 1 and 120),
  street text not null check (length(street) between 1 and 200), building text check (length(building) <= 60),
  notes text check (length(notes) <= 500), latitude real check (latitude between -90 and 90),
  longitude real check (longitude between -180 and 180), deleted_at text, created_at text not null);
create index if not exists addresses_customer on addresses(customer_id);
create table if not exists organizations (id text primary key, owner_id text not null unique references profiles(id),
  name text not null check (length(trim(name)) between 2 and 160), cr_number text not null, vat_number text,
  created_at text not null);
create table if not exists audit_log (id integer primary key autoincrement, actor_id text, action text not null,
  table_name text not null, row_id text not null, old_data text, new_data text, created_at text not null);
create table if not exists services (id text primary key, code text not null unique, name_ar text not null,
  name_en text not null, sort_order integer not null default 0, active integer not null default 1,
  turnaround_hours integer check (turnaround_hours > 0), created_at text not null);
create table if not exists item_types (id text primary key, name_ar text not null, name_en text not null,
  image_path text, sort_order integer not null default 0, active integer not null default 1, created_at text not null);
create table if not exists price_lists (id text primary key, name text not null,
  delivery_fee_halalas integer not null check (delivery_fee_halalas >= 0), effective_from text not null,
  published_at text, published_by text, created_at text not null);
create table if not exists price_list_entries (price_list_id text not null references price_lists(id) on delete cascade,
  service_id text not null references services(id), item_type_id text not null references item_types(id),
  price_halalas integer not null check (price_halalas > 0), primary key (price_list_id, service_id, item_type_id));
create table if not exists orders (id text primary key, order_number text not null unique,
  customer_id text not null references profiles(id), branch_id text not null references branches(id),
  zone_id text not null references zones(id), service_id text not null references services(id),
  price_list_id text not null references price_lists(id), status text not null default 'booked',
  capture_route text check (capture_route in ('door','laundry')), pickup_date text not null,
  pickup_slot_id text not null references time_slots(id), address text not null,
  notes text check (length(notes) <= 500), payment_method text not null check (payment_method in ('online','cash')),
  estimate text not null, estimated_total_halalas integer not null check (estimated_total_halalas >= 0),
  delivery_fee_halalas integer not null check (delivery_fee_halalas >= 0),
  subtotal_halalas integer not null default 0, total_halalas integer not null check (total_halalas >= 0),
  items_revision integer not null default 0, confirmed_revision integer,
  cancel_reason text check (length(cancel_reason) <= 500), delivered_at text, organization_id text, business text,
  created_at text not null, updated_at text not null);
create index if not exists orders_customer on orders(customer_id, created_at);
create index if not exists orders_branch on orders(branch_id, status);
create index if not exists orders_slot on orders(pickup_slot_id, pickup_date);
-- The time the customer typed. The slot is the opening period it falls in.
create table if not exists order_pickup_times (order_id text primary key references orders(id), time text not null);
create table if not exists bags (id text primary key, order_id text not null references orders(id),
  seal_code text not null check (length(seal_code) between 1 and 40), created_at text not null, unique (order_id, seal_code));
create table if not exists order_items (id text primary key, order_id text not null references orders(id),
  item_type_id text not null references item_types(id), bag_id text references bags(id),
  unit_price_halalas integer not null check (unit_price_halalas > 0), conditions text not null default '[]',
  condition_note text check (length(condition_note) <= 500), count_only integer not null default 0,
  removed_at text, returned_at text, created_by text not null, created_at text not null);
create index if not exists order_items_order on order_items(order_id);
create table if not exists item_photos (id text primary key, order_id text not null references orders(id),
  item_id text not null references order_items(id), view_no integer not null default 1 check (view_no between 1 and 10),
  version integer not null check (version > 0), storage_path text not null unique, uploaded_by text not null,
  created_at text not null, unique (item_id, view_no, version));
create index if not exists item_photos_order on item_photos(order_id);
create table if not exists item_issues (id text primary key, order_id text not null references orders(id),
  item_id text not null references order_items(id),
  kind text not null check (kind in ('stain','tear','damage','missing','other')),
  note text check (length(note) <= 500), photo_paths text not null default '[]', reported_by text not null,
  decision text check (decision in ('proceed','return','found')), decided_by text, decided_at text, created_at text not null);
create unique index if not exists item_issues_one_open on item_issues(item_id) where decision is null;
create index if not exists item_issues_order on item_issues(order_id);
create table if not exists confirmations (id text primary key, order_id text not null references orders(id),
  revision integer not null, total_halalas integer not null, snapshot text not null, confirmed_by text not null,
  created_at text not null, unique (order_id, revision));
create table if not exists order_events (seq integer primary key autoincrement, order_id text not null references orders(id),
  from_status text, to_status text not null, actor_id text, note text, created_at text not null);
create index if not exists order_events_order on order_events(order_id, seq);
create table if not exists rider_jobs (id text primary key, order_id text not null references orders(id),
  rider_id text not null references profiles(id), kind text not null check (kind in ('pickup','delivery')),
  status text not null default 'active' check (status in ('active','completed','cancelled')),
  completed_at text, created_at text not null);
create unique index if not exists rider_jobs_one_active on rider_jobs(order_id, kind) where status = 'active';
create index if not exists rider_jobs_rider on rider_jobs(rider_id, status);
create table if not exists payments (id text primary key, order_id text not null references orders(id),
  method text not null check (method in ('online','cash')),
  status text not null default 'initiated' check (status in ('initiated','paid','failed')),
  amount_halalas integer not null check (amount_halalas > 0), provider text, provider_payment_id text unique,
  recorded_by text, paid_at text, created_at text not null);
-- The provider's hosted payment page for one payment.
create table if not exists payment_invoices (payment_id text primary key references payments(id),
  invoice_id text not null unique, url text not null);
create index if not exists payments_order on payments(order_id);
create table if not exists refunds (id text primary key, order_id text not null references orders(id),
  payment_id text not null references payments(id), issue_id text, amount_halalas integer not null check (amount_halalas > 0),
  status text not null default 'pending' check (status in ('pending','succeeded','failed')),
  provider_refund_id text unique, created_at text not null, unique (issue_id, payment_id));
create table if not exists invoices (id text primary key, order_id text not null references orders(id),
  kind text not null check (kind in ('invoice','credit_note')),
  status text not null default 'requested' check (status in ('requested','issued','failed')), refund_id text unique,
  amount_halalas integer not null check (amount_halalas > 0), vat_halalas integer not null, provider_ref text,
  issued_at text, created_at text not null);
create unique index if not exists invoices_one_per_order on invoices(order_id) where kind = 'invoice';
create table if not exists complaints (id text primary key, order_id text not null references orders(id),
  customer_id text not null, message text not null check (length(message) between 1 and 2000),
  response text check (length(response) <= 2000), closed_at text, created_at text not null);
create table if not exists delivery_codes (order_id text primary key, code_hash text not null,
  attempts integer not null default 0, created_at text not null);
create table if not exists webhook_events (provider text not null, event_id text not null, primary key (provider, event_id));
create table if not exists outbox (id text primary key, topic text not null, payload text not null,
  dedupe_key text not null unique, attempts integer not null default 0, next_attempt_at text not null,
  processed_at text, last_error text, created_at text not null);
create table if not exists track_misses (key_hash text not null, created_at text not null);
create table if not exists notifications (id text primary key, user_id text not null references profiles(id),
  order_id text not null references orders(id), kind text not null, read_at text, created_at text not null);
create index if not exists notifications_user on notifications(user_id, created_at);
create table if not exists files (key text primary key, body blob not null);
create table if not exists app_settings (key text primary key, value text not null);
create table if not exists counters (name text primary key, value integer not null);

create trigger if not exists photos_no_update before update on item_photos begin select raise(abort, 'immutable_record'); end;
create trigger if not exists photos_no_delete before delete on item_photos
  when not exists (select 1 from app_settings where key = 'purging') begin select raise(abort, 'immutable_record'); end;
create trigger if not exists confirmations_no_update before update on confirmations begin select raise(abort, 'immutable_record'); end;
create trigger if not exists confirmations_no_delete before delete on confirmations begin select raise(abort, 'immutable_record'); end;
create trigger if not exists events_no_update before update on order_events begin select raise(abort, 'immutable_record'); end;
create trigger if not exists events_no_delete before delete on order_events begin select raise(abort, 'immutable_record'); end;
create trigger if not exists audit_no_update before update on audit_log begin select raise(abort, 'immutable_record'); end;
create trigger if not exists audit_no_delete before delete on audit_log begin select raise(abort, 'immutable_record'); end;
create trigger if not exists invoices_issued before update on invoices when old.status = 'issued'
  begin select raise(abort, 'immutable_record'); end;
create trigger if not exists lists_published before update on price_lists when old.published_at is not null
  begin select raise(abort, 'price_list_published'); end;
create trigger if not exists entries_published_add before insert on price_list_entries
  when exists (select 1 from price_lists where id = new.price_list_id and published_at is not null)
  begin select raise(abort, 'price_list_published'); end;
create trigger if not exists entries_published_change before update on price_list_entries
  when exists (select 1 from price_lists where id = old.price_list_id and published_at is not null)
  begin select raise(abort, 'price_list_published'); end;
create trigger if not exists entries_published_remove before delete on price_list_entries
  when exists (select 1 from price_lists where id = old.price_list_id and published_at is not null)
  begin select raise(abort, 'price_list_published'); end;
create trigger if not exists orders_keep_price before update of price_list_id, customer_id on orders
  when new.price_list_id <> old.price_list_id or new.customer_id <> old.customer_id
  begin select raise(abort, 'immutable_record'); end;
create trigger if not exists orders_need_approval before update of status on orders
  when new.status = 'processing' and not (new.confirmed_revision is new.items_revision
    and exists (select 1 from confirmations where order_id = new.id and revision = new.items_revision))
  begin select raise(abort, 'confirmation_required'); end;
create trigger if not exists orders_item_on_hold before update of status on orders
  when new.status in ('ready','out_for_delivery','delivered')
    and exists (select 1 from item_issues where order_id = new.id and decision is null)
  begin select raise(abort, 'item_on_hold'); end;
`;
