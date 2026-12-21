-- Tenant RLS hardening for Manufex floor tables.
-- Idempotent: safe to re-run after schema.sql baseline.

-- Resolve the caller's company: floor employee first, then portal owner.
create or replace function public.current_subscription_account_id()
returns uuid
language sql
stable
security definer
set search_path = public, pg_catalog
as $$
  select coalesce(
    (
      select subscription_account_id
      from public.employees
      where auth_user_id = auth.uid()
      limit 1
    ),
    (
      select id
      from public.subscription_accounts
      where auth_user_id = auth.uid()
      limit 1
    )
  );
$$;

revoke all on function public.current_subscription_account_id() from public, anon;
grant execute on function public.current_subscription_account_id() to authenticated;

comment on function public.current_subscription_account_id() is
  'Subscription account for the signed-in floor employee or portal owner. Used by tenant RLS policies.';

-- Drop unit FKs before changing the units primary key to a tenant composite.
alter table public.inventory_items
  drop constraint if exists inventory_items_base_uom_id_fkey;
alter table public.inventory_items
  drop constraint if exists inventory_items_base_uom_tenant_fkey;
alter table public.bills_of_materials
  drop constraint if exists bills_of_materials_base_uom_id_fkey;
alter table public.bills_of_materials
  drop constraint if exists bills_of_materials_base_uom_tenant_fkey;
alter table public.bills_of_materials
  drop constraint if exists bills_of_materials_order_uom_id_fkey;
alter table public.bills_of_materials
  drop constraint if exists bills_of_materials_order_uom_tenant_fkey;

-- Clear global unit seeds; tenants push their own copies after login.
-- Disable the system-unit guard only for this wipe.
drop trigger if exists units_of_measure_guard on public.units_of_measure;
delete from public.bills_of_materials;
delete from public.inventory_items;
delete from public.units_of_measure;

-- Tenant column on every floor table.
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
    execute format(
      'alter table public.%I add column if not exists subscription_account_id uuid references public.subscription_accounts (id) on update cascade',
      t
    );
    if exists (
      select 1
      from information_schema.columns
      where table_schema = 'public'
        and table_name = t
        and column_name = 'updated_at'
    ) then
      execute format(
        'create index if not exists %I on public.%I (subscription_account_id, updated_at)',
        t || '_account_updated_idx',
        t
      );
    elsif exists (
      select 1
      from information_schema.columns
      where table_schema = 'public'
        and table_name = t
        and column_name = 'created_at'
    ) then
      execute format(
        'create index if not exists %I on public.%I (subscription_account_id, created_at)',
        t || '_account_created_idx',
        t
      );
    else
      execute format(
        'create index if not exists %I on public.%I (subscription_account_id)',
        t || '_account_idx',
        t
      );
    end if;
  end loop;
end;
$$;

-- Units: composite primary key so each tenant can own id=pcs, id=kg, …
alter table public.units_of_measure drop constraint if exists units_of_measure_pkey;
alter table public.units_of_measure
  alter column subscription_account_id set not null;
alter table public.units_of_measure
  add primary key (subscription_account_id, id);

drop index if exists units_of_measure_code_upper_idx;
create unique index if not exists units_of_measure_account_code_upper_idx
  on public.units_of_measure (subscription_account_id, upper(btrim(code)));

drop trigger if exists units_of_measure_guard on public.units_of_measure;
create trigger units_of_measure_guard
  before update or delete on public.units_of_measure
  for each row
  execute function public.units_of_measure_guard();

-- Label templates: one "default" layout per tenant.
alter table public.label_templates drop constraint if exists label_templates_pkey;
update public.label_templates
set subscription_account_id = null
where subscription_account_id is null;
-- Orphan templates without a tenant cannot participate in the composite key.
delete from public.label_templates where subscription_account_id is null;
alter table public.label_templates
  alter column subscription_account_id set not null;
alter table public.label_templates
  add primary key (subscription_account_id, id);

-- Per-tenant uniqueness for master codes.
alter table public.work_orders drop constraint if exists work_orders_wo_code_unique;
create unique index if not exists work_orders_account_wo_code_idx
  on public.work_orders (subscription_account_id, wo_code)
  where subscription_account_id is not null;

alter table public.packaging_types drop constraint if exists packaging_types_name_unique;
create unique index if not exists packaging_types_account_name_idx
  on public.packaging_types (subscription_account_id, name)
  where subscription_account_id is not null;

alter table public.production_boxes
  drop constraint if exists production_boxes_number_per_order;
create unique index if not exists production_boxes_account_order_number_idx
  on public.production_boxes (subscription_account_id, work_order_code, box_number)
  where subscription_account_id is not null;

drop index if exists inventory_items_code_upper_idx;
create unique index if not exists inventory_items_account_code_upper_idx
  on public.inventory_items (subscription_account_id, upper(btrim(code)))
  where subscription_account_id is not null;

drop index if exists bills_of_materials_code_upper_idx;
create unique index if not exists bills_of_materials_account_code_upper_idx
  on public.bills_of_materials (subscription_account_id, upper(btrim(code)))
  where subscription_account_id is not null;

