-- Services, item types and versioned price lists. Money is whole halalas, VAT included.

create table public.services (
  id uuid primary key default gen_random_uuid(),
  code text not null unique,
  name_ar text not null,
  name_en text not null,
  sort_order integer not null default 0,
  active boolean not null default true,
  created_at timestamptz not null default now()
);

create table public.item_types (
  id uuid primary key default gen_random_uuid(),
  name_ar text not null,
  name_en text not null,
  -- Path in the public `catalogue` bucket. Not a pickup photo.
  image_path text,
  sort_order integer not null default 0,
  active boolean not null default true,
  created_at timestamptz not null default now()
);

create table public.price_lists (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  delivery_fee_halalas integer not null check (delivery_fee_halalas >= 0),
  effective_from timestamptz not null default now(),
  published_at timestamptz,
  published_by uuid references public.profiles (id),
  created_at timestamptz not null default now()
);
create index on public.price_lists (effective_from desc) where published_at is not null;
create index on public.price_lists (published_by);

create table public.price_list_entries (
  id uuid primary key default gen_random_uuid(),
  price_list_id uuid not null references public.price_lists (id) on delete cascade,
  service_id uuid not null references public.services (id),
  item_type_id uuid not null references public.item_types (id),
  price_halalas integer not null check (price_halalas > 0),
  created_at timestamptz not null default now(),
  unique (price_list_id, service_id, item_type_id)
);
create index on public.price_list_entries (service_id);
create index on public.price_list_entries (item_type_id);

create function private.current_price_list_id()
returns uuid
language sql
stable
security definer
set search_path = ''
as $$
  select p.id from public.price_lists p
  where p.published_at is not null and p.effective_from <= now()
  order by p.effective_from desc, p.published_at desc
  limit 1;
$$;
revoke execute on function private.current_price_list_id from public;
grant execute on function private.current_price_list_id to anon, authenticated, service_role;

-- A published list and its entries never change.
create function private.guard_price_list()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if old.published_at is not null then
    perform private.fail('price_list_published');
  end if;
  return case when tg_op = 'DELETE' then old else new end;
end;
$$;

create trigger price_lists_immutable
  before update or delete on public.price_lists
  for each row execute function private.guard_price_list();

create function private.guard_price_entry()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if exists (
    select 1 from public.price_lists p
    where p.published_at is not null
      and p.id in (
        case when tg_op <> 'INSERT' then old.price_list_id end,
        case when tg_op <> 'DELETE' then new.price_list_id end
      )
  ) then
    perform private.fail('price_list_published');
  end if;
  return case when tg_op = 'DELETE' then old else new end;
end;
$$;

create trigger price_list_entries_immutable
  before insert or update or delete on public.price_list_entries
  for each row execute function private.guard_price_entry();

create trigger price_lists_audit
  after insert or update or delete on public.price_lists
  for each row execute function private.audit_row();
create trigger item_types_audit
  after insert or update or delete on public.item_types
  for each row execute function private.audit_row();

-- Creates or replaces a draft. p_entries: [{service_id, item_type_id, price_halalas}]
create function private.save_price_list(
  p_id uuid, p_name text, p_delivery_fee_halalas integer,
  p_effective_from timestamptz, p_entries jsonb)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not private.has_role('owner') then
    perform private.fail('not_allowed');
  end if;

  if exists (select 1 from public.price_lists where id = p_id and published_at is not null) then
    perform private.fail('price_list_published');
  end if;

  insert into public.price_lists (id, name, delivery_fee_halalas, effective_from)
  values (p_id, p_name, p_delivery_fee_halalas, coalesce(p_effective_from, now()))
  on conflict (id) do update
    set name = excluded.name,
        delivery_fee_halalas = excluded.delivery_fee_halalas,
        effective_from = excluded.effective_from;

  delete from public.price_list_entries where price_list_id = p_id;
  insert into public.price_list_entries (price_list_id, service_id, item_type_id, price_halalas)
  select p_id, e.service_id, e.item_type_id, e.price_halalas
  from jsonb_to_recordset(p_entries)
    as e(service_id uuid, item_type_id uuid, price_halalas integer);

  return p_id;
end;
$$;

create function private.publish_price_list(p_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_list public.price_lists;
begin
  if not private.has_role('owner') then
    perform private.fail('not_allowed');
  end if;

  select * into v_list from public.price_lists where id = p_id for update;
  if not found then
    perform private.fail('not_found');
  end if;
  if v_list.published_at is not null then
    return;
  end if;

  if exists (
    select 1 from public.services s
    where s.active and not exists (
      select 1 from public.price_list_entries e
      where e.price_list_id = p_id and e.service_id = s.id)
  ) then
    perform private.fail('service_without_price');
  end if;

  -- A list can start now or later, never in the past.
  update public.price_lists
  set published_at = now(),
      published_by = (select auth.uid()),
      effective_from = greatest(effective_from, now())
  where id = p_id;
end;
$$;

create function public.save_price_list(
  p_id uuid, p_name text, p_delivery_fee_halalas integer,
  p_effective_from timestamptz, p_entries jsonb)
returns uuid
language sql
set search_path = ''
as $$ select private.save_price_list(p_id, p_name, p_delivery_fee_halalas, p_effective_from, p_entries); $$;

create function public.publish_price_list(p_id uuid)
returns void
language sql
set search_path = ''
as $$ select private.publish_price_list(p_id); $$;

revoke execute on function private.save_price_list, private.publish_price_list,
  public.save_price_list, public.publish_price_list from public, anon;
grant execute on function private.save_price_list, private.publish_price_list,
  public.save_price_list, public.publish_price_list to authenticated;

-- Security ---------------------------------------------------------------

alter table public.services enable row level security;
alter table public.item_types enable row level security;
alter table public.price_lists enable row level security;
alter table public.price_list_entries enable row level security;

revoke all on table public.services, public.item_types, public.price_lists,
  public.price_list_entries from anon, authenticated;

grant select on public.services, public.item_types, public.price_lists,
  public.price_list_entries to anon, authenticated;
grant insert, update on public.services, public.item_types to authenticated;
grant all on public.services, public.item_types, public.price_lists,
  public.price_list_entries to service_role;

create policy "guests read active services" on public.services
  for select to anon using (active);
create policy "signed in users read services" on public.services
  for select to authenticated using (active or (select private.has_role('owner')));
create policy "owner adds services" on public.services
  for insert to authenticated with check ((select private.has_role('owner')));
create policy "owner changes services" on public.services
  for update to authenticated
  using ((select private.has_role('owner'))) with check ((select private.has_role('owner')));

create policy "guests read active item types" on public.item_types
  for select to anon using (active);
-- Staff and customers still need the name of a retired item type on old orders.
create policy "signed in users read item types" on public.item_types
  for select to authenticated using (true);
create policy "owner adds item types" on public.item_types
  for insert to authenticated with check ((select private.has_role('owner')));
create policy "owner changes item types" on public.item_types
  for update to authenticated
  using ((select private.has_role('owner'))) with check ((select private.has_role('owner')));

create policy "guests read the current price list" on public.price_lists
  for select to anon using (id = (select private.current_price_list_id()));
create policy "signed in users read the current price list" on public.price_lists
  for select to authenticated
  using (id = (select private.current_price_list_id()) or (select private.has_role('owner')));

create policy "guests read current prices" on public.price_list_entries
  for select to anon using (price_list_id = (select private.current_price_list_id()));
create policy "signed in users read current prices" on public.price_list_entries
  for select to authenticated
  using (price_list_id = (select private.current_price_list_id())
         or (select private.has_role('owner')));
