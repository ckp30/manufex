-- Allow Water Spider floor role (material issue / downtime / scrap).
-- Additive: keeps existing operator role unchanged.

alter table public.employees drop constraint if exists employees_role_check;
alter table public.employees add constraint employees_role_check check (
  role in (
    'admin',
    'operator',
    'water_spider',
    'inventory',
    'quality_control',
    'warehouse_staff',
    'sales',
    'ppic'
  )
);

-- Extend role-scoped production write access to include water_spider.
-- Keep operator permissions unchanged.
do $$
declare
  spec record;
begin
  for spec in
    select *
    from (
      values
        ('work_orders', array['operator', 'water_spider', 'admin', 'ppic']::text[]),
        ('packaging_types', array['operator', 'water_spider', 'admin']::text[]),
        ('production_boxes', array['operator', 'water_spider', 'admin', 'quality_control']::text[]),
        ('label_templates', array['admin', 'operator', 'water_spider']::text[])
    ) as t(table_name, roles)
  loop
    execute format('drop policy if exists %I on public.%I', spec.table_name || '_role_insert', spec.table_name);
    execute format('drop policy if exists %I on public.%I', spec.table_name || '_role_update', spec.table_name);
    execute format('drop policy if exists %I on public.%I', spec.table_name || '_role_delete', spec.table_name);

    execute format(
      'create policy %I on public.%I for insert to authenticated with check (subscription_account_id = public.current_subscription_account_id() and public.floor_role_can_write(%L::text[]))',
      spec.table_name || '_role_insert',
      spec.table_name,
      spec.roles
    );
    execute format(
      'create policy %I on public.%I for update to authenticated using (subscription_account_id = public.current_subscription_account_id() and public.floor_role_can_write(%L::text[])) with check (subscription_account_id = public.current_subscription_account_id() and public.floor_role_can_write(%L::text[]))',
      spec.table_name || '_role_update',
      spec.table_name,
      spec.roles,
      spec.roles
    );
    execute format(
      'create policy %I on public.%I for delete to authenticated using (subscription_account_id = public.current_subscription_account_id() and public.floor_role_can_write(%L::text[]))',
      spec.table_name || '_role_delete',
      spec.table_name,
      spec.roles
    );
  end loop;
end $$;