-- Composite FKs: inventory / BOM units stay inside the same tenant.
alter table public.inventory_items
  alter column subscription_account_id set not null;
create unique index if not exists inventory_items_account_id_uidx
  on public.inventory_items (subscription_account_id, id);
alter table public.inventory_items
  drop constraint if exists inventory_items_base_uom_tenant_fkey;
alter table public.inventory_items
  add constraint inventory_items_base_uom_tenant_fkey
  foreign key (subscription_account_id, base_uom_id)
  references public.units_of_measure (subscription_account_id, id)
  on update cascade;

alter table public.bills_of_materials
  alter column subscription_account_id set not null;
alter table public.bills_of_materials
  drop constraint if exists bills_of_materials_base_uom_tenant_fkey;
alter table public.bills_of_materials
  add constraint bills_of_materials_base_uom_tenant_fkey
  foreign key (subscription_account_id, base_uom_id)
  references public.units_of_measure (subscription_account_id, id)
  on update cascade;
alter table public.bills_of_materials
  drop constraint if exists bills_of_materials_order_uom_tenant_fkey;
alter table public.bills_of_materials
  add constraint bills_of_materials_order_uom_tenant_fkey
  foreign key (subscription_account_id, order_uom_id)
  references public.units_of_measure (subscription_account_id, id)
  on update cascade;

alter table public.bills_of_materials
  drop constraint if exists bills_of_materials_parent_item_id_fkey;
alter table public.bills_of_materials
  drop constraint if exists bills_of_materials_parent_item_tenant_fkey;
alter table public.bills_of_materials
  add constraint bills_of_materials_parent_item_tenant_fkey
  foreign key (subscription_account_id, parent_item_id)
  references public.inventory_items (subscription_account_id, id)
  on update cascade;

-- Replace open floor policies with tenant-scoped authenticated policies.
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
  pol record;
begin
  foreach t in array tables loop
    for pol in
      select policyname
      from pg_policies
      where schemaname = 'public' and tablename = t
    loop
      execute format('drop policy if exists %I on public.%I', pol.policyname, t);
    end loop;

    execute format('revoke all on table public.%I from anon', t);
    execute format(
      'grant select, insert, update, delete on table public.%I to authenticated',
      t
    );

    execute format(
      'create policy %I on public.%I for select to authenticated using (subscription_account_id = public.current_subscription_account_id())',
      t || '_tenant_select',
      t
    );
    execute format(
      'create policy %I on public.%I for insert to authenticated with check (subscription_account_id = public.current_subscription_account_id())',
      t || '_tenant_insert',
      t
    );
    execute format(
      'create policy %I on public.%I for update to authenticated using (subscription_account_id = public.current_subscription_account_id()) with check (subscription_account_id = public.current_subscription_account_id())',
      t || '_tenant_update',
      t
    );
    execute format(
      'create policy %I on public.%I for delete to authenticated using (subscription_account_id = public.current_subscription_account_id())',
      t || '_tenant_delete',
      t
    );
  end loop;
end;
$$;

-- mix_boxes follows production_boxes RLS via security_invoker.
create or replace view public.mix_boxes
with (security_invoker = true) as
select
  b.id,
  b.unique_code,
  b.work_order_code,
  w.product_name,
  b.packaging_name,
  b.max_capacity,
  b.current_counter,
  b.box_number,
  b.status,
  b.variance_reason,
  b.updated_at,
  b.subscription_account_id
from public.production_boxes b
left join public.work_orders w
  on w.wo_code = b.work_order_code
 and w.subscription_account_id is not distinct from b.subscription_account_id
where lower(btrim(b.packaging_name)) = 'campuran';

revoke all on table public.mix_boxes from anon;
grant select on table public.mix_boxes to authenticated;

-- Lock down privileged RPCs.
revoke all on function public.bersihkan_database_bloat() from public, anon;
grant execute on function public.bersihkan_database_bloat() to authenticated;

do $$
begin
  if to_regprocedure('public.rls_auto_enable()') is not null then
    execute 'revoke all on function public.rls_auto_enable() from public, anon, authenticated';
  end if;
end;
$$;

-- Login bootstrap stays available to anon; claim stays authenticated-only.
revoke all on function public.employee_login_by_nik(text) from public;
grant execute on function public.employee_login_by_nik(text) to anon, authenticated;
revoke all on function public.claim_employee_auth(uuid) from public, anon;
grant execute on function public.claim_employee_auth(uuid) to authenticated;

-- Orphan floor rows (null tenant) are invisible under RLS and cannot be
-- claimed safely. Drop them so sync never collides on unique keys.
delete from public.reject_scans where subscription_account_id is null;
delete from public.production_boxes where subscription_account_id is null;
delete from public.work_orders where subscription_account_id is null;
delete from public.catalog_products where subscription_account_id is null;
delete from public.packaging_types where subscription_account_id is null;
delete from public.warehouse_receipts where subscription_account_id is null;
delete from public.warehouse_invoices where subscription_account_id is null;
delete from public.warehouse_returns where subscription_account_id is null;
