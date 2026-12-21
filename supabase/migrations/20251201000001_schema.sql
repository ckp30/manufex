-- Manufex local-first schema.
-- Paste into the Supabase SQL editor, or apply with the Supabase CLI.
--
-- work_orders and packaging_types are admin-managed master data.
-- production_boxes are written by the floor and pushed when online.
-- units_of_measure and inventory_items are the materials and supplies stock.
-- updated_at is server-authoritative for tenant floor tables (see
-- sync_hardening.sql / server_time_sync.sql). Clients reconcile server
-- updated_at after writes to keep cross-device ordering consistent.

create extension if not exists pgcrypto;

create table if not exists public.work_orders (
  id uuid primary key default gen_random_uuid(),
  wo_code text not null,
  product_name text not null,
  is_active boolean not null default true,
  updated_at timestamptz not null default now(),
  constraint work_orders_wo_code_unique unique (wo_code),
  constraint work_orders_wo_code_not_blank check (char_length(btrim(wo_code)) > 0),
  constraint work_orders_product_name_not_blank check (char_length(btrim(product_name)) > 0)
);

create table if not exists public.packaging_types (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  max_capacity integer not null,
  updated_at timestamptz not null default now(),
  constraint packaging_types_name_unique unique (name),
  constraint packaging_types_name_not_blank check (char_length(btrim(name)) > 0),
  constraint packaging_types_max_capacity_positive check (max_capacity > 0)
);

create table if not exists public.production_boxes (
  id uuid primary key default gen_random_uuid(),
  unique_code text not null,
  work_order_code text not null,
  packaging_name text not null,
  max_capacity integer not null,
  current_counter integer not null default 0,
  box_number integer not null,
  status text not null,
  variance_reason text,
  updated_at timestamptz not null default now(),
  constraint production_boxes_unique_code_unique unique (unique_code),
  constraint production_boxes_number_per_order unique (work_order_code, box_number),
  constraint production_boxes_unique_code_not_blank check (char_length(btrim(unique_code)) > 0),
  constraint production_boxes_work_order_code_not_blank check (char_length(btrim(work_order_code)) > 0),
  constraint production_boxes_packaging_name_not_blank check (char_length(btrim(packaging_name)) > 0),
  constraint production_boxes_max_capacity_positive check (max_capacity > 0),
  constraint production_boxes_counter_in_range check (
    current_counter >= 0 and current_counter <= max_capacity
  ),
  constraint production_boxes_box_number_positive check (box_number > 0),
  constraint production_boxes_status_check check (
    status in (
      'In-Production',
      'In-Transit',
      'Completed',
      'Locked',
      'QC-Passed'
    )
  ),
  constraint production_boxes_variance_reason_not_blank check (
    variance_reason is null or char_length(btrim(variance_reason)) > 0
  )
);

create index if not exists work_orders_updated_at_idx
  on public.work_orders (updated_at);

create index if not exists work_orders_is_active_idx
  on public.work_orders (is_active);

create index if not exists packaging_types_updated_at_idx
  on public.packaging_types (updated_at);

create index if not exists production_boxes_updated_at_idx
  on public.production_boxes (updated_at);

create index if not exists production_boxes_status_idx
  on public.production_boxes (status);

alter table public.production_boxes
  drop constraint if exists production_boxes_status_check;
alter table public.production_boxes
  add constraint production_boxes_status_check check (
    status in (
      'In-Production',
      'In-Transit',
      'Completed',
      'Locked',
      'QC-Passed'
    )
  );

comment on table public.work_orders is
  'Work orders. The app creates and updates them when online.';
comment on table public.packaging_types is
  'Packaging capacities. The app creates, updates, and deletes them when online.';
comment on table public.production_boxes is
  'Sealed production boxes. Device writes offline and pushes later.';
comment on column public.production_boxes.status is
  'In-Transit while the box is on the way to the warehouse. Completed after receipt.';
comment on column public.production_boxes.variance_reason is
  'Legacy short-receipt note. New reject claims are stored on warehouse_receipts.';

-- Columns the app writes. Safe to re-run after the original tables exist.
alter table public.work_orders
  add column if not exists barcode text not null default '',
  add column if not exists target_quantity integer not null default 1,
  add column if not exists status text not null default 'open',
  add column if not exists packaging_type_id uuid,
  add column if not exists created_at timestamptz not null default now();

alter table public.work_orders
  drop constraint if exists work_orders_target_quantity_positive;
alter table public.work_orders
  add constraint work_orders_target_quantity_positive check (target_quantity > 0);

alter table public.work_orders
  drop constraint if exists work_orders_status_check;
alter table public.work_orders
  add constraint work_orders_status_check
  check (status in (
    'open',
    'in_progress',
    'closed',
    'pending_planning',
    'released'
  ));

alter table public.packaging_types
  add column if not exists code text not null default '',
  add column if not exists created_at timestamptz not null default now();

create table if not exists public.catalog_products (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  barcode text not null,
  is_registered boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint catalog_products_name_not_blank check (char_length(btrim(name)) > 0),
  constraint catalog_products_barcode_not_blank check (char_length(btrim(barcode)) > 0),
  constraint catalog_products_barcode_unique unique (barcode)
);

create index if not exists catalog_products_updated_at_idx
  on public.catalog_products (updated_at);

comment on table public.catalog_products is
  'Products the scanner may count. The admin app creates and updates these rows.';

create table if not exists public.warehouse_receipts (
  id uuid primary key,
  production_box_id uuid not null,
  expected_quantity integer not null,
  received_quantity integer not null,
  variance_reason text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint warehouse_receipts_expected_non_negative check (expected_quantity >= 0),
  constraint warehouse_receipts_received_non_negative check (received_quantity >= 0),
  constraint warehouse_receipts_variance_reason_not_blank check (
    variance_reason is null or char_length(btrim(variance_reason)) > 0
  )
);

create index if not exists warehouse_receipts_updated_at_idx
  on public.warehouse_receipts (updated_at);

create index if not exists warehouse_receipts_box_idx
  on public.warehouse_receipts (production_box_id);

comment on table public.warehouse_receipts is
  'Warehouse counts for a sealed box. The device writes offline and pushes later.';

alter table public.warehouse_receipts
  add column if not exists reject_quantity integer not null default 0,
  add column if not exists reject_reason text;

alter table public.warehouse_receipts
  drop constraint if exists warehouse_receipts_reject_quantity_non_negative;
alter table public.warehouse_receipts
  add constraint warehouse_receipts_reject_quantity_non_negative
  check (reject_quantity >= 0);

alter table public.warehouse_receipts
  drop constraint if exists warehouse_receipts_reject_within_received;
alter table public.warehouse_receipts
  add constraint warehouse_receipts_reject_within_received
  check (reject_quantity <= received_quantity);

alter table public.warehouse_receipts
  drop constraint if exists warehouse_receipts_reject_reason_not_blank;
alter table public.warehouse_receipts
  add constraint warehouse_receipts_reject_reason_not_blank
  check (reject_reason is null or char_length(btrim(reject_reason)) > 0);

alter table public.warehouse_receipts
  drop constraint if exists warehouse_receipts_reject_reason_when_claimed;
alter table public.warehouse_receipts
  add constraint warehouse_receipts_reject_reason_when_claimed
  check (
    (reject_quantity = 0 and reject_reason is null)
    or (reject_quantity > 0 and reject_reason is not null)
  );

comment on column public.warehouse_receipts.reject_quantity is
  'Units claimed as reject by quality control after the warehouse receipt.';
comment on column public.warehouse_receipts.reject_reason is
  'Required when quality control claims a reject quantity.';

-- The Flutter app uses the publishable anon key.
-- When the device is online it may create, read, update, and delete these rows.
-- Open production boxes stay on the device until they are sealed.
grant usage on schema public to anon, authenticated;
grant select, insert, update, delete on table public.work_orders to anon, authenticated;
grant select, insert, update, delete on table public.packaging_types to anon, authenticated;
grant select, insert, update, delete on table public.production_boxes to anon, authenticated;
grant select, insert, update, delete on table public.catalog_products to anon, authenticated;
grant select, insert, update, delete on table public.warehouse_receipts to anon, authenticated;

alter table public.work_orders enable row level security;
alter table public.packaging_types enable row level security;
alter table public.production_boxes enable row level security;

drop policy if exists work_orders_select_floor on public.work_orders;
create policy work_orders_select_floor
  on public.work_orders
  for select
  to anon, authenticated
  using (true);

drop policy if exists packaging_types_select_floor on public.packaging_types;
create policy packaging_types_select_floor
  on public.packaging_types
  for select
  to anon, authenticated
  using (true);

