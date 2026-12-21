-- Server-authoritative updated_at for floor sync tables.
-- Fixes cross-device timestamp inconsistency caused by client clock skew.
--
-- Previous contract (schema.sql/sync_hardening.sql): clients owned updated_at and
-- server rejected stale writes when incoming updated_at < current updated_at.
-- That made skewed device clocks able to poison conflict resolution.
--
-- New contract: server sets updated_at = now() on INSERT/UPDATE for tenant floor
-- tables. Clients should treat server-returned updated_at as authoritative and
-- reconcile it into local Hive after a successful upsert.
--
-- Idempotent: safe to re-run.

create or replace function public.floor_sync_write_guard()
returns trigger
language plpgsql
security definer
set search_path = public, pg_catalog
as $$
begin
  if tg_op = 'INSERT' then
    if new.subscription_account_id is null then
      raise exception 'subscription_account_id_required' using errcode = '23502';
    end if;
    if to_jsonb(new) ? 'updated_at' then
      new.updated_at := now();
    end if;
    return new;
  end if;

  if tg_op = 'UPDATE' then
    if new.subscription_account_id is distinct from old.subscription_account_id then
      raise exception 'tenant_immutable' using errcode = '42501';
    end if;

    if (to_jsonb(new) ? 'updated_at') and (to_jsonb(old) ? 'updated_at') then
      -- Server-authoritative timestamp. Client clocks are not trusted for
      -- cross-device conflict ordering. Client-side sync uses SyncStatus/
      -- pending flags and reconciles the returned server row.
      new.updated_at := now();
    end if;
    return new;
  end if;

  return new;
end;
$$;

revoke all on function public.floor_sync_write_guard() from public, anon, authenticated;

comment on function public.floor_sync_write_guard() is
  'Enforces tenant immutability and server-authoritative updated_at for floor sync tables.';
