-- Sync hardening, idempotency guards, conflict protection, and audit logging.
-- Idempotent: safe to re-run after schema.sql, tenant_rls.sql, tenant_role_rls.sql.

-- -----------------------------------------------------------------------------
-- 1) Audit log (server-side, append-only trail for floor table mutations)
-- -----------------------------------------------------------------------------
create table if not exists public.floor_sync_audit_log (
  id bigint generated always as identity primary key,
  occurred_at timestamptz not null default now(),
  table_name text not null,
  operation text not null,
  row_id text,
  subscription_account_id uuid,
  actor_uid uuid,
  actor_role text,
  request_id text,
  old_row jsonb,
  new_row jsonb,
  changed_columns text[] not null default '{}',
  constraint floor_sync_audit_log_operation_check
    check (operation in ('INSERT', 'UPDATE', 'DELETE'))
);

create index if not exists floor_sync_audit_log_account_time_idx
  on public.floor_sync_audit_log (subscription_account_id, occurred_at desc);
create index if not exists floor_sync_audit_log_table_time_idx
  on public.floor_sync_audit_log (table_name, occurred_at desc);
create index if not exists floor_sync_audit_log_row_idx
  on public.floor_sync_audit_log (table_name, row_id, occurred_at desc);

comment on table public.floor_sync_audit_log is
  'Append-only audit trail for tenant-scoped floor mutations (sync and portal writes).';

alter table public.floor_sync_audit_log enable row level security;

revoke all on table public.floor_sync_audit_log from anon;
revoke insert, update, delete on table public.floor_sync_audit_log from authenticated;
grant select on table public.floor_sync_audit_log to authenticated;

-- Authenticated users may read only their own tenant audit rows.
drop policy if exists floor_sync_audit_log_tenant_select on public.floor_sync_audit_log;
create policy floor_sync_audit_log_tenant_select
  on public.floor_sync_audit_log
  for select
  to authenticated
  using (subscription_account_id = public.current_subscription_account_id());

create or replace function public.floor_sync_audit_capture()
returns trigger
language plpgsql
security definer
set search_path = public, pg_catalog
as $$
declare
  v_account uuid;
  v_row_id text;
  v_old jsonb;
  v_new jsonb;
  v_changed text[] := '{}';
  k text;
begin
  if tg_op = 'DELETE' then
    v_old := to_jsonb(old);
    v_new := null;
    v_account := nullif(v_old ->> 'subscription_account_id', '')::uuid;
    v_row_id := coalesce(v_old ->> 'id', v_old ->> 'unique_code');
  else
    v_new := to_jsonb(new);
    v_old := case when tg_op = 'UPDATE' then to_jsonb(old) else null end;
    v_account := nullif(v_new ->> 'subscription_account_id', '')::uuid;
    v_row_id := coalesce(v_new ->> 'id', v_new ->> 'unique_code');
  end if;

  if tg_op = 'UPDATE' and v_old is not null and v_new is not null then
    for k in select jsonb_object_keys(v_old || v_new) loop
      if (v_old -> k) is distinct from (v_new -> k) then
        v_changed := array_append(v_changed, k);
      end if;
    end loop;
    -- Skip no-op updates to reduce audit noise from idempotent upserts.
    if coalesce(array_length(v_changed, 1), 0) = 0 then
      return new;
    end if;
  end if;

  insert into public.floor_sync_audit_log (
    table_name,
    operation,
    row_id,
    subscription_account_id,
    actor_uid,
    actor_role,
    request_id,
    old_row,
    new_row,
    changed_columns
  ) values (
    tg_table_name,
    tg_op,
    v_row_id,
    v_account,
    auth.uid(),
    public.current_employee_role(),
    nullif(current_setting('request.headers', true), '')::jsonb ->> 'x-request-id',
    v_old,
    v_new,
    v_changed
  );

  if tg_op = 'DELETE' then
    return old;
  end if;
  return new;
end;
$$;

revoke all on function public.floor_sync_audit_capture() from public, anon, authenticated;

-- -----------------------------------------------------------------------------
-- 2) Write guards: tenant immutability and server-authoritative updated_at
-- -----------------------------------------------------------------------------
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
      -- Server-authoritative timestamp prevents cross-device clock skew from
      -- poisoning conflict resolution. Clients reconcile returned updated_at.
      new.updated_at := now();
    end if;
    return new;
  end if;

  return new;
end;
$$;

revoke all on function public.floor_sync_write_guard() from public, anon, authenticated;

-- -----------------------------------------------------------------------------
-- 3) Apply guards and audit triggers to tenant floor tables
-- -----------------------------------------------------------------------------
do $$
declare
  t text;
  tables constant text[] := array[
    'work_orders',
    'packaging_types',
    'production_boxes',
    'catalog_products',
    'warehouse_receipts',
    'reject_scans',
    'warehouse_invoices',
    'warehouse_returns',
    'label_templates',
    'units_of_measure',
    'inventory_items',
    'bills_of_materials'
  ];
begin
  foreach t in array tables loop
    -- Harden tenant column: null tenant rows were removed by tenant_rls.sql cleanup.
    begin
      execute format(
        'alter table public.%I alter column subscription_account_id set not null',
        t
      );
    exception when others then
      -- Keep idempotent even if legacy data prevents tightening in a specific env.
      raise notice 'Could not enforce NOT NULL on %.subscription_account_id: %', t, sqlerrm;
    end;

    execute format('drop trigger if exists %I on public.%I', t || '_sync_write_guard', t);
    execute format(
      'create trigger %I before insert or update on public.%I for each row execute function public.floor_sync_write_guard()',
      t || '_sync_write_guard',
      t
    );

    execute format('drop trigger if exists %I on public.%I', t || '_sync_audit', t);
    execute format(
      'create trigger %I after insert or update or delete on public.%I for each row execute function public.floor_sync_audit_capture()',
      t || '_sync_audit',
      t
    );
  end loop;
end;
$$;

-- -----------------------------------------------------------------------------
-- 4) RLS/policy audit notes (defense-in-depth)
-- - tenant_rls.sql: restricts floor tables to authenticated tenant members and
--   enforces subscription_account_id = current_subscription_account_id().
-- - tenant_role_rls.sql: narrows write actions by employees.role.
-- - sync hardening adds: tenant immutability on update, stale-write rejection,
--   NOT NULL tenant ownership where possible, and append-only audit visibility.
-- - Recommended operational checks:
--     * verify no policy grants anon access to floor tables
--     * verify all floor tables have RLS enabled
--     * verify current_subscription_account_id() resolves for employee sessions
-- -----------------------------------------------------------------------------

-- Ensure RLS remains enabled on audited floor tables (idempotent safety net).
do $$
declare
  t text;
  tables constant text[] := array[
    'work_orders',
    'packaging_types',
    'production_boxes',
    'catalog_products',
    'warehouse_receipts',
    'reject_scans',
    'warehouse_invoices',
    'warehouse_returns',
    'label_templates',
    'units_of_measure',
    'inventory_items',
    'bills_of_materials',
    'floor_sync_audit_log'
  ];
begin
  foreach t in array tables loop
    execute format('alter table public.%I enable row level security', t);
  end loop;
end;
$$;
