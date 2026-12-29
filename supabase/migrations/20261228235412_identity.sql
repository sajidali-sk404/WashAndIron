-- Branches, zones, slots, profiles, staff, addresses, audit log.

create table public.branches (
  id uuid primary key default gen_random_uuid(),
  name_ar text not null,
  name_en text not null,
  active boolean not null default true,
  created_at timestamptz not null default now()
);

create table public.zones (
  id uuid primary key default gen_random_uuid(),
  branch_id uuid not null references public.branches (id),
  name_ar text not null,
  name_en text not null,
  active boolean not null default true,
  created_at timestamptz not null default now()
);
create index on public.zones (branch_id);

-- Weekly pickup windows, in Asia/Riyadh wall-clock time. weekday: 0 = Sunday.
create table public.time_slots (
  id uuid primary key default gen_random_uuid(),
  branch_id uuid not null references public.branches (id),
  weekday smallint not null check (weekday between 0 and 6),
  starts_at time not null,
  ends_at time not null,
  capacity integer not null check (capacity > 0),
  active boolean not null default true,
  created_at timestamptz not null default now(),
  check (ends_at > starts_at),
  unique (branch_id, weekday, starts_at)
);

create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  full_name text check (char_length(full_name) between 1 and 120),
  phone text unique check (phone ~ '^\+9665[0-9]{8}$'),
  locale text not null default 'ar' check (locale in ('ar', 'en')),
  created_at timestamptz not null default now()
);

create table public.staff_members (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null unique references public.profiles (id),
  role public.staff_role not null,
  branch_id uuid references public.branches (id),
  active boolean not null default true,
  created_at timestamptz not null default now(),
  check ((role = 'owner') = (branch_id is null))
);
create index on public.staff_members (branch_id, role) where active;

create table public.addresses (
  id uuid primary key default gen_random_uuid(),
  customer_id uuid not null default auth.uid() references public.profiles (id) on delete cascade,
  zone_id uuid not null references public.zones (id),
  label text check (char_length(label) <= 60),
  district text not null check (char_length(district) between 1 and 120),
  street text not null check (char_length(street) between 1 and 200),
  building text check (char_length(building) <= 60),
  notes text check (char_length(notes) <= 500),
  latitude numeric(9, 6) check (latitude between -90 and 90),
  longitude numeric(9, 6) check (longitude between -180 and 180),
  deleted_at timestamptz,
  created_at timestamptz not null default now()
);
create index on public.addresses (customer_id);
create index on public.addresses (zone_id);

create table public.audit_log (
  id uuid primary key default gen_random_uuid(),
  actor_id uuid,
  action text not null,
  table_name text not null,
  row_id uuid not null,
  old_data jsonb,
  new_data jsonb,
  created_at timestamptz not null default now()
);
create index on public.audit_log (table_name, row_id);

create trigger audit_log_append_only
  before update or delete on public.audit_log
  for each row execute function private.forbid_change();

-- Role helpers. They read staff_members, so removing a role takes effect at once.
create function private.has_role(variadic p_roles public.staff_role[])
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.staff_members s
    where s.user_id = (select auth.uid()) and s.active and s.role = any (p_roles)
  );
$$;

create function private.staff_branch()
returns uuid
language sql
stable
security definer
set search_path = ''
as $$
  select s.branch_id from public.staff_members s
  where s.user_id = (select auth.uid()) and s.active;
$$;

-- True for the owner, or for one of the given roles working in that branch.
create function private.works_in(p_branch_id uuid, variadic p_roles public.staff_role[])
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.staff_members s
    where s.user_id = (select auth.uid()) and s.active
      and (s.role = 'owner' or (s.role = any (p_roles) and s.branch_id = p_branch_id))
  );
$$;

revoke execute on function private.has_role, private.staff_branch, private.works_in from public;
grant execute on function private.has_role, private.staff_branch, private.works_in to authenticated;

-- Every sign-up becomes a customer profile. Nothing from user metadata is trusted.
create function private.handle_auth_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_phone text := nullif(new.phone, '');
begin
  if v_phone is not null and left(v_phone, 1) <> '+' then
    v_phone := '+' || v_phone;
  end if;

  insert into public.profiles (id, phone)
  values (new.id, v_phone)
  on conflict (id) do update set phone = excluded.phone;
  return new;
end;
$$;

create trigger on_auth_user_saved
  after insert or update of phone on auth.users
  for each row execute function private.handle_auth_user();

