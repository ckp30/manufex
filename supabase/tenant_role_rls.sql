-- Role-scoped write policies inside a tenant.
-- Run after tenant_rls.sql. Idempotent.

create or replace function public.current_employee_role()
returns text
language sql
stable
security definer
set search_path = public, pg_catalog
as $$
  select role
  from public.employees
  where auth_user_id = auth.uid()
  limit 1;
$$;

revoke all on function public.current_employee_role() from public, anon;
grant execute on function public.current_employee_role() to authenticated;

comment on function public.current_employee_role() is
  'Floor employees.role for the signed-in JWT. Null for portal owners.';

create or replace function public.floor_role_can_write(p_roles text[])
returns boolean
language sql
stable
security definer
set search_path = public, pg_catalog
as $$
  select coalesce(public.current_employee_role(), '') = any (p_roles);
$$;

revoke all on function public.floor_role_can_write(text[]) from public, anon;
grant execute on function public.floor_role_can_write(text[]) to authenticated;

-- Replace write policies; keep tenant select for all authenticated members.
do $$
declare
  spec record;
begin
  for spec in
    select *
    from (
      values
        (
          'work_orders',
          array['operator', 'admin', 'ppic']::text[]
        ),
        (
          'packaging_types',
          array['operator', 'admin']::text[]
        ),
        (
          'production_boxes',
          array['operator', 'admin', 'quality_control']::text[]
        ),
        (
          'catalog_products',
          array['admin']::text[]
        ),
        (
          'label_templates',
          array['admin', 'operator']::text[]
        ),
        (
          'warehouse_receipts',
          array['warehouse_staff', 'admin']::text[]
        ),
        (
          'warehouse_invoices',
          array['warehouse_staff', 'admin']::text[]
        ),
        (
          'warehouse_returns',
          array['warehouse_staff', 'admin']::text[]
        ),
        (
          'reject_scans',
          array['quality_control', 'admin']::text[]
        ),
        (
          'units_of_measure',
          array['inventory', 'admin', 'ppic']::text[]
        ),
        (
          'inventory_items',
          array['inventory', 'admin', 'ppic']::text[]
        ),
        (
          'bills_of_materials',
          array['inventory', 'admin', 'ppic']::text[]
        )
    ) as t(table_name, roles)
  loop
    execute format(
      'drop policy if exists %I on public.%I',
      spec.table_name || '_tenant_insert',
      spec.table_name
    );
    execute format(
      'drop policy if exists %I on public.%I',
      spec.table_name || '_tenant_update',
      spec.table_name
    );
    execute format(
      'drop policy if exists %I on public.%I',
      spec.table_name || '_tenant_delete',
      spec.table_name
    );
    execute format(
      'drop policy if exists %I on public.%I',
      spec.table_name || '_role_insert',
      spec.table_name
    );
    execute format(
      'drop policy if exists %I on public.%I',
      spec.table_name || '_role_update',
      spec.table_name
    );
    execute format(
      'drop policy if exists %I on public.%I',
      spec.table_name || '_role_delete',
      spec.table_name
    );

    execute format(
      'create policy %I on public.%I for insert to authenticated '
      'with check ('
      'subscription_account_id = public.current_subscription_account_id() '
      'and public.floor_role_can_write(%L::text[])'
      ')',
      spec.table_name || '_role_insert',
      spec.table_name,
      spec.roles
    );
    execute format(
      'create policy %I on public.%I for update to authenticated '
      'using ('
      'subscription_account_id = public.current_subscription_account_id() '
      'and public.floor_role_can_write(%L::text[])'
      ') with check ('
      'subscription_account_id = public.current_subscription_account_id() '
      'and public.floor_role_can_write(%L::text[])'
      ')',
      spec.table_name || '_role_update',
      spec.table_name,
      spec.roles,
      spec.roles
    );
    execute format(
      'create policy %I on public.%I for delete to authenticated '
      'using ('
      'subscription_account_id = public.current_subscription_account_id() '
      'and public.floor_role_can_write(%L::text[])'
      ')',
      spec.table_name || '_role_delete',
      spec.table_name,
      spec.roles
    );
  end loop;
end;
$$;