drop policy if exists production_boxes_select_floor on public.production_boxes;
create policy production_boxes_select_floor
  on public.production_boxes
  for select
  to anon, authenticated
  using (true);

drop policy if exists production_boxes_insert_floor on public.production_boxes;
create policy production_boxes_insert_floor
  on public.production_boxes
  for insert
  to anon, authenticated
  with check (true);

drop policy if exists production_boxes_update_floor on public.production_boxes;
create policy production_boxes_update_floor
  on public.production_boxes
  for update
  to anon, authenticated
  using (true)
  with check (true);

drop policy if exists work_orders_insert_floor on public.work_orders;
create policy work_orders_insert_floor
  on public.work_orders
  for insert
  to anon, authenticated
  with check (true);

drop policy if exists work_orders_update_floor on public.work_orders;
create policy work_orders_update_floor
  on public.work_orders
  for update
  to anon, authenticated
  using (true)
  with check (true);

drop policy if exists work_orders_delete_floor on public.work_orders;
create policy work_orders_delete_floor
  on public.work_orders
  for delete
  to anon, authenticated
  using (true);

drop policy if exists packaging_types_insert_floor on public.packaging_types;
create policy packaging_types_insert_floor
  on public.packaging_types
  for insert
  to anon, authenticated
  with check (true);

drop policy if exists packaging_types_update_floor on public.packaging_types;
create policy packaging_types_update_floor
  on public.packaging_types
  for update
  to anon, authenticated
  using (true)
  with check (true);

drop policy if exists packaging_types_delete_floor on public.packaging_types;
create policy packaging_types_delete_floor
  on public.packaging_types
  for delete
  to anon, authenticated
  using (true);

drop policy if exists production_boxes_delete_floor on public.production_boxes;
create policy production_boxes_delete_floor
  on public.production_boxes
  for delete
  to anon, authenticated
  using (true);

-- Mix boxes are sealed packs whose packaging name is Campuran.
-- Open boxes stay on the device, so this view only sees rows already pushed.
drop view if exists public.custom_boxes;
drop view if exists public.mix_boxes;
create view public.mix_boxes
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
  b.updated_at
from public.production_boxes b
left join public.work_orders w
  on w.wo_code = b.work_order_code
where lower(btrim(b.packaging_name)) = 'campuran';

comment on view public.mix_boxes is
  'Sealed mix boxes. A mix box is the Campuran pack that holds leftovers of similar products.';

grant select on table public.mix_boxes to anon, authenticated;

-- One label layout for every device. The admin edits it; the floor prints it.
create table if not exists public.label_templates (
  id text primary key default 'default',
  title text not null,
  subtitle text not null default '',
  show_work_order boolean not null default true,
  show_box_number boolean not null default true,
  show_quantity boolean not null default true,
  show_detail boolean not null default true,
  show_qr boolean not null default true,
  show_payload boolean not null default true,
  updated_at timestamptz not null default now(),
  constraint label_templates_singleton check (id = 'default'),
  constraint label_templates_title_not_blank check (char_length(btrim(title)) > 0)
);

comment on table public.label_templates is
  'Thermal label heading and which lines the printer includes.';

alter table public.label_templates enable row level security;

drop policy if exists label_templates_all_floor on public.label_templates;
create policy label_templates_all_floor
  on public.label_templates
  for all
  to anon, authenticated
  using (true)
  with check (true);

grant select, insert, update, delete on table public.label_templates to anon, authenticated;

alter table public.catalog_products enable row level security;

drop policy if exists catalog_products_select_floor on public.catalog_products;
create policy catalog_products_select_floor
  on public.catalog_products
  for select
  to anon, authenticated
  using (true);

drop policy if exists catalog_products_insert_floor on public.catalog_products;
create policy catalog_products_insert_floor
  on public.catalog_products
  for insert
  to anon, authenticated
  with check (true);

drop policy if exists catalog_products_update_floor on public.catalog_products;
create policy catalog_products_update_floor
  on public.catalog_products
  for update
  to anon, authenticated
  using (true)
  with check (true);

drop policy if exists catalog_products_delete_floor on public.catalog_products;
create policy catalog_products_delete_floor
  on public.catalog_products
  for delete
  to anon, authenticated
  using (true);

alter table public.warehouse_receipts enable row level security;

drop policy if exists warehouse_receipts_select_floor on public.warehouse_receipts;
create policy warehouse_receipts_select_floor
  on public.warehouse_receipts
  for select
  to anon, authenticated
  using (true);

drop policy if exists warehouse_receipts_insert_floor on public.warehouse_receipts;
create policy warehouse_receipts_insert_floor
  on public.warehouse_receipts
  for insert
  to anon, authenticated
  with check (true);

drop policy if exists warehouse_receipts_update_floor on public.warehouse_receipts;
create policy warehouse_receipts_update_floor
  on public.warehouse_receipts
  for update
  to anon, authenticated
  using (true)
  with check (true);

drop policy if exists warehouse_receipts_delete_floor on public.warehouse_receipts;
create policy warehouse_receipts_delete_floor
  on public.warehouse_receipts
  for delete
  to anon, authenticated
  using (true);

create table if not exists public.reject_scans (
  id uuid primary key,
  barcode text not null,
  work_order_id uuid not null,
  product_name text not null,
  box_number text,
  qr_data text,
  stage text not null default 'waiting',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint reject_scans_barcode_not_blank check (char_length(btrim(barcode)) > 0),
  constraint reject_scans_product_name_not_blank check (char_length(btrim(product_name)) > 0)
);

alter table public.reject_scans
  add column if not exists box_number text,
  add column if not exists qr_data text,
  add column if not exists stage text not null default 'waiting';

alter table public.reject_scans
  drop constraint if exists reject_scans_box_number_not_blank;
alter table public.reject_scans
  add constraint reject_scans_box_number_not_blank
  check (box_number is null or char_length(btrim(box_number)) > 0);

alter table public.reject_scans
  drop constraint if exists reject_scans_qr_data_not_blank;
alter table public.reject_scans
  add constraint reject_scans_qr_data_not_blank
  check (qr_data is null or char_length(btrim(qr_data)) > 0);

alter table public.reject_scans
  drop constraint if exists reject_scans_stage_check;
alter table public.reject_scans
  add constraint reject_scans_stage_check
  check (stage in ('waiting', 'repairing', 'repaired'));

create index if not exists reject_scans_updated_at_idx
  on public.reject_scans (updated_at);

create index if not exists reject_scans_box_number_idx
  on public.reject_scans (box_number);

comment on table public.reject_scans is
  'One row per rejected unit scanned by quality control, including mixed-box packing and repair stage.';
comment on column public.reject_scans.box_number is
  'Mixed reject box number such as RB-001. Null until the unit is packed.';
comment on column public.reject_scans.qr_data is
  'Reject QR payload after the mixed box is sealed for repair stock.';
comment on column public.reject_scans.stage is
  'Repair progress for the sealed reject box that holds this unit.';

create table if not exists public.warehouse_invoices (
  id uuid primary key,
  number text not null,
  buyer_name text not null,
  product_name text not null,
  quantity integer not null,
  box_ids text not null,
  created_at timestamptz not null default now(),
  constraint warehouse_invoices_number_unique unique (number),
  constraint warehouse_invoices_quantity_positive check (quantity > 0)
);

create table if not exists public.warehouse_returns (
  id uuid primary key,
  buyer_name text not null,
  product_name text not null,
  quantity integer not null,
  created_at timestamptz not null default now(),
  constraint warehouse_returns_quantity_positive check (quantity > 0)
);

comment on table public.warehouse_invoices is
  'Created when scanned outbound boxes match a buyer demand.';
comment on table public.warehouse_returns is
  'Manual quantity of goods returned by a buyer.';

grant select, insert, update, delete on table public.warehouse_invoices to anon, authenticated;
grant select, insert, update, delete on table public.warehouse_returns to anon, authenticated;

grant select, insert, update, delete on table public.reject_scans to anon, authenticated;

alter table public.reject_scans enable row level security;

drop policy if exists reject_scans_select_floor on public.reject_scans;
create policy reject_scans_select_floor
  on public.reject_scans
  for select
  to anon, authenticated
  using (true);

drop policy if exists reject_scans_insert_floor on public.reject_scans;
create policy reject_scans_insert_floor
  on public.reject_scans
  for insert
  to anon, authenticated
  with check (true);

drop policy if exists reject_scans_update_floor on public.reject_scans;
create policy reject_scans_update_floor
  on public.reject_scans
  for update
  to anon, authenticated
  using (true)
  with check (true);

