-- Add QC observation/disposition statuses for production_boxes.
-- Observation = QC hold for investigation; Dispositioned = original box closed after partial disposition.

alter table public.production_boxes
  drop constraint if exists production_boxes_status_check;

alter table public.production_boxes
  add constraint production_boxes_status_check check (
    status in (
      'In-Production',
      'In-Transit',
      'Completed',
      'Locked',
      'QC-Passed',
      'Observation',
      'Dispositioned'
    )
  );

