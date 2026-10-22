import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'

const cors = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers':
    'authorization, x-client-info, apikey, content-type',
}

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: cors })
  }

  try {
    return await send(req)
  } catch (error) {
    const message = error instanceof Error ? error.message : 'send_failed'
    return json({ error: message }, 500)
  }
})

async function send(req: Request): Promise<Response> {
  const supabaseUrl = Deno.env.get('SUPABASE_URL') ?? ''
  const anonKey =
    Deno.env.get('SUPABASE_ANON_KEY') ??
    Deno.env.get('SUPABASE_PUBLISHABLE_KEY') ??
    ''
  const serviceKey =
    Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ??
    Deno.env.get('SUPABASE_SECRET_KEY') ??
    ''
  const appUrl = Deno.env.get('MANUFEX_APP_URL') ?? 'https://manufex.app/download'
  const authHeader = req.headers.get('Authorization') ?? ''
  const jwt = authHeader.replace(/^Bearer\s+/i, '')
  if (!jwt) return json({ error: 'unauthorized' }, 401)

  const auth = { persistSession: false, autoRefreshToken: false }
  const caller = createClient(supabaseUrl, anonKey, { auth })
  // A new server client has no session. The user JWT has to be passed in.
  const { data: userData, error: userError } = await caller.auth.getUser(jwt)
  if (userError || !userData.user) {
    return json({ error: 'unauthorized' }, 401)
  }

  const body = await req.json()
  const employeeId = body.employee_id as string | undefined
  if (!employeeId) return json({ error: 'employee_required' }, 400)
  const redirectTo = httpUrl(body.redirect_to) ?? appUrl

  const admin = createClient(supabaseUrl, serviceKey, { auth })
  const { data: employee, error: readError } = await admin
    .from('employees')
    .select('id, email, subscription_accounts!inner(auth_user_id)')
    .eq('id', employeeId)
    .maybeSingle()

  if (readError || !employee) {
    return json({ error: readError?.message ?? 'employee_not_found' }, 404)
  }

  const ownerId = accountOwnerId(employee.subscription_accounts)
  if (ownerId !== userData.user.id) return json({ error: 'forbidden' }, 403)

  const mailError = await sendMagicLink(
    supabaseUrl,
    anonKey,
    employee.email as string,
    redirectTo,
  )
  if (mailError) return json({ error: mailError }, 502)

  const { error: stampError } = await admin
    .from('employees')
    .update({ app_link_sent_at: new Date().toISOString() })
    .eq('id', employeeId)
  if (stampError) return json({ error: stampError.message }, 500)

  return json({ sent: true, app_url: redirectTo }, 200)
}

async function sendMagicLink(
  supabaseUrl: string,
  anonKey: string,
  email: string,
  redirectTo: string,
): Promise<string | null> {
  const mailer = createClient(supabaseUrl, anonKey, {
    auth: { persistSession: false, autoRefreshToken: false },
  })
  const first = await mailer.auth.signInWithOtp({
    email,
    options: { emailRedirectTo: redirectTo, shouldCreateUser: true },
  })
  if (!first.error) return null
  if (!/redirect/i.test(first.error.message)) return first.error.message
  const second = await mailer.auth.signInWithOtp({
    email,
    options: { shouldCreateUser: true },
  })
  return second.error?.message ?? null
}

function accountOwnerId(account: unknown): string | undefined {
  const row = Array.isArray(account) ? account[0] : account
  if (!row || typeof row !== 'object') return undefined
  const id = (row as { auth_user_id?: unknown }).auth_user_id
  return typeof id === 'string' ? id : undefined
}

function httpUrl(value: unknown): string | undefined {
  if (typeof value !== 'string' || !/^https?:\/\//.test(value)) return undefined
  return value
}

function json(body: Record<string, unknown>, status: number) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...cors, 'Content-Type': 'application/json' },
  })
}