drop policy if exists reject_scans_delete_floor on public.reject_scans;
create policy reject_scans_delete_floor
  on public.reject_scans
  for delete
  to anon, authenticated
  using (true);

alter table public.warehouse_invoices enable row level security;
alter table public.warehouse_returns enable row level security;

drop policy if exists warehouse_invoices_all_floor on public.warehouse_invoices;
create policy warehouse_invoices_all_floor
  on public.warehouse_invoices
  for all
  to anon, authenticated
  using (true)
  with check (true);

drop policy if exists warehouse_returns_all_floor on public.warehouse_returns;
create policy warehouse_returns_all_floor
  on public.warehouse_returns
  for all
  to anon, authenticated
  using (true)
  with check (true);

-- Anti-bloat rule.
-- Every update leaves a dead row version. A lower autovacuum threshold reclaims
-- those versions before the table grows, and fillfactor leaves room on the page
-- so the next update does not split it.
alter table public.work_orders set (
  fillfactor = 90,
  autovacuum_vacuum_scale_factor = 0.05,
  autovacuum_vacuum_threshold = 50,
  autovacuum_analyze_scale_factor = 0.02,
  autovacuum_analyze_threshold = 50
);
alter table public.packaging_types set (
  fillfactor = 90,
  autovacuum_vacuum_scale_factor = 0.05,
  autovacuum_vacuum_threshold = 50,
  autovacuum_analyze_scale_factor = 0.02,
  autovacuum_analyze_threshold = 50
);
alter table public.production_boxes set (
  fillfactor = 80,
  autovacuum_vacuum_scale_factor = 0.05,
  autovacuum_vacuum_threshold = 50,
  autovacuum_analyze_scale_factor = 0.02,
  autovacuum_analyze_threshold = 50
);
alter table public.catalog_products set (
  fillfactor = 90,
  autovacuum_vacuum_scale_factor = 0.05,
  autovacuum_vacuum_threshold = 50,
  autovacuum_analyze_scale_factor = 0.02,
  autovacuum_analyze_threshold = 50
);
alter table public.warehouse_receipts set (
  fillfactor = 80,
  autovacuum_vacuum_scale_factor = 0.05,
  autovacuum_vacuum_threshold = 50,
  autovacuum_analyze_scale_factor = 0.02,
  autovacuum_analyze_threshold = 50
);
alter table public.reject_scans set (
  fillfactor = 90,
  autovacuum_vacuum_scale_factor = 0.05,
  autovacuum_vacuum_threshold = 50,
  autovacuum_analyze_scale_factor = 0.02,
  autovacuum_analyze_threshold = 50
);
alter table public.warehouse_invoices set (
  fillfactor = 90,
  autovacuum_vacuum_scale_factor = 0.05,
  autovacuum_vacuum_threshold = 50,
  autovacuum_analyze_scale_factor = 0.02,
  autovacuum_analyze_threshold = 50
);
alter table public.warehouse_returns set (
  fillfactor = 90,
  autovacuum_vacuum_scale_factor = 0.05,
  autovacuum_vacuum_threshold = 50,
  autovacuum_analyze_scale_factor = 0.02,
  autovacuum_analyze_threshold = 50
);

-- One row, so the check log cannot bloat the database it is watching.
create table if not exists public.database_bloat_status (
  id smallint primary key default 1,
  checked_at timestamptz not null default now(),
  bloated boolean not null default false,
  report jsonb not null default '{}'::jsonb,
  constraint database_bloat_status_singleton check (id = 1)
);

insert into public.database_bloat_status (id)
values (1)
on conflict (id) do nothing;

alter table public.database_bloat_status enable row level security;
revoke all on table public.database_bloat_status from anon, authenticated;

-- Checks dead row versions. A table is bloated when at least 1000 dead
-- versions remain and they are at least 20% of the live rows, or when 5000
-- dead versions have piled up. Bloated tables are analyzed so the planner and
-- autovacuum see the current shape. VACUUM itself stays with autovacuum,
-- because this function runs inside the RPC transaction.
create or replace function public.bersihkan_database_bloat()
returns jsonb
language plpgsql
security definer
set search_path = public, pg_catalog
as $$
declare
  watched constant text[] := array[
    'work_orders',
    'packaging_types',
    'production_boxes',
    'catalog_products',
    'warehouse_receipts',
    'reject_scans',
    'warehouse_invoices',
    'warehouse_returns',
    'units_of_measure',
    'inventory_items',
    'bills_of_materials'
  ];
  rec record;
  tables jsonb := '[]'::jsonb;
  any_bloated boolean := false;
  is_bloated boolean;
  did_analyze boolean;
begin
  for rec in
    select relname, n_live_tup, n_dead_tup
    from pg_stat_user_tables
    where schemaname = 'public'
      and relname = any (watched)
    order by relname
  loop
    is_bloated :=
      (rec.n_dead_tup >= 1000 and rec.n_dead_tup::numeric >= rec.n_live_tup * 0.2)
      or rec.n_dead_tup >= 5000;
    did_analyze := false;
    if is_bloated then
      any_bloated := true;
      execute format('analyze %I.%I', 'public', rec.relname);
      did_analyze := true;
    end if;
    tables := tables || jsonb_build_array(
      jsonb_build_object(
        'name', rec.relname,
        'live', rec.n_live_tup,
        'dead', rec.n_dead_tup,
        'bloated', is_bloated,
        'analyzed', did_analyze
      )
    );
  end loop;

  update public.database_bloat_status
  set
    checked_at = now(),
    bloated = any_bloated,
    report = jsonb_build_object(
      'checked_at', now(),
      'bloated', any_bloated,
      'tables', tables
    )
  where id = 1;

  return jsonb_build_object(
    'checked_at', now(),
    'bloated', any_bloated,
    'tables', tables
  );
end;
$$;

revoke all on function public.bersihkan_database_bloat() from public;
grant execute on function public.bersihkan_database_bloat() to anon, authenticated;

comment on function public.bersihkan_database_bloat() is
  'Checks watched tables for dead-row bloat and analyzes any table that is bloated.';

-- Commercial catalog. The floor scanner does not read these tables.
-- A transaction quota is enforced by the billing portal, never mid-scan.
create table if not exists public.pricing_plans (
  id varchar primary key,
  name varchar not null,
  description text not null,
  price_monthly numeric(14, 2),
  price_yearly numeric(14, 2),
  max_transactions_per_day integer,
  max_employees integer,
  features text[] not null default '{}',
  constraint pricing_plans_id_not_blank check (char_length(btrim(id)) > 0),
  constraint pricing_plans_name_not_blank check (char_length(btrim(name)) > 0),
  constraint pricing_plans_price_monthly_non_negative check (
    price_monthly is null or price_monthly >= 0
  ),
  constraint pricing_plans_price_yearly_non_negative check (
    price_yearly is null or price_yearly >= 0
  ),
  constraint pricing_plans_daily_cap_positive check (
    max_transactions_per_day is null or max_transactions_per_day > 0
  ),
  constraint pricing_plans_employees_positive check (
    max_employees is null or max_employees > 0
  )
);

comment on table public.pricing_plans is
  'Sellable plans. Null prices mean a custom quote. Null daily cap means unlimited.';
comment on column public.pricing_plans.price_yearly is
  'List price for twelve months before the 20% yearly discount applied by the app.';
comment on column public.pricing_plans.max_transactions_per_day is
  'Commercial daily cap. Null is unlimited. The scanner does not consult this value.';
comment on column public.pricing_plans.max_employees is
  'How many employees the subscription portal may register. Null is unlimited.';

alter table public.pricing_plans
  add column if not exists max_employees integer;

alter table public.pricing_plans
  drop constraint if exists pricing_plans_employees_positive;
alter table public.pricing_plans
  add constraint pricing_plans_employees_positive
  check (max_employees is null or max_employees > 0);

insert into public.pricing_plans (
  id,
  name,
  description,
  price_monthly,
  price_yearly,
  max_transactions_per_day,
  max_employees,
  features
)
values
  (
    'starter',
    'Starter',
    'Untuk satu pabrik yang baru mulai menghitung produksi.',
    0,
    0,
    100,
    5,
    array[
      'Hingga 100 transaksi per hari',
      'Hingga 5 karyawan',
      'Modul produksi, mutu, dan gudang',
      'Satu pabrik'
    ]
  ),
  (
    'pro',
    'Pro',
    'Untuk pabrik yang sudah berjalan dan butuh kuota harian lebih besar.',
    490000,
    5880000,
    2500,
    40,
    array[
      'Hingga 2500 transaksi per hari',
      'Hingga 40 karyawan',
      'Semua yang ada di Starter',
      'Laporan harian',
      'Dukungan prioritas'
    ]
  ),
  (
    'enterprise',
    'Enterprise',
    'Untuk beberapa pabrik. Harga mengikuti perjanjian.',
    null,
    null,
    null,
    null,
    array[
      'Transaksi tanpa batas harian',
      'Karyawan tanpa batas',
      'Beberapa pabrik',
      'Harga sesuai perjanjian',
      'Dukungan khusus'
    ]
  )
