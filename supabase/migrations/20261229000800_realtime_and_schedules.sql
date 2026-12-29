-- Live updates (filtered by Row Level Security) and scheduled jobs.

alter publication supabase_realtime add table
  public.orders, public.order_items, public.item_issues, public.rider_jobs;

create extension if not exists pg_cron;
create extension if not exists pg_net;

-- Calls an Edge Function with the secret key. Does nothing until the two Vault
-- secrets `project_url` and `secret_key` exist, so it is safe on any install.
create function private.invoke_function(p_name text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_url text;
  v_key text;
begin
  select decrypted_secret into v_url from vault.decrypted_secrets where name = 'project_url';
  select decrypted_secret into v_key from vault.decrypted_secrets where name = 'secret_key';
  if v_url is null or v_key is null then
    return;
  end if;
  perform net.http_post(
    url := v_url || '/functions/v1/' || p_name,
    headers := jsonb_build_object('Content-Type', 'application/json', 'apikey', v_key),
    body := '{}'::jsonb);
end;
$$;
revoke execute on function private.invoke_function from public;

select cron.schedule('process-outbox', '* * * * *',
  $$select private.invoke_function('process-outbox')$$);
-- 00:30 UTC is 03:30 in Riyadh.
select cron.schedule('retention-job', '30 0 * * *',
  $$select private.invoke_function('retention-job')$$);
