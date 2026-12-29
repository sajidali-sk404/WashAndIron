-- Foundation: private schema, privilege lockdown, enums, shared helpers.

-- Nothing is reachable by clients unless a later migration grants it.
alter default privileges for role postgres revoke execute on functions from public;
alter default privileges for role postgres in schema public revoke all on tables from anon, authenticated;
alter default privileges for role postgres in schema public revoke all on sequences from anon, authenticated;
alter default privileges for role postgres in schema public revoke all on functions from anon, authenticated;

create schema if not exists private;
revoke all on schema private from public;
grant usage on schema private to anon, authenticated, service_role;

create extension if not exists pgcrypto with schema extensions;

create type public.order_status as enum (
  'booked', 'rider_assigned', 'itemizing', 'awaiting_confirmation', 'confirmed',
  'received', 'processing', 'ready', 'out_for_delivery', 'delivered', 'cancelled'
);
create type public.capture_route as enum ('door', 'laundry');
-- A customer is any signed-in user without an active staff row.
create type public.staff_role as enum ('rider', 'laundry_staff', 'dispatcher', 'branch_manager', 'owner');
create type public.job_kind as enum ('pickup', 'delivery');
create type public.job_status as enum ('active', 'completed', 'cancelled');
create type public.issue_kind as enum ('stain', 'tear', 'damage', 'missing', 'other');
create type public.issue_decision as enum ('proceed', 'return', 'found');
create type public.payment_method as enum ('online', 'cash');
create type public.payment_status as enum ('initiated', 'paid', 'failed');
create type public.refund_status as enum ('pending', 'succeeded', 'failed');
create type public.invoice_kind as enum ('invoice', 'credit_note');
create type public.invoice_status as enum ('requested', 'issued', 'failed');

-- Raises an error whose message is a stable code that clients translate.
create function private.fail(p_code text, p_detail text default '')
returns void
language plpgsql
stable
set search_path = ''
as $$
begin
  raise exception using
    message = p_code,
    detail = p_detail,
    errcode = case when p_code = 'not_allowed' then '42501' else 'P0001' end;
end;
$$;

-- Arabic-Indic and Persian digits to 0-9.
create function private.normalise_digits(p_value text)
returns text
language sql
immutable
set search_path = ''
as $$
  select translate(p_value, '٠١٢٣٤٥٦٧٨٩۰۱۲۳۴۵۶۷۸۹', '01234567890123456789');
$$;

-- Shared trigger for append-only tables.
create function private.forbid_change()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  raise exception using message = 'immutable_record', errcode = 'P0001';
end;
$$;