on conflict (id) do update
set
  name = excluded.name,
  description = excluded.description,
  price_monthly = excluded.price_monthly,
  price_yearly = excluded.price_yearly,
  max_transactions_per_day = excluded.max_transactions_per_day,
  max_employees = excluded.max_employees,
  features = excluded.features;

create table if not exists public.subscriptions (
  id uuid primary key default gen_random_uuid(),
  account_id text not null,
  plan_id varchar not null references public.pricing_plans (id),
  billing_cycle text not null,
  status text not null default 'active',
  period_start timestamptz not null,
  period_end timestamptz not null,
  daily_quota_remaining integer,
  quota_day date not null default (now() at time zone 'utc')::date,
  grace_until timestamptz,
  cancel_at_period_end boolean not null default false,
  canceled_at timestamptz,
  pending_plan_id varchar references public.pricing_plans (id),
  pending_billing_cycle text,
  change_effective_at timestamptz,
  auto_renew boolean not null default false,
  provider text,
  provider_customer_id text,
  provider_subscription_id text,
  last_payment_status text,
  last_payment_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint subscriptions_account_unique unique (account_id),
  constraint subscriptions_account_not_blank check (char_length(btrim(account_id)) > 0),
  constraint subscriptions_billing_cycle_check check (billing_cycle in ('monthly', 'yearly')),
  constraint subscriptions_status_check check (
    status in (
      'active',
      'past_due',
      'canceled',
      'expired',
      'pending_payment',
      'suspended'
    )
  ),
  constraint subscriptions_pending_billing_cycle_check check (
    pending_billing_cycle is null
    or pending_billing_cycle in ('monthly', 'yearly')
  ),
  constraint subscriptions_period_order check (period_end > period_start),
  constraint subscriptions_quota_non_negative check (
    daily_quota_remaining is null or daily_quota_remaining >= 0
  )
);

create index if not exists subscriptions_plan_idx
  on public.subscriptions (plan_id);

comment on table public.subscriptions is
  'One commercial subscription per issued account. Written by the billing service role after payment, not by the floor scanner.';
comment on column public.subscriptions.daily_quota_remaining is
  'Transactions still allowed today. Null means the plan has no daily cap.';
comment on column public.subscriptions.grace_until is
  'End of grace for past_due. Access may be allowed with warning until this time.';
comment on column public.subscriptions.cancel_at_period_end is
  'If true, keep active until period_end then transition server-side.';
comment on column public.subscriptions.pending_plan_id is
  'Scheduled downgrade/plan change, typically effective at period_end.';

create table if not exists public.billing_quotes (
  id uuid primary key default gen_random_uuid(),
  quote_number text not null,
  account_id text not null,
  plan_id varchar not null references public.pricing_plans (id),
  billing_cycle text not null,
  currency text not null default 'IDR',
  amount numeric(14, 2),
  lines jsonb not null default '[]'::jsonb,
  contact_sales boolean not null default false,
  issued_at timestamptz not null default now(),
  constraint billing_quotes_number_unique unique (quote_number),
  constraint billing_quotes_cycle_check check (billing_cycle in ('monthly', 'yearly')),
  constraint billing_quotes_amount_non_negative check (amount is null or amount >= 0)
);

comment on table public.billing_quotes is
  'Quotation prepared before a payment gateway charge or a printed offer. Not a tax invoice.';

create or replace function public.subscriptions_apply_plan_quota()
returns trigger
language plpgsql
set search_path = public, pg_catalog
as $$
declare
  cap integer;
begin
  select max_transactions_per_day
  into cap
  from public.pricing_plans
  where id = new.plan_id;

  if tg_op = 'INSERT'
     or new.plan_id is distinct from old.plan_id
     or new.quota_day is distinct from (now() at time zone 'utc')::date
     or new.daily_quota_remaining is null then
    new.quota_day := (now() at time zone 'utc')::date;
    new.daily_quota_remaining := cap;
  end if;
  new.updated_at := now();
  return new;
end;
$$;

drop trigger if exists subscriptions_apply_plan_quota on public.subscriptions;
create trigger subscriptions_apply_plan_quota
  before insert or update of plan_id, quota_day, daily_quota_remaining
  on public.subscriptions
  for each row
  execute function public.subscriptions_apply_plan_quota();

alter table public.pricing_plans enable row level security;
alter table public.subscriptions enable row level security;
alter table public.billing_quotes enable row level security;

grant select on table public.pricing_plans to anon, authenticated;
revoke insert, update, delete on table public.pricing_plans from anon, authenticated;
revoke all on table public.subscriptions from anon, authenticated;
revoke all on table public.billing_quotes from anon, authenticated;

drop policy if exists pricing_plans_public_read on public.pricing_plans;
create policy pricing_plans_public_read
  on public.pricing_plans
  for select
  to anon, authenticated
  using (true);

-- Subscription portal. The floor app does not read or write these rows.
create table if not exists public.subscription_accounts (
  id uuid primary key default gen_random_uuid(),
  auth_user_id uuid not null,
  email text not null,
  created_at timestamptz not null default now(),
  constraint subscription_accounts_auth_unique unique (auth_user_id),
  constraint subscription_accounts_email_not_blank check (char_length(btrim(email)) > 0)
);

comment on table public.subscription_accounts is
  'One portal account per Supabase Auth user. Created after Google sign-in.';

alter table public.subscription_accounts
  add column if not exists role text not null default 'owner',
  add column if not exists display_name text,
  add column if not exists avatar_url text,
  add column if not exists email_code_sent_at timestamptz,
  add column if not exists email_verified_at timestamptz,
  add column if not exists legal_name text,
  add column if not exists entity_type text,
  add column if not exists npwp text,
  add column if not exists nib text,
  add column if not exists address text,
  add column if not exists city text,
  add column if not exists province text,
  add column if not exists postal_code text,
  add column if not exists company_phone text,
  add column if not exists billing_email text,
  add column if not exists contact_name text,
  add column if not exists contact_title text,
  add column if not exists contact_phone text,
  add column if not exists npwp_hint text,
  add column if not exists nib_hint text,
  add column if not exists company_phone_hint text,
  add column if not exists contact_phone_hint text,
  add column if not exists account_number_hint text,
  add column if not exists payment_method text,
  add column if not exists bank_name text,
  add column if not exists account_holder text,
  add column if not exists account_number text,
  add column if not exists card_brand text,
  add column if not exists card_last_four text,
  add column if not exists cardholder_name text,
  add column if not exists invoice_term_days integer;

comment on column public.subscription_accounts.email_verified_at is
  'Set after the Google account holder confirms the email code. Google sign-in alone does not set it.';
comment on column public.subscription_accounts.role is
  'Portal account role. Owner manages billing, company profile, and employee invites.';
comment on column public.subscription_accounts.card_last_four is
  'Last four digits only. The full card number and CVV are never stored.';
comment on column public.subscription_accounts.npwp is
  'Sealed tax id. Optional. The portal can read npwp_hint only.';
comment on column public.subscription_accounts.nib is
  'Sealed business id. Optional. The portal can read nib_hint only.';
comment on column public.subscription_accounts.account_number is
  'Sealed bank account. The portal can read account_number_hint only.';

alter table public.subscription_accounts
  drop constraint if exists subscription_accounts_role_check;
alter table public.subscription_accounts
  add constraint subscription_accounts_role_check
  check (role in ('owner', 'admin', 'billing'));

alter table public.subscription_accounts
  drop constraint if exists subscription_accounts_entity_type_check;
alter table public.subscription_accounts
  add constraint subscription_accounts_entity_type_check
  check (
    entity_type is null
    or entity_type in ('pt', 'cv', 'firma', 'ud', 'yayasan', 'koperasi', 'perorangan')
  );

alter table public.subscription_accounts
  drop constraint if exists subscription_accounts_npwp_check;
alter table public.subscription_accounts
  add constraint subscription_accounts_npwp_check
  check (npwp is null or npwp ~ '^[0-9]{15,16}$' or npwp ~ '^s1:');

