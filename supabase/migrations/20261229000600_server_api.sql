-- Functions only the server (secret key) may call: payments, invoices, outbox,
-- retention, SMS limits.

-- Creates a payment record for what is still owed. Charge only after confirmation.
create function private.create_payment(p_payment_id uuid, p_order_id uuid, p_customer_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_order public.orders := private.lock_order(p_order_id);
  v_payment public.payments;
  v_due integer;
begin
  if v_order.customer_id <> p_customer_id then
    perform private.fail('not_allowed');
  end if;

  select * into v_payment from public.payments where id = p_payment_id;
  if found then
    if v_payment.order_id <> p_order_id then
      perform private.fail('not_allowed');
    end if;
  else
    if v_order.payment_method <> 'online'
       or v_order.confirmed_revision is distinct from v_order.items_revision
       or v_order.status in ('booked', 'rider_assigned', 'itemizing',
                             'awaiting_confirmation', 'cancelled') then
      perform private.fail('invalid_status');
    end if;
    v_due := v_order.total_halalas - private.net_paid(p_order_id);
    if v_due <= 0 then
      perform private.fail('nothing_due');
    end if;
    insert into public.payments (id, order_id, method, amount_halalas, provider)
    values (p_payment_id, p_order_id, 'online', v_due, 'moyasar')
    returning * into v_payment;
  end if;

  return jsonb_build_object('payment_id', v_payment.id, 'order_id', p_order_id,
                            'amount_halalas', v_payment.amount_halalas,
                            'currency', 'SAR', 'status', v_payment.status);
end;
$$;

-- p_status, p_amount and p_currency come from fetching the payment at the provider,
-- never from a redirect or a webhook body.
create function private.record_payment_result(
  p_payment_id uuid, p_provider_payment_id text, p_status public.payment_status,
  p_amount_halalas integer, p_currency text, p_event_id text default null)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_payment public.payments;
begin
  select * into v_payment from public.payments where id = p_payment_id;
  if not found then
    perform private.fail('not_found');
  end if;
  perform private.lock_order(v_payment.order_id);
  select * into v_payment from public.payments where id = p_payment_id for update;

  if p_event_id is not null then
    insert into private.webhook_events (provider, event_id) values ('moyasar', p_event_id)
    on conflict (provider, event_id) do nothing;
    if not found then
      return v_payment.status::text;
    end if;
  end if;

  if p_status = 'paid' and (p_amount_halalas is distinct from v_payment.amount_halalas
                            or p_currency is distinct from 'SAR') then
    perform private.fail('payment_mismatch');
  end if;
  if v_payment.provider_payment_id is not null
     and v_payment.provider_payment_id <> p_provider_payment_id then
    -- A second attempt for the same record is only accepted after a failure.
    if v_payment.status <> 'failed' then
      perform private.fail('payment_mismatch');
    end if;
  end if;
  if v_payment.status = 'paid' then
    return 'paid';
  end if;

  update public.payments
  set status = p_status,
      provider_payment_id = p_provider_payment_id,
      paid_at = case when p_status = 'paid' then now() end
  where id = p_payment_id;

  if p_status = 'paid' then
    perform private.enqueue('payment_received', 'paid:' || p_payment_id,
      jsonb_build_object('order_id', v_payment.order_id, 'payment_id', p_payment_id));
  end if;
  return p_status::text;
end;
$$;

create function private.create_invoice_row(
  p_order_id uuid, p_kind public.invoice_kind, p_amount integer, p_refund_id uuid)
returns uuid
language plpgsql
set search_path = ''
as $$
declare
  v_id uuid;
begin
  insert into public.invoices (order_id, kind, refund_id, amount_halalas, vat_halalas)
  values (p_order_id, p_kind, p_refund_id, p_amount, round(p_amount * 15 / 115.0))
  returning id into v_id;
  perform private.enqueue('invoice_requested', 'invoice:' || v_id,
                          jsonb_build_object('invoice_id', v_id));
  return v_id;
end;
$$;

-- When invoices are issued is still undecided, so this is an explicit staff action.
create function private.request_invoice(p_order_id uuid)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_order public.orders;
  v_id uuid;
begin
  perform private.require_user();
  v_order := private.lock_order(p_order_id);
  perform private.require_branch_role(v_order.branch_id, 'branch_manager');

  select id into v_id from public.invoices where order_id = p_order_id and kind = 'invoice';
  if found then
    return v_id;
  end if;
  if v_order.confirmed_revision is distinct from v_order.items_revision
     or v_order.status in ('cancelled', 'itemizing', 'awaiting_confirmation')
     or v_order.total_halalas = 0 then
    perform private.fail('invalid_status');
  end if;
  return private.create_invoice_row(p_order_id, 'invoice', v_order.total_halalas, null);
end;
$$;

-- A refund on an invoiced order needs a credit note.
create function private.credit_refund()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if exists (select 1 from public.invoices where order_id = new.order_id and kind = 'invoice') then
    perform private.create_invoice_row(new.order_id, 'credit_note', new.amount_halalas, new.id);
  end if;
  return new;
end;
$$;

create trigger refunds_credit_note
  after insert on public.refunds
  for each row execute function private.credit_refund();

-- Outbox ------------------------------------------------------------------

-- Hands out due rows once; they come back after 5 minutes if never completed.
create function private.claim_outbox(p_limit integer)
returns setof public.outbox
language sql
security definer
set search_path = ''
as $$
  update public.outbox o
  set attempts = o.attempts + 1, next_attempt_at = now() + interval '5 minutes'
  where o.id in (
    select id from public.outbox
    where processed_at is null and next_attempt_at <= now() and attempts < 10
    order by next_attempt_at
    limit p_limit
    for update skip locked)
  returning o.*;
$$;

create function private.complete_outbox(p_id uuid, p_error text)
returns void
language sql
security definer
set search_path = ''
as $$
  update public.outbox
  set processed_at = case when p_error is null then now() end,
      last_error = left(p_error, 200),
      next_attempt_at = case when p_error is null then next_attempt_at
                             else now() + make_interval(mins => attempts * attempts) end
  where id = p_id;
$$;

create function private.set_refund_result(
  p_refund_id uuid, p_succeeded boolean, p_provider_refund_id text)
returns void
language sql
security definer
set search_path = ''
as $$
  update public.refunds
  set status = case when p_succeeded then 'succeeded'::public.refund_status
                    else 'failed'::public.refund_status end,
      provider_refund_id = p_provider_refund_id
  where id = p_refund_id and status = 'pending';
$$;

create function private.set_invoice_result(
  p_invoice_id uuid, p_succeeded boolean, p_provider_ref text)
returns void
language sql
security definer
set search_path = ''
as $$
  update public.invoices
  set status = case when p_succeeded then 'issued'::public.invoice_status
                    else 'failed'::public.invoice_status end,
      provider_ref = p_provider_ref,
      issued_at = case when p_succeeded then now() end
  where id = p_invoice_id and status <> 'issued';
$$;

-- Retention ----------------------------------------------------------------

-- Photos of finished orders older than the retention period. Empty until it is set.
create function private.expired_photos(p_limit integer)
returns table (photo_id uuid, storage_path text)
language sql
stable
security definer
set search_path = ''
as $$
  select p.id, p.storage_path
  from private.app_settings s
  join public.item_photos p
    on p.created_at < now() - make_interval(days => (s.value #>> '{}')::integer)
  join public.orders o on o.id = p.order_id
  where s.key = 'photo_retention_days'
    and (s.value #>> '{}')::integer > 0
    and o.status in ('delivered', 'cancelled')
    and o.updated_at < now() - make_interval(days => (s.value #>> '{}')::integer)
    and not exists (select 1 from public.complaints c
                    where c.order_id = o.id and c.closed_at is null)
  limit p_limit;
$$;

-- Removes the record once the file has been deleted through the Storage API.
create function private.purge_photo(p_photo_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not exists (select 1 from private.expired_photos(100000) e where e.photo_id = p_photo_id) then
    perform private.fail('not_allowed');
  end if;
  perform set_config('app.retention_purge', 'on', true);
  delete from public.item_photos where id = p_photo_id;
  perform set_config('app.retention_purge', 'off', true);
  insert into public.audit_log (action, table_name, row_id)
  values ('RETENTION_DELETE', 'item_photos', p_photo_id);
end;
$$;

-- SMS and staff ------------------------------------------------------------

-- Every code costs money: at most 1 a minute, 5 an hour, 10 a day per number.
create function private.register_sms_send(p_phone text)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_hash text := encode(extensions.digest(ltrim(p_phone, '+'), 'sha256'), 'hex');
begin
  perform pg_advisory_xact_lock(hashtext(v_hash));
  delete from private.sms_sends where created_at < now() - interval '1 day';

  if (select count(*) filter (where created_at > now() - interval '1 minute') >= 1
          or count(*) filter (where created_at > now() - interval '1 hour') >= 5
          or count(*) >= 10
      from private.sms_sends where phone_hash = v_hash) then
    return false;
  end if;
  insert into private.sms_sends (phone_hash) values (v_hash);
  return true;
end;
$$;

create function private.find_user_id_by_phone(p_phone text)
returns uuid
language sql
stable
security definer
set search_path = ''
as $$
  select id from public.profiles where phone = p_phone;
$$;

-- Public wrappers -----------------------------------------------------------

create function public.create_payment(p_payment_id uuid, p_order_id uuid, p_customer_id uuid)
returns jsonb language sql set search_path = ''
as $$ select private.create_payment(p_payment_id, p_order_id, p_customer_id); $$;

create function public.record_payment_result(
  p_payment_id uuid, p_provider_payment_id text, p_status public.payment_status,
  p_amount_halalas integer, p_currency text, p_event_id text default null)
returns text language sql set search_path = ''
as $$ select private.record_payment_result(p_payment_id, p_provider_payment_id, p_status,
                                           p_amount_halalas, p_currency, p_event_id); $$;

create function public.request_invoice(p_order_id uuid)
returns uuid language sql set search_path = ''
as $$ select private.request_invoice(p_order_id); $$;

create function public.claim_outbox(p_limit integer default 50)
returns setof public.outbox language sql set search_path = ''
as $$ select * from private.claim_outbox(p_limit); $$;

create function public.complete_outbox(p_id uuid, p_error text default null)
returns void language sql set search_path = ''
as $$ select private.complete_outbox(p_id, p_error); $$;

create function public.set_refund_result(p_refund_id uuid, p_succeeded boolean, p_provider_refund_id text)
returns void language sql set search_path = ''
as $$ select private.set_refund_result(p_refund_id, p_succeeded, p_provider_refund_id); $$;

create function public.set_invoice_result(p_invoice_id uuid, p_succeeded boolean, p_provider_ref text)
returns void language sql set search_path = ''
as $$ select private.set_invoice_result(p_invoice_id, p_succeeded, p_provider_ref); $$;

create function public.expired_photos(p_limit integer default 100)
returns table (photo_id uuid, storage_path text) language sql stable set search_path = ''
as $$ select * from private.expired_photos(p_limit); $$;

create function public.purge_photo(p_photo_id uuid)
returns void language sql set search_path = ''
as $$ select private.purge_photo(p_photo_id); $$;

create function public.register_sms_send(p_phone text)
returns boolean language sql set search_path = ''
as $$ select private.register_sms_send(p_phone); $$;

create function public.find_user_id_by_phone(p_phone text)
returns uuid language sql stable set search_path = ''
as $$ select private.find_user_id_by_phone(p_phone); $$;

do $$
declare
  v_name text;
  v_function regprocedure;
begin
  foreach v_name in array array[
    'create_payment', 'record_payment_result', 'claim_outbox', 'complete_outbox',
    'set_refund_result', 'set_invoice_result', 'expired_photos', 'purge_photo',
    'register_sms_send', 'find_user_id_by_phone']
  loop
    for v_function in
      select p.oid::regprocedure from pg_catalog.pg_proc p
      where p.proname = v_name
        and p.pronamespace in ('public'::regnamespace, 'private'::regnamespace)
    loop
      execute format('revoke execute on function %s from public, anon, authenticated', v_function);
      execute format('grant execute on function %s to service_role', v_function);
    end loop;
  end loop;
end;
$$;

revoke execute on function public.request_invoice, private.request_invoice from public, anon;
grant execute on function public.request_invoice, private.request_invoice to authenticated;

-- Cash is handed back in person, so a manager records that it was done.
create function private.record_cash_refund(p_refund_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_branch uuid;
  v_method public.payment_method;
begin
  perform private.require_user();
  select o.branch_id, p.method into v_branch, v_method
  from public.refunds r
  join public.payments p on p.id = r.payment_id
  join public.orders o on o.id = r.order_id
  where r.id = p_refund_id;
  if not found then
    perform private.fail('not_allowed');
  end if;
  perform private.require_branch_role(v_branch, 'branch_manager');
  if v_method <> 'cash' then
    perform private.fail('invalid_status');
  end if;
  update public.refunds set status = 'succeeded' where id = p_refund_id and status = 'pending';
end;
$$;

create function public.record_cash_refund(p_refund_id uuid)
returns void language sql set search_path = ''
as $$ select private.record_cash_refund(p_refund_id); $$;

revoke execute on function public.record_cash_refund, private.record_cash_refund from public, anon;
grant execute on function public.record_cash_refund, private.record_cash_refund to authenticated;
