-- Phase A/B: read-only subscription entitlement and access checks.
-- Idempotent. Safe to re-run.
--
-- Purpose:
-- - Give portal owners and floor employees a stable read-only way to check
--   whether the current account has an active subscription, optionally for a
--   specific plan.
-- - Phase B adds grace-aware access: past_due within grace_until has access,
--   but is not strictly active.
-- - Do not grant write access. Do not block floor production on failure;
--   callers must fail open when this check is unavailable.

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