alter table public.subscription_accounts
  drop constraint if exists subscription_accounts_nib_check;
alter table public.subscription_accounts
  add constraint subscription_accounts_nib_check
  check (nib is null or nib ~ '^[0-9]{13}$' or nib ~ '^s1:');

alter table public.subscription_accounts
  drop constraint if exists subscription_accounts_npwp_hint_check;
alter table public.subscription_accounts
  add constraint subscription_accounts_npwp_hint_check
  check (npwp_hint is null or npwp_hint ~ '^[0-9]{4}$');

alter table public.subscription_accounts
  drop constraint if exists subscription_accounts_nib_hint_check;
alter table public.subscription_accounts
  add constraint subscription_accounts_nib_hint_check
  check (nib_hint is null or nib_hint ~ '^[0-9]{4}$');

alter table public.subscription_accounts
  drop constraint if exists subscription_accounts_postal_code_check;
alter table public.subscription_accounts
  add constraint subscription_accounts_postal_code_check
  check (postal_code is null or postal_code ~ '^[0-9]{5}$');

alter table public.subscription_accounts
  drop constraint if exists subscription_accounts_company_phone_check;
alter table public.subscription_accounts
  add constraint subscription_accounts_company_phone_check
  check (company_phone is null or company_phone ~ '^[0-9]{8,16}$' or company_phone ~ '^s1:');

alter table public.subscription_accounts
  drop constraint if exists subscription_accounts_contact_phone_check;
alter table public.subscription_accounts
  add constraint subscription_accounts_contact_phone_check
  check (contact_phone is null or contact_phone ~ '^[0-9]{8,16}$' or contact_phone ~ '^s1:');

alter table public.subscription_accounts
  drop constraint if exists subscription_accounts_company_phone_hint_check;
alter table public.subscription_accounts
  add constraint subscription_accounts_company_phone_hint_check
  check (company_phone_hint is null or company_phone_hint ~ '^[0-9]{4}$');

alter table public.subscription_accounts
  drop constraint if exists subscription_accounts_contact_phone_hint_check;
alter table public.subscription_accounts
  add constraint subscription_accounts_contact_phone_hint_check
  check (contact_phone_hint is null or contact_phone_hint ~ '^[0-9]{4}$');

alter table public.subscription_accounts
  drop constraint if exists subscription_accounts_account_number_hint_check;
alter table public.subscription_accounts
  add constraint subscription_accounts_account_number_hint_check
  check (account_number_hint is null or account_number_hint ~ '^[0-9]{4}$');

alter table public.subscription_accounts
  drop constraint if exists subscription_accounts_billing_email_check;
alter table public.subscription_accounts
  add constraint subscription_accounts_billing_email_check
  check (
    billing_email is null
    or billing_email ~ '^[^[:space:]@]+@[^[:space:]@]+\.[^[:space:]@]+$'
  );

alter table public.subscription_accounts
  drop constraint if exists subscription_accounts_payment_shape_check;
alter table public.subscription_accounts
  add constraint subscription_accounts_payment_shape_check
  check (
    payment_method is null
    or (
      payment_method = 'bank_transfer'
      and char_length(btrim(bank_name)) > 0
      and char_length(btrim(account_holder)) > 0
      and (account_number ~ '^s1:' or account_number ~ '^[0-9]{6,20}$')
      and card_brand is null
      and card_last_four is null
      and cardholder_name is null
      and invoice_term_days is null
    )
    or (
      payment_method = 'card'
      and card_brand in ('visa', 'mastercard', 'jcb')
      and char_length(btrim(cardholder_name)) > 0
      and card_last_four ~ '^[0-9]{4}$'
      and bank_name is null
      and account_holder is null
      and account_number is null
      and invoice_term_days is null
    )
    or (
      payment_method = 'invoice'
      and invoice_term_days in (14, 30)
      and bank_name is null
      and account_holder is null
      and account_number is null
      and card_brand is null
      and card_last_four is null
      and cardholder_name is null
    )
  );

create table if not exists public.employees (
  id uuid primary key default gen_random_uuid(),
  subscription_account_id uuid not null references public.subscription_accounts (id),
  employee_number text not null,
  name text not null,
  role text not null,
  email text not null,
  phone text not null,
  app_link_sent_at timestamptz,
  auth_user_id uuid,
  created_at timestamptz not null default now(),
  constraint employees_number_per_account unique (subscription_account_id, employee_number),
  constraint employees_email_per_account unique (subscription_account_id, email),
  constraint employees_number_not_blank check (char_length(btrim(employee_number)) > 0),
  constraint employees_name_not_blank check (char_length(btrim(name)) > 0),
  constraint employees_email_not_blank check (char_length(btrim(email)) > 0),
  constraint employees_phone_not_blank check (char_length(btrim(phone)) > 0),
  constraint employees_role_check check (
    role in (
      'operator',
      'warehouse_staff',
      'quality_control',
      'admin',
      'inventory',
      'sales',
      'ppic'
    )
  )
);

alter table public.employees
  add column if not exists auth_user_id uuid;

alter table public.employees drop constraint if exists employees_role_check;
alter table public.employees add constraint employees_role_check check (
  role in (
    'operator',
    'warehouse_staff',
    'quality_control',
    'admin',
    'inventory',
    'sales',
    'ppic'
  )
);

alter table public.employees drop constraint if exists employees_auth_user_unique;
alter table public.employees
  add constraint employees_auth_user_unique unique (auth_user_id);

create index if not exists employees_account_idx
  on public.employees (subscription_account_id);

create index if not exists employees_number_login_idx
  on public.employees (lower(btrim(employee_number)));

comment on table public.employees is
  'Employees a subscriber registers. The app download link is emailed after insert.';
comment on column public.employees.employee_number is
  'Nomor induk (NIK) used as the floor-app username.';
comment on column public.employees.auth_user_id is
  'Supabase Auth user linked after the employee sets a password.';

create or replace function public.employees_enforce_plan_limit()
returns trigger
language plpgsql
set search_path = public, pg_catalog
as $$
declare
  cap integer;
  current_count integer;
begin
  select pricing_plans.max_employees
  into cap
  from public.subscriptions
  join public.pricing_plans on pricing_plans.id = subscriptions.plan_id
  where subscriptions.account_id = new.subscription_account_id::text
    and subscriptions.status = 'active';

  if not found then
    raise exception 'subscription_required';
  end if;

  if cap is null then
    return new;
  end if;

  select count(*)
  into current_count
  from public.employees
  where subscription_account_id = new.subscription_account_id;

  if tg_op = 'UPDATE' and old.subscription_account_id = new.subscription_account_id then
    current_count := current_count - 1;
  end if;

  if current_count >= cap then
    raise exception 'employee_limit';
  end if;
  return new;
end;
$$;

drop trigger if exists employees_enforce_plan_limit on public.employees;
create trigger employees_enforce_plan_limit
  before insert or update of subscription_account_id
  on public.employees
  for each row
  execute function public.employees_enforce_plan_limit();

alter table public.subscription_accounts enable row level security;
alter table public.employees enable row level security;

revoke all on table public.subscription_accounts from anon;
revoke all on table public.employees from anon;
grant select, insert, update on table public.subscription_accounts to authenticated;
grant select, insert, update on table public.subscriptions to authenticated;
grant select, insert on table public.employees to authenticated;
grant update (app_link_sent_at) on table public.employees to authenticated;

revoke select (
  npwp,
  nib,
  company_phone,
  contact_phone,
  account_number
) on table public.subscription_accounts from anon, authenticated;

-- Sensitive values are sealed in the database. The key lives in the database
-- setting app.field_key and is never stored in the app or this file.
-- Install it once, outside git:
--   alter database postgres set app.field_key = '<at least 32 random characters>';
create schema if not exists private;
revoke all on schema private from public;
revoke all on schema private from anon, authenticated;

create or replace function private.pgp_encrypt(plain text, secret text)
returns bytea
language plpgsql
security definer
set search_path = public, extensions, pg_catalog
as $$
begin
  return pgp_sym_encrypt(plain, secret, 'cipher-algo=aes256');
end;
$$;

create or replace function private.seal(plain text)
returns text
language plpgsql
security definer
set search_path = pg_catalog
as $$
declare
  secret text := current_setting('app.field_key', true);
begin
  if secret is null or length(secret) < 32 then
    raise exception 'field_key_missing';
  end if;
  return 's1:' || encode(private.pgp_encrypt(plain, secret), 'base64');
end;
$$;

