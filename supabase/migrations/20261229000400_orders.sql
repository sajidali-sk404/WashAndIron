-- Orders, items, photos, issues, confirmations, jobs, money and outbox tables.
-- Clients only read these; every change goes through a function.

create sequence public.order_number_seq start 1001;

create table public.orders (
  id uuid primary key default gen_random_uuid(),
  order_number text not null unique default ('WI-' || nextval('public.order_number_seq')),
  customer_id uuid not null references public.profiles (id),
  branch_id uuid not null references public.branches (id),
  zone_id uuid not null references public.zones (id),
  service_id uuid not null references public.services (id),
  price_list_id uuid not null references public.price_lists (id),
  status public.order_status not null default 'booked',
  capture_route public.capture_route,
  pickup_date date not null,
  pickup_slot_id uuid not null references public.time_slots (id),
  -- Copied at booking, so later address edits do not move the order.
  address jsonb not null,
  notes text check (char_length(notes) <= 500),
  payment_method public.payment_method not null,
  estimate jsonb not null,
  estimated_total_halalas integer not null check (estimated_total_halalas >= 0),
  delivery_fee_halalas integer not null check (delivery_fee_halalas >= 0),
  subtotal_halalas integer not null default 0 check (subtotal_halalas >= 0),
  total_halalas integer not null check (total_halalas >= 0),
  items_revision integer not null default 0,
  confirmed_revision integer,
  cancel_reason text check (char_length(cancel_reason) <= 500),
  delivered_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
alter sequence public.order_number_seq owned by public.orders.order_number;
create index on public.orders (customer_id, created_at desc);
create index on public.orders (branch_id, status);
create index on public.orders (pickup_slot_id, pickup_date) where status <> 'cancelled';
create index on public.orders (zone_id);
create index on public.orders (service_id);
create index on public.orders (price_list_id);

create table public.bags (
  id uuid primary key,
  order_id uuid not null references public.orders (id),
  seal_code text not null check (char_length(seal_code) between 1 and 40),
  created_at timestamptz not null default now(),
  unique (order_id, seal_code)
);

create table public.order_items (
  id uuid primary key,
  order_id uuid not null references public.orders (id),
  item_type_id uuid not null references public.item_types (id),
  bag_id uuid references public.bags (id),
  unit_price_halalas integer not null check (unit_price_halalas > 0),
  conditions text[] not null default '{}',
  condition_note text check (char_length(condition_note) <= 500),
  -- Listed by mistake and taken off during itemizing.
  removed_at timestamptz,
  -- Sent back to the customer after an issue.
  returned_at timestamptz,
  created_by uuid not null references public.profiles (id),
  created_at timestamptz not null default now()
);
create index on public.order_items (order_id);
create index on public.order_items (item_type_id);
create index on public.order_items (bag_id);
create index on public.order_items (created_by);

create table public.item_photos (
  id uuid primary key,
  order_id uuid not null references public.orders (id),
  item_id uuid not null references public.order_items (id),
  -- Which view of the item (1 = main). A retake of a view adds a version.
  view_no smallint not null default 1 check (view_no between 1 and 10),
  version integer not null check (version > 0),
  storage_path text not null unique,
  uploaded_by uuid not null references public.profiles (id),
  created_at timestamptz not null default now(),
  unique (item_id, view_no, version)
);
create index on public.item_photos (order_id);
create index on public.item_photos (uploaded_by);
create index on public.item_photos (created_at);

create table public.item_issues (
  id uuid primary key,
  order_id uuid not null references public.orders (id),
  item_id uuid not null references public.order_items (id),
  kind public.issue_kind not null,
  note text check (char_length(note) <= 500),
  photo_paths text[] not null default '{}',
  reported_by uuid not null references public.profiles (id),
  decision public.issue_decision,
  decided_by uuid references public.profiles (id),
  decided_at timestamptz,
  created_at timestamptz not null default now(),
  check ((decision is null) = (decided_at is null))
);
create index on public.item_issues (order_id);
create index on public.item_issues (item_id);
create unique index item_issues_one_open on public.item_issues (item_id) where decision is null;
create index on public.item_issues (reported_by);
create index on public.item_issues (decided_by);

create table public.confirmations (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.orders (id),
  revision integer not null,
  total_halalas integer not null,
  snapshot jsonb not null,
  confirmed_by uuid not null references public.profiles (id),
  created_at timestamptz not null default now(),
  unique (order_id, revision)
);
create index on public.confirmations (confirmed_by);

create table public.order_events (
  id uuid primary key default gen_random_uuid(),
  seq bigint generated always as identity,
  order_id uuid not null references public.orders (id),
  from_status public.order_status,
  to_status public.order_status not null,
  actor_id uuid,
  note text,
  created_at timestamptz not null default now()
);
create index on public.order_events (order_id, seq);

create table public.rider_jobs (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.orders (id),
  rider_id uuid not null references public.profiles (id),
  kind public.job_kind not null,
  status public.job_status not null default 'active',
  completed_at timestamptz,
  created_at timestamptz not null default now()
);
create unique index rider_jobs_one_active on public.rider_jobs (order_id, kind) where status = 'active';
create index on public.rider_jobs (rider_id, status);
create index on public.rider_jobs (order_id);

create table public.payments (
  id uuid primary key,
  order_id uuid not null references public.orders (id),
  method public.payment_method not null,
  status public.payment_status not null default 'initiated',
  amount_halalas integer not null check (amount_halalas > 0),
  provider text,
  provider_payment_id text unique,
  recorded_by uuid references public.profiles (id),
  paid_at timestamptz,
  created_at timestamptz not null default now()
);
create index on public.payments (order_id);
create index on public.payments (recorded_by);

create table public.refunds (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.orders (id),
  payment_id uuid not null references public.payments (id),
  issue_id uuid references public.item_issues (id),
  amount_halalas integer not null check (amount_halalas > 0),
  status public.refund_status not null default 'pending',
  provider_refund_id text unique,
  created_at timestamptz not null default now(),
  unique (issue_id, payment_id)
);
create index on public.refunds (order_id);
create index on public.refunds (payment_id);

create table public.invoices (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.orders (id),
  kind public.invoice_kind not null,
  status public.invoice_status not null default 'requested',
  refund_id uuid unique references public.refunds (id),
  amount_halalas integer not null check (amount_halalas > 0),
  -- VAT already contained in the amount (15%).
  vat_halalas integer not null check (vat_halalas >= 0),
  provider_ref text,
  issued_at timestamptz,
  created_at timestamptz not null default now()
);
create unique index invoices_one_per_order on public.invoices (order_id) where kind = 'invoice';
create index on public.invoices (order_id);

create table public.complaints (
  id uuid primary key,
  order_id uuid not null references public.orders (id),
  customer_id uuid not null references public.profiles (id),
  message text not null check (char_length(message) between 1 and 2000),
  response text check (char_length(response) <= 2000),
  closed_at timestamptz,
  created_at timestamptz not null default now()
);
create index on public.complaints (order_id);
create index on public.complaints (customer_id);

create table public.outbox (
  id uuid primary key default gen_random_uuid(),
  topic text not null,
  -- IDs only, never names, phone numbers, addresses or codes.
  payload jsonb not null,
  dedupe_key text not null unique,
  attempts integer not null default 0,
  next_attempt_at timestamptz not null default now(),
  processed_at timestamptz,
  last_error text,
  created_at timestamptz not null default now()
);
create index on public.outbox (next_attempt_at) where processed_at is null;

create table public.device_tokens (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references public.profiles (id) on delete cascade,
  token text not null unique check (char_length(token) between 1 and 512),
  platform text not null check (platform in ('ios', 'android', 'web')),
  created_at timestamptz not null default now()
);
create index on public.device_tokens (user_id);

create table private.delivery_codes (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null unique references public.orders (id),
  code_hash text not null,
  attempts integer not null default 0,
  created_at timestamptz not null default now()
);

create table private.webhook_events (
  id uuid primary key default gen_random_uuid(),
  provider text not null,
  event_id text not null,
  created_at timestamptz not null default now(),
  unique (provider, event_id)
);

create table private.sms_sends (
  id uuid primary key default gen_random_uuid(),
  phone_hash text not null,
  created_at timestamptz not null default now()
);
create index on private.sms_sends (phone_hash, created_at);

-- photo_retention_days is absent until decided, so nothing is deleted.
create table private.app_settings (
  id uuid primary key default gen_random_uuid(),
  key text not null unique,
  value jsonb not null,
  created_at timestamptz not null default now()
);

-- Append-only and evidence rules -----------------------------------------

create trigger confirmations_append_only
  before update or delete on public.confirmations
  for each row execute function private.forbid_change();
create trigger order_events_append_only
  before update or delete on public.order_events
  for each row execute function private.forbid_change();

-- Pickup photos cannot be edited. Only the retention job may delete them.
create function private.guard_item_photo()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if tg_op = 'DELETE' and current_setting('app.retention_purge', true) = 'on' then
    return old;
  end if;
  raise exception using message = 'immutable_record', errcode = 'P0001';
end;
$$;

create trigger item_photos_immutable
  before update or delete on public.item_photos
  for each row execute function private.guard_item_photo();

create function private.guard_invoice()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if old.status = 'issued' then
    perform private.fail('immutable_record');
  end if;
  return case when tg_op = 'DELETE' then old else new end;
end;
$$;

create trigger invoices_immutable
  before update or delete on public.invoices
  for each row execute function private.guard_invoice();

-- Who can see an order ---------------------------------------------------

create function private.has_active_job(p_order_id uuid, p_kind public.job_kind default null)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.rider_jobs j
    join public.staff_members s on s.user_id = j.rider_id and s.active and s.role = 'rider'
    where j.order_id = p_order_id and j.status = 'active'
      and j.rider_id = (select auth.uid())
      and (p_kind is null or j.kind = p_kind)
  );
