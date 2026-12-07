-- Phase B: subscription lifecycle fields + read-only access evaluation.
-- Idempotent. Safe to re-run.
--
-- Rules (MVP defaults, confirm with business/finance):
-- - active: now() < period_end
-- - past_due: payment failed/overdue; access allowed only until grace_until
-- - expired/suspended/canceled: no commercial entitlement
-- - pending_payment: quote/invoice issued, not active yet
-- - cancel_at_period_end: keep active until period_end, then transition server-side
-- Floor production must not be hard-blocked by unknown checks (fail-open in app).

alter table public.subscriptions
  add column if not exists grace_until timestamptz,
  add column if not exists cancel_at_period_end boolean not null default false,
  add column if not exists canceled_at timestamptz,
  add column if not exists pending_plan_id varchar references public.pricing_plans (id),
  add column if not exists pending_billing_cycle text,
  add column if not exists change_effective_at timestamptz,
  add column if not exists auto_renew boolean not null default false,
  add column if not exists provider text,
  add column if not exists provider_customer_id text,
  add column if not exists provider_subscription_id text,
  add column if not exists last_payment_status text,
  add column if not exists last_payment_at timestamptz;

alter table public.subscriptions
  drop constraint if exists subscriptions_status_check;
alter table public.subscriptions
  add constraint subscriptions_status_check check (
    status in (
      'active',
      'past_due',
      'canceled',
      'expired',
      'pending_payment',
      'suspended'
    )
  );

alter table public.subscriptions
  drop constraint if exists subscriptions_pending_billing_cycle_check;
alter table public.subscriptions
  add constraint subscriptions_pending_billing_cycle_check check (
    pending_billing_cycle is null
    or pending_billing_cycle in ('monthly', 'yearly')
  );

comment on column public.subscriptions.grace_until is
  'End of grace window for past_due accounts. Access may be allowed with warning until this time.';
comment on column public.subscriptions.cancel_at_period_end is
  'If true, subscription remains active until period_end then should transition to canceled/expired server-side.';
comment on column public.subscriptions.pending_plan_id is
  'Scheduled downgrade/plan change, typically effective at period_end.';

-- Return type changed from Phase A; drop before recreate.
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

comment on function public.current_subscription_entitlement() is
  'Read-only lifecycle entitlement for current account. has_access includes active or past_due within grace; app must still fail-open on unavailable checks.';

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

comment on function public.has_active_subscription(text) is
  'Read-only check: active, non-expired subscription for current account; optional plan filter.';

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

comment on function public.has_subscription_access(text) is
  'Read-only grace-aware access check. Active, or past_due within grace. Optional plan filter.';