create or replace function private.seal_field(
  raw text,
  previous text,
  previous_hint text,
  digit_pattern text,
  is_update boolean,
  error_code text
) returns table (stored text, hint text)
language plpgsql
security definer
set search_path = pg_catalog
as $$
begin
  if raw is null then
    stored := null;
    hint := null;
    return next;
    return;
  end if;
  if is_update
     and raw is not distinct from previous
     and (previous is null or previous ~ '^s1:') then
    stored := previous;
    hint := previous_hint;
    return next;
    return;
  end if;
  if raw ~ '^s1:' then
    if is_update then
      stored := previous;
      hint := previous_hint;
      return next;
      return;
    end if;
    raise exception '%', error_code;
  end if;
  if raw !~ digit_pattern then
    raise exception '%', error_code;
  end if;
  hint := right(raw, 4);
  stored := private.seal(raw);
  return next;
end;
$$;

revoke all on function private.pgp_encrypt(text, text) from public, anon, authenticated;
revoke all on function private.seal(text) from public, anon, authenticated;
revoke all on function private.seal_field(text, text, text, text, boolean, text) from public, anon, authenticated;

create or replace function private.seal_subscription_account()
returns trigger
language plpgsql
security definer
set search_path = pg_catalog
as $$
declare
  sealed record;
  updating boolean := tg_op = 'UPDATE';
begin
  select * into sealed from private.seal_field(
    new.npwp,
    case when updating then old.npwp else null end,
    case when updating then old.npwp_hint else null end,
    '^[0-9]{15,16}$',
    updating,
    'invalid_npwp'
  );
  new.npwp := sealed.stored;
  new.npwp_hint := sealed.hint;

  select * into sealed from private.seal_field(
    new.nib,
    case when updating then old.nib else null end,
    case when updating then old.nib_hint else null end,
    '^[0-9]{13}$',
    updating,
    'invalid_nib'
  );
  new.nib := sealed.stored;
  new.nib_hint := sealed.hint;

  select * into sealed from private.seal_field(
    new.company_phone,
    case when updating then old.company_phone else null end,
    case when updating then old.company_phone_hint else null end,
    '^[0-9]{8,16}$',
    updating,
    'invalid_phone'
  );
  new.company_phone := sealed.stored;
  new.company_phone_hint := sealed.hint;

  select * into sealed from private.seal_field(
    new.contact_phone,
    case when updating then old.contact_phone else null end,
    case when updating then old.contact_phone_hint else null end,
    '^[0-9]{8,16}$',
    updating,
    'invalid_phone'
  );
  new.contact_phone := sealed.stored;
  new.contact_phone_hint := sealed.hint;

  select * into sealed from private.seal_field(
    new.account_number,
    case when updating then old.account_number else null end,
    case when updating then old.account_number_hint else null end,
    '^[0-9]{6,20}$',
    updating,
    'invalid_account_number'
  );
  new.account_number := sealed.stored;
  new.account_number_hint := sealed.hint;
  return new;
end;
$$;

revoke all on function private.seal_subscription_account() from public, anon, authenticated;
grant usage on schema private to authenticated;
grant execute on function private.seal_subscription_account() to authenticated;

drop trigger if exists seal_subscription_account on public.subscription_accounts;
create trigger seal_subscription_account
  before insert or update
  on public.subscription_accounts
  for each row
  execute function private.seal_subscription_account();

drop policy if exists subscription_accounts_own on public.subscription_accounts;
create policy subscription_accounts_own
  on public.subscription_accounts
  for all
  to authenticated
  using (auth_user_id = auth.uid())
  with check (auth_user_id = auth.uid());

drop policy if exists subscriptions_own on public.subscriptions;
create policy subscriptions_own
  on public.subscriptions
  for select
  to authenticated
  using (
    account_id in (
      select id::text
      from public.subscription_accounts
      where auth_user_id = auth.uid()
    )
  );

drop policy if exists subscriptions_own_insert on public.subscriptions;
create policy subscriptions_own_insert
  on public.subscriptions
  for insert
  to authenticated
  with check (
    account_id in (
      select id::text
      from public.subscription_accounts
      where auth_user_id = auth.uid()
    )
  );

drop policy if exists subscriptions_own_update on public.subscriptions;
create policy subscriptions_own_update
  on public.subscriptions
  for update
  to authenticated
  using (
    account_id in (
      select id::text
      from public.subscription_accounts
      where auth_user_id = auth.uid()
    )
  )
  with check (
    account_id in (
      select id::text
      from public.subscription_accounts
      where auth_user_id = auth.uid()
    )
  );

drop policy if exists employees_own on public.employees;
create policy employees_own
  on public.employees
  for select
  to authenticated
  using (
    subscription_account_id in (
      select id
      from public.subscription_accounts
      where auth_user_id = auth.uid()
    )
  );

drop policy if exists employees_own_insert on public.employees;
create policy employees_own_insert
  on public.employees
  for insert
  to authenticated
  with check (
    subscription_account_id in (
      select id
      from public.subscription_accounts
      where auth_user_id = auth.uid()
    )
  );

drop policy if exists employees_own_update on public.employees;
create policy employees_own_update
  on public.employees
  for update
  to authenticated
  using (
    subscription_account_id in (
      select id
      from public.subscription_accounts
      where auth_user_id = auth.uid()
    )
  )
  with check (
    subscription_account_id in (
      select id
      from public.subscription_accounts
      where auth_user_id = auth.uid()
    )
  );

drop policy if exists employees_self_select on public.employees;
create policy employees_self_select
  on public.employees
  for select
  to authenticated
  using (auth_user_id = auth.uid());

-- Resolves a floor login NIK to the Auth email without exposing the employees table to anon.
create or replace function public.employee_login_by_nik(p_nik text)
returns table (
  id uuid,
  email text,
  name text,
  role text,
  employee_number text
)
language plpgsql
security definer
set search_path = public, pg_catalog
as $$
begin
  if p_nik is null or char_length(btrim(p_nik)) = 0 then
    return;
  end if;

  return query
  select
    e.id,
    e.email,
    e.name,
    e.role,
    e.employee_number
  from public.employees e
  where lower(btrim(e.employee_number)) = lower(btrim(p_nik))
  order by e.created_at desc
  limit 2;
end;
$$;

revoke all on function public.employee_login_by_nik(text) from public;
grant execute on function public.employee_login_by_nik(text) to anon, authenticated;

comment on function public.employee_login_by_nik(text) is
  'Looks up at most two employee rows for a NIK so the floor app can sign in with email/password.';

-- Links the signed-in Auth user to the employee row after password setup or first login.
create or replace function public.claim_employee_auth(p_employee_id uuid)
returns void
language plpgsql
security definer
set search_path = public, pg_catalog
as $$
declare
  caller uuid := auth.uid();
  caller_email text := lower(coalesce(auth.jwt() ->> 'email', ''));
begin
  if caller is null then
    raise exception 'not_signed_in';
  end if;

  update public.employees
  set auth_user_id = caller
  where id = p_employee_id
    and lower(email) = caller_email
    and (auth_user_id is null or auth_user_id = caller);

  if not found then
    raise exception 'employee_claim_failed';
  end if;
end;
$$;

revoke all on function public.claim_employee_auth(uuid) from public;
grant execute on function public.claim_employee_auth(uuid) to authenticated;

comment on function public.claim_employee_auth(uuid) is
  'Binds auth.uid() to an employee row when the Auth email matches.';

-- Materials and supplies stock.
-- stock_units and factor_units use scale 1000000000: 1 displayed unit is 1000000000.
-- The Flutter app uses the publishable anon key, same as the floor tables.

create table if not exists public.units_of_measure (
  id text primary key,
  code text not null,
  name_id text not null,
  name_en text not null,
  dimension text not null,
  factor_units bigint not null,
  system_defined boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint units_of_measure_id_not_blank check (char_length(btrim(id)) > 0),
  constraint units_of_measure_code_not_blank check (
    char_length(btrim(code)) > 0 and char_length(code) <= 32
  ),
  constraint units_of_measure_name_id_length check (
    char_length(btrim(name_id)) > 0 and char_length(name_id) <= 80
  ),
  constraint units_of_measure_name_en_length check (
    char_length(btrim(name_en)) > 0 and char_length(name_en) <= 80
  ),
  constraint units_of_measure_dimension_check check (
    dimension in ('count', 'mass', 'volume', 'length', 'area')
  ),
  constraint units_of_measure_factor_positive check (factor_units > 0)
);