create function private.guard_last_owner()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if old.role = 'owner' and old.active
     and (tg_op = 'DELETE' or new.role <> 'owner' or not new.active) then
    -- Serialise concurrent owner changes.
    perform pg_advisory_xact_lock(hashtext('staff_members.owner'));
    if not exists (
      select 1 from public.staff_members s
      where s.role = 'owner' and s.active and s.id <> old.id
    ) then
      perform private.fail('last_owner');
    end if;
  end if;
  return case when tg_op = 'DELETE' then old else new end;
end;
$$;

create trigger staff_members_guard_owner
  before update or delete on public.staff_members
  for each row execute function private.guard_last_owner();

create function private.audit_row()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_old jsonb := case when tg_op <> 'INSERT' then to_jsonb(old) end;
  v_new jsonb := case when tg_op <> 'DELETE' then to_jsonb(new) end;
begin
  insert into public.audit_log (actor_id, action, table_name, row_id, old_data, new_data)
  values ((select auth.uid()), tg_op, tg_table_name,
          (coalesce(v_new, v_old) ->> 'id')::uuid, v_old, v_new);
  return null;
end;
$$;

create trigger staff_members_audit
  after insert or update or delete on public.staff_members
  for each row execute function private.audit_row();

-- Security ---------------------------------------------------------------

alter table public.branches enable row level security;
alter table public.zones enable row level security;
alter table public.time_slots enable row level security;
alter table public.profiles enable row level security;
alter table public.staff_members enable row level security;
alter table public.addresses enable row level security;
alter table public.audit_log enable row level security;

revoke all on table public.branches, public.zones, public.time_slots, public.profiles,
  public.staff_members, public.addresses, public.audit_log from anon, authenticated;

grant select, insert, update on public.branches, public.zones, public.time_slots to authenticated;
grant select on public.zones to anon;
grant select on public.profiles to authenticated;
grant update (full_name, locale) on public.profiles to authenticated;
grant select, insert on public.staff_members to authenticated;
grant update (role, branch_id, active) on public.staff_members to authenticated;
grant select, insert, update on public.addresses to authenticated;
grant select on public.audit_log to authenticated;

grant all on public.branches, public.zones, public.time_slots, public.profiles,
  public.staff_members, public.addresses to service_role;
grant select on public.audit_log to service_role;

create policy "signed in users read branches" on public.branches
  for select to authenticated
  using (active or (select private.has_role('owner')));
create policy "owner adds branches" on public.branches
  for insert to authenticated with check ((select private.has_role('owner')));
create policy "owner changes branches" on public.branches
  for update to authenticated
  using ((select private.has_role('owner'))) with check ((select private.has_role('owner')));

create policy "guests read active zones" on public.zones
  for select to anon using (active);
create policy "signed in users read zones" on public.zones
  for select to authenticated using (active or (select private.has_role('owner')));
create policy "owner adds zones" on public.zones
  for insert to authenticated with check ((select private.has_role('owner')));
create policy "owner changes zones" on public.zones
  for update to authenticated
  using ((select private.has_role('owner'))) with check ((select private.has_role('owner')));

create policy "signed in users read slots" on public.time_slots
  for select to authenticated using (active or (select private.has_role('owner')));
create policy "owner adds slots" on public.time_slots
  for insert to authenticated with check ((select private.has_role('owner')));
create policy "owner changes slots" on public.time_slots
  for update to authenticated
  using ((select private.has_role('owner'))) with check ((select private.has_role('owner')));

-- Users see their own staff row; managers and dispatchers see their branch.
create policy "staff rows visibility" on public.staff_members
  for select to authenticated
  using (
    user_id = (select auth.uid())
    or (select private.has_role('owner'))
    or (branch_id = (select private.staff_branch())
        and (select private.has_role('branch_manager', 'dispatcher')))
  );
create policy "owner adds staff" on public.staff_members
  for insert to authenticated with check ((select private.has_role('owner')));
create policy "owner changes staff" on public.staff_members
  for update to authenticated
  using ((select private.has_role('owner'))) with check ((select private.has_role('owner')));

create policy "customers read own addresses" on public.addresses
  for select to authenticated
  using (customer_id = (select auth.uid()) or (select private.has_role('owner')));
create policy "customers add own addresses" on public.addresses
  for insert to authenticated with check (customer_id = (select auth.uid()));
create policy "customers change own addresses" on public.addresses
  for update to authenticated
  using (customer_id = (select auth.uid()) or (select private.has_role('owner')))
  with check (customer_id = (select auth.uid()) or (select private.has_role('owner')));

create policy "owner reads audit log" on public.audit_log
  for select to authenticated using ((select private.has_role('owner')));

-- The profiles policies live with orders, because visibility depends on jobs.
