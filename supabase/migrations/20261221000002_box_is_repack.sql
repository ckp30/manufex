-- Mark repack/re-observation-derived boxes so production counts are not double-counted.

alter table public.production_boxes
  add column if not exists is_repack boolean not null default false;

comment on column public.production_boxes.is_repack is
  'True when box was created by QC/observation repack flow, not by production scan.';