create table if not exists public.inventory_items (
  id uuid primary key default gen_random_uuid(),
  code text not null,
  name text not null,
  kind text not null,
  category text not null default 'material',
  sector text not null default 'general',
  base_uom_id text not null references public.units_of_measure (id) on update cascade,
  description text not null default '',
  active boolean not null default true,
  stock_units bigint not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint inventory_items_code_check check (code ~ '^[A-Za-z0-9][A-Za-z0-9-]{1,31}$'),
  constraint inventory_items_name_length check (
    char_length(btrim(name)) > 0 and char_length(name) <= 80
  ),
  constraint inventory_items_kind_check check (
    kind in ('finished', 'semiFinished', 'raw', 'packaging')
  ),
  constraint inventory_items_category_check check (
    category in ('material', 'supplies')
  ),
  constraint inventory_items_sector_check check (
    sector in (
      'food',
      'beverage',
      'automotive',
      'textile',
      'garment',
      'furniture',
      'electronics',
      'general',
      'footwear'
    )
  ),
  constraint inventory_items_description_length check (char_length(description) <= 200),
  constraint inventory_items_stock_nonnegative check (stock_units >= 0)
);

create unique index if not exists units_of_measure_code_upper_idx
  on public.units_of_measure (upper(btrim(code)));

create index if not exists units_of_measure_updated_at_idx
  on public.units_of_measure (updated_at, id);

create unique index if not exists inventory_items_code_upper_idx
  on public.inventory_items (upper(btrim(code)));

create index if not exists inventory_items_updated_at_idx
  on public.inventory_items (updated_at, id);

create index if not exists inventory_items_category_idx
  on public.inventory_items (category);

create index if not exists inventory_items_base_uom_idx
  on public.inventory_items (base_uom_id);

comment on table public.units_of_measure is
  'Stock units. Standard rows are seeded and cannot be edited. factor_units is scaled by 1000000000.';
comment on table public.inventory_items is
  'Materials and supplies on hand. stock_units is the quantity in base_uom_id, scaled by 1000000000.';
comment on column public.inventory_items.category is
  'material is Bahan. supplies is Barang perlengkapan.';
comment on column public.inventory_items.sector is
  'Company production field stored on the item so its code prefix stays stable.';

create or replace function public.units_of_measure_guard()
returns trigger
language plpgsql
set search_path = public, pg_catalog
as $$
begin
  if old.system_defined then
    raise exception 'unit_system';
  end if;
  if tg_op = 'DELETE' then
    return old;
  end if;
  return new;
end;
$$;

drop trigger if exists units_of_measure_guard on public.units_of_measure;
create trigger units_of_measure_guard
  before update or delete on public.units_of_measure
  for each row
  execute function public.units_of_measure_guard();

revoke all on function public.units_of_measure_guard() from public, anon, authenticated;

-- Seed global standard units only before tenant RLS hardening changes the
-- primary key to (subscription_account_id, id). Hardened tenants push their own
-- copies after login.
do $$
begin
  if exists (
    select 1
    from pg_constraint c
    join pg_class t on t.oid = c.conrelid
    join pg_namespace n on n.oid = t.relnamespace
    where n.nspname = 'public'
      and t.relname = 'units_of_measure'
      and c.contype = 'p'
      and pg_get_constraintdef(c.oid) = 'PRIMARY KEY (id)'
  ) then
    insert into public.units_of_measure (
      id, code, name_id, name_en, dimension, factor_units, system_defined
    )
    values
      ('pcs', 'PCS', 'Pcs', 'Pieces', 'count', 1000000000, true),
      ('pair', 'PASANG', 'Pasang', 'Pair', 'count', 2000000000, true),
      ('dozen', 'LUSIN', 'Lusin', 'Dozen', 'count', 12000000000, true),
      ('mg', 'MG', 'Miligram', 'Milligram', 'mass', 1000, true),
      ('g', 'G', 'Gram', 'Gram', 'mass', 1000000, true),
      ('kg', 'KG', 'Kilogram', 'Kilogram', 'mass', 1000000000, true),
      ('t', 'TON', 'Ton', 'Tonne', 'mass', 1000000000000, true),
      ('oz', 'OZ', 'Ons', 'Ounce', 'mass', 28349523, true),
      ('lb', 'LB', 'Pon', 'Pound', 'mass', 453592370, true),
      ('ml', 'ML', 'Mililiter', 'Milliliter', 'volume', 1000000, true),
      ('cl', 'CL', 'Sentiliter', 'Centiliter', 'volume', 10000000, true),
      ('l', 'L', 'Liter', 'Liter', 'volume', 1000000000, true),
      ('m3', 'M3', 'Meter kubik', 'Cubic meter', 'volume', 1000000000000, true),
      ('floz', 'FL OZ', 'Ons cair (US)', 'Fluid ounce (US)', 'volume', 29573530, true),
      ('gal', 'GAL', 'Galon (US)', 'Gallon (US)', 'volume', 3785411784, true),
      ('mm', 'MM', 'Milimeter', 'Millimeter', 'length', 1000000, true),
      ('cm', 'CM', 'Sentimeter', 'Centimeter', 'length', 10000000, true),
      ('m', 'M', 'Meter', 'Meter', 'length', 1000000000, true),
      ('km', 'KM', 'Kilometer', 'Kilometer', 'length', 1000000000000, true),
      ('in', 'IN', 'Inci', 'Inch', 'length', 25400000, true),
      ('ft', 'FT', 'Kaki', 'Foot', 'length', 304800000, true),
      ('yd', 'YD', 'Yard', 'Yard', 'length', 914400000, true),
      ('cm2', 'CM2', 'Sentimeter persegi', 'Square centimeter', 'area', 100000, true),
      ('m2', 'M2', 'Meter persegi', 'Square meter', 'area', 1000000000, true),
      ('ft2', 'FT2', 'Kaki persegi', 'Square foot', 'area', 92903040, true)
    on conflict (id) do nothing;
  end if;
end;
$$;

grant select, insert, update, delete on table public.units_of_measure to anon, authenticated;
grant select, insert, update, delete on table public.inventory_items to anon, authenticated;

alter table public.units_of_measure enable row level security;
alter table public.inventory_items enable row level security;

drop policy if exists units_of_measure_select_floor on public.units_of_measure;
create policy units_of_measure_select_floor
  on public.units_of_measure
  for select
  to anon, authenticated
  using (true);

drop policy if exists units_of_measure_insert_floor on public.units_of_measure;
create policy units_of_measure_insert_floor
  on public.units_of_measure
  for insert
  to anon, authenticated
  with check (true);

drop policy if exists units_of_measure_update_floor on public.units_of_measure;
create policy units_of_measure_update_floor
  on public.units_of_measure
  for update
  to anon, authenticated
  using (true)
  with check (true);

drop policy if exists units_of_measure_delete_floor on public.units_of_measure;
create policy units_of_measure_delete_floor
  on public.units_of_measure
  for delete
  to anon, authenticated
  using (true);

drop policy if exists inventory_items_select_floor on public.inventory_items;
create policy inventory_items_select_floor
  on public.inventory_items
  for select
  to anon, authenticated
  using (true);

drop policy if exists inventory_items_insert_floor on public.inventory_items;
create policy inventory_items_insert_floor
  on public.inventory_items
  for insert
  to anon, authenticated
  with check (true);

drop policy if exists inventory_items_update_floor on public.inventory_items;
create policy inventory_items_update_floor
  on public.inventory_items
  for update
  to anon, authenticated
  using (true)
  with check (true);

drop policy if exists inventory_items_delete_floor on public.inventory_items;
create policy inventory_items_delete_floor
  on public.inventory_items
  for delete
  to anon, authenticated
  using (true);

-- Bill of materials recipes. Lines stay embedded as jsonb so one row matches
-- the Hive document the floor app already edits as a whole.
create table if not exists public.bills_of_materials (
  id uuid primary key,
  code text not null,
  parent_item_id uuid not null references public.inventory_items (id) on update cascade,
  parent_catalog_id text not null default '',
  version text not null,
  base_quantity_units bigint not null,
  base_uom_id text not null references public.units_of_measure (id) on update cascade,
  order_quantity_units bigint,
  order_uom_id text references public.units_of_measure (id) on update cascade,
  status text not null default 'draft',
  notes text not null default '',
  lines jsonb not null default '[]'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint bills_of_materials_code_check check (
    char_length(btrim(code)) > 0 and char_length(code) <= 48
  ),
  constraint bills_of_materials_version_check check (
    char_length(btrim(version)) > 0 and char_length(version) <= 32
  ),
  constraint bills_of_materials_base_quantity_positive check (base_quantity_units > 0),
  constraint bills_of_materials_order_quantity_check check (
    order_quantity_units is null or order_quantity_units > 0
  ),
  constraint bills_of_materials_status_check check (
    status in ('draft', 'active', 'deprecated')
  ),
  constraint bills_of_materials_notes_length check (char_length(notes) <= 500),
  constraint bills_of_materials_lines_is_array check (jsonb_typeof(lines) = 'array')
);