$$;

-- Items, photos, issues: customer, owner, branch manager and laundry staff, assigned rider.
create function private.can_view_items(p_order_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.orders o
    where o.id = p_order_id
      and (o.customer_id = (select auth.uid())
           or private.works_in(o.branch_id, 'branch_manager', 'laundry_staff'))
  ) or private.has_active_job(p_order_id);
$$;

-- Money and complaints: customer, owner, branch manager.
create function private.can_view_money(p_order_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.orders o
    where o.id = p_order_id
      and (o.customer_id = (select auth.uid())
           or private.works_in(o.branch_id, 'branch_manager'))
  );
$$;

-- Customer details: self, owner, branch staff dealing with their orders, assigned rider.
create function private.can_view_profile(p_profile_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select p_profile_id = (select auth.uid())
    or private.has_role('owner')
    or (private.has_role('branch_manager', 'dispatcher') and (
          exists (select 1 from public.orders o
                  where o.customer_id = p_profile_id and o.branch_id = private.staff_branch())
          or exists (select 1 from public.staff_members s
                     where s.user_id = p_profile_id and s.branch_id = private.staff_branch())))
    or exists (
          select 1 from public.orders o
          where o.customer_id = p_profile_id and private.has_active_job(o.id));
$$;

revoke execute on function private.has_active_job, private.can_view_items,
  private.can_view_money, private.can_view_profile from public;
grant execute on function private.has_active_job, private.can_view_items,
  private.can_view_money, private.can_view_profile to authenticated;

-- Security ---------------------------------------------------------------

alter table public.orders enable row level security;
alter table public.bags enable row level security;
alter table public.order_items enable row level security;
alter table public.item_photos enable row level security;
alter table public.item_issues enable row level security;
alter table public.confirmations enable row level security;
alter table public.order_events enable row level security;
alter table public.rider_jobs enable row level security;
alter table public.payments enable row level security;
alter table public.refunds enable row level security;
alter table public.invoices enable row level security;
alter table public.complaints enable row level security;
alter table public.outbox enable row level security;
alter table public.device_tokens enable row level security;
alter table private.delivery_codes enable row level security;
alter table private.webhook_events enable row level security;
alter table private.sms_sends enable row level security;
alter table private.app_settings enable row level security;

revoke all on table public.orders, public.bags, public.order_items, public.item_photos,
  public.item_issues, public.confirmations, public.order_events, public.rider_jobs,
  public.payments, public.refunds, public.invoices, public.complaints, public.outbox,
  public.device_tokens from anon, authenticated;
revoke all on sequence public.order_number_seq from anon, authenticated;

grant select on public.orders, public.bags, public.order_items, public.item_photos,
  public.item_issues, public.confirmations, public.order_events, public.rider_jobs,
  public.payments, public.refunds, public.invoices, public.complaints to authenticated;
grant select, insert, update, delete on public.device_tokens to authenticated;

-- The server reads these; writes still go through functions.
grant select on public.orders, public.bags, public.order_items, public.item_photos,
  public.item_issues, public.confirmations, public.order_events, public.rider_jobs,
  public.payments, public.refunds, public.invoices, public.complaints, public.outbox,
  public.device_tokens to service_role;
grant delete on public.device_tokens to service_role;

create policy "read visible orders" on public.orders
  for select to authenticated
  using (
    customer_id = (select auth.uid())
    or (select private.has_role('owner'))
    or (branch_id = (select private.staff_branch())
        and (select private.has_role('branch_manager', 'dispatcher')))
    or private.has_active_job(id)
  );

create policy "read visible bags" on public.bags
  for select to authenticated using (private.can_view_items(order_id));
create policy "read visible items" on public.order_items
  for select to authenticated using (private.can_view_items(order_id));
create policy "read visible photos" on public.item_photos
  for select to authenticated using (private.can_view_items(order_id));
create policy "read visible issues" on public.item_issues
  for select to authenticated using (private.can_view_items(order_id));
create policy "read visible confirmations" on public.confirmations
  for select to authenticated using (private.can_view_items(order_id));

-- Dispatchers follow progress; laundry staff too. Events hold no customer details.
create policy "read visible events" on public.order_events
  for select to authenticated
  using (
    private.can_view_items(order_id)
    or exists (select 1 from public.orders o where o.id = order_id)
  );

create policy "read visible jobs" on public.rider_jobs
  for select to authenticated
  using (
    rider_id = (select auth.uid())
    or (select private.has_role('owner'))
    or ((select private.has_role('branch_manager', 'dispatcher'))
        and exists (select 1 from public.orders o
                    where o.id = order_id and o.branch_id = (select private.staff_branch())))
  );

create policy "read own or branch payments" on public.payments
  for select to authenticated using (private.can_view_money(order_id));
create policy "read own or branch refunds" on public.refunds
  for select to authenticated using (private.can_view_money(order_id));
create policy "read own or branch invoices" on public.invoices
  for select to authenticated using (private.can_view_money(order_id));
create policy "read own or branch complaints" on public.complaints
  for select to authenticated using (private.can_view_money(order_id));

create policy "read permitted profiles" on public.profiles
  for select to authenticated using (private.can_view_profile(id));
create policy "update own profile" on public.profiles
  for update to authenticated
  using (id = (select auth.uid()) or (select private.has_role('owner')))
  with check (id = (select auth.uid()) or (select private.has_role('owner')));

create policy "read own device tokens" on public.device_tokens
  for select to authenticated using (user_id = (select auth.uid()));
create policy "add own device tokens" on public.device_tokens
  for insert to authenticated with check (user_id = (select auth.uid()));
create policy "change own device tokens" on public.device_tokens
  for update to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
create policy "delete own device tokens" on public.device_tokens
  for delete to authenticated using (user_id = (select auth.uid()));