create unique index if not exists bills_of_materials_code_upper_idx
  on public.bills_of_materials (upper(btrim(code)));

create index if not exists bills_of_materials_updated_at_idx
  on public.bills_of_materials (updated_at, id);

create index if not exists bills_of_materials_parent_item_idx
  on public.bills_of_materials (parent_item_id);

create index if not exists bills_of_materials_status_idx
  on public.bills_of_materials (status);

comment on table public.bills_of_materials is
  'Product formulas. lines is a jsonb array of component rows matching the Hive BOM document.';
comment on column public.bills_of_materials.lines is
  'Array of {id, item_id, quantity_units, uom_id, level, scrap_units, phase, position}.';
comment on column public.bills_of_materials.parent_catalog_id is
  'Optional catalog product id this recipe finishes. Empty when the parent is inventory-only.';

grant select, insert, update, delete on table public.bills_of_materials to anon, authenticated;

alter table public.bills_of_materials enable row level security;

drop policy if exists bills_of_materials_select_floor on public.bills_of_materials;
create policy bills_of_materials_select_floor
  on public.bills_of_materials
  for select
  to anon, authenticated
  using (true);

drop policy if exists bills_of_materials_insert_floor on public.bills_of_materials;
create policy bills_of_materials_insert_floor
  on public.bills_of_materials
  for insert
  to anon, authenticated
  with check (true);

drop policy if exists bills_of_materials_update_floor on public.bills_of_materials;
create policy bills_of_materials_update_floor
  on public.bills_of_materials
  for update
  to anon, authenticated
  using (true)
  with check (true);

drop policy if exists bills_of_materials_delete_floor on public.bills_of_materials;
create policy bills_of_materials_delete_floor
  on public.bills_of_materials
  for delete
  to anon, authenticated
  using (true);

alter table public.bills_of_materials set (
  fillfactor = 90,
  autovacuum_vacuum_scale_factor = 0.05,
  autovacuum_vacuum_threshold = 50,
  autovacuum_analyze_scale_factor = 0.02,
  autovacuum_analyze_threshold = 50
);

-- Tenant RLS hardening for Manufex floor tables.
-- Idempotent: safe to re-run after schema.sql baseline.

-- Resolve the caller's company from the linked employee row.
create or replace function public.current_subscription_account_id()
returns uuid
language sql
stable
security definer
set search_path = public, pg_catalog
as $$
  select subscription_account_id
  from public.employees
  where auth_user_id = auth.uid()
  limit 1;
$$;

revoke all on function public.current_subscription_account_id() from public, anon;
grant execute on function public.current_subscription_account_id() to authenticated;

comment on function public.current_subscription_account_id() is
  'Subscription account for the signed-in floor employee. Used by tenant RLS policies.';

-- Phase A/B read-only entitlement. Hardened forms also live in
-- supabase/migrations/20251201000006_subscription_entitlement.sql and
-- supabase/migrations/20251201000005_subscription_lifecycle.sql.
drop policy if exists subscriptions_employee_read on public.subscriptions;
create policy subscriptions_employee_read
  on public.subscriptions
  for select
  to authenticated
  using (
    account_id in (
      select subscription_account_id::text
      from public.employees
      where auth_user_id = auth.uid()
        and subscription_account_id is not null
    )
  );

drop function if exists public.current_subscription_entitlement();
create function public.current_subscription_entitlement()
returns table (
  account_id text,
  plan_id varchar,
  status text,
  billing_cycle text,
  period_start timestamptz,
  period_end timestamptz,
  daily_quota_remaining integer,
  grace_until timestamptz,
  cancel_at_period_end boolean,
  pending_plan_id varchar,
  pending_billing_cycle text,
  is_active boolean,
  has_access boolean
)
language sql
stable
security definer
set search_path = public, pg_catalog
as $$
  select
    s.account_id,
    s.plan_id,
    s.status,
    s.billing_cycle,
    s.period_start,
    s.period_end,
    s.daily_quota_remaining,
    s.grace_until,
    s.cancel_at_period_end,
    s.pending_plan_id,
    s.pending_billing_cycle,
    (s.status = 'active' and s.period_end > now()) as is_active,
    (
      (s.status = 'active' and s.period_end > now())
      or (
        s.status = 'past_due'
        and s.grace_until is not null
        and s.grace_until >= now()
      )
    ) as has_access
  from public.subscriptions s
  where s.account_id = public.current_subscription_account_id()::text
  limit 1;
$$;

revoke all on function public.current_subscription_entitlement() from public, anon;
grant execute on function public.current_subscription_entitlement() to authenticated;

create or replace function public.has_active_subscription(p_plan_id text default null)
returns boolean
language sql
stable
security definer
set search_path = public, pg_catalog
as $$
  select exists (
    select 1
    from public.subscriptions s
    where s.account_id = public.current_subscription_account_id()::text
      and s.status = 'active'
      and s.period_end > now()
      and (p_plan_id is null or btrim(p_plan_id) = '' or s.plan_id = p_plan_id)
  );
$$;

revoke all on function public.has_active_subscription(text) from public, anon;
grant execute on function public.has_active_subscription(text) to authenticated;

create or replace function public.has_subscription_access(p_plan_id text default null)
returns boolean
language sql
stable
security definer
set search_path = public, pg_catalog
as $$
  select exists (
    select 1
    from public.subscriptions s
    where s.account_id = public.current_subscription_account_id()::text
      and (
        (s.status = 'active' and s.period_end > now())
        or (
          s.status = 'past_due'
          and s.grace_until is not null
          and s.grace_until >= now()
        )
      )
      and (p_plan_id is null or btrim(p_plan_id) = '' or s.plan_id = p_plan_id)
  );
$$;

revoke all on function public.has_subscription_access(text) from public, anon;
grant execute on function public.has_subscription_access(text) to authenticated;

-- Drop unit FKs before changing the units primary key to a tenant composite.
alter table public.inventory_items
  drop constraint if exists inventory_items_base_uom_id_fkey;
alter table public.bills_of_materials
  drop constraint if exists bills_of_materials_base_uom_id_fkey;
alter table public.bills_of_materials
  drop constraint if exists bills_of_materials_order_uom_id_fkey;
alter table public.inventory_items
  drop constraint if exists inventory_items_base_uom_tenant_fkey;
alter table public.bills_of_materials
  drop constraint if exists bills_of_materials_base_uom_tenant_fkey;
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
alter table public.units_of_measure
  alter column subscription_account_id set not null;
do $$
begin
  if not exists (
    select 1
    from pg_constraint c
    join pg_class t on t.oid = c.conrelid
    join pg_namespace n on n.oid = t.relnamespace
    where n.nspname = 'public'
      and t.relname = 'units_of_measure'
      and c.contype = 'p'
      and pg_get_constraintdef(c.oid) =
        'PRIMARY KEY (subscription_account_id, id)'
  ) then
    alter table public.units_of_measure
      drop constraint if exists units_of_measure_pkey;
    alter table public.units_of_measure
      add primary key (subscription_account_id, id);
  end if;
end;
$$;

drop index if exists units_of_measure_code_upper_idx;
create unique index if not exists units_of_measure_account_code_upper_idx
  on public.units_of_measure (subscription_account_id, upper(btrim(code)));

drop trigger if exists units_of_measure_guard on public.units_of_measure;
create trigger units_of_measure_guard
  before update or delete on public.units_of_measure
  for each row
  execute function public.units_of_measure_guard();

-- Label templates: one "default" layout per tenant.
do $$
begin
  if not exists (
    select 1
    from pg_constraint c
    join pg_class t on t.oid = c.conrelid
    join pg_namespace n on n.oid = t.relnamespace
    where n.nspname = 'public'
      and t.relname = 'label_templates'
      and c.contype = 'p'
      and pg_get_constraintdef(c.oid) =
        'PRIMARY KEY (subscription_account_id, id)'
  ) then
    alter table public.label_templates
      drop constraint if exists label_templates_pkey;
    update public.label_templates
    set subscription_account_id = null
    where subscription_account_id is null;
    -- Orphan templates without a tenant cannot participate in the composite key.
    delete from public.label_templates where subscription_account_id is null;
    alter table public.label_templates
      alter column subscription_account_id set not null;
    alter table public.label_templates
      add primary key (subscription_account_id, id);
  end if;
end;
$$;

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
drop view if exists public.mix_boxes;
create view public.mix_boxes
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
