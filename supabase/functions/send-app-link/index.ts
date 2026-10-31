import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'
import { employeeAccessEmail } from './email.ts'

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
  const appUrl =
    Deno.env.get('MANUFEX_APP_URL') ??
    'https://download.manufex.app/Manufex_v1.0.0(1).apk'
  const portalFallback =
    Deno.env.get('MANUFEX_PORTAL_URL') ?? 'https://manufex.app'
  const resendKey = Deno.env.get('RESEND_API_KEY') ?? ''
  const from =
    Deno.env.get('RESEND_FROM') ?? 'Manufex <noreply@manufex.app>'
  const authHeader = req.headers.get('Authorization') ?? ''
  const jwt = authHeader.replace(/^Bearer\s+/i, '')
  if (!jwt) return json({ error: 'unauthorized' }, 401)
  if (!resendKey) return json({ error: 'mailer_not_configured' }, 500)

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
  // Always land password setup on the Cloudflare portal — never localhost.
  const requested = httpUrl(body.redirect_to)
  const passwordSetupUrl =
    requested && !isLocalhost(requested) ? requested : portalFallback

  const admin = createClient(supabaseUrl, serviceKey, { auth })
  const { data: employee, error: readError } = await admin
    .from('employees')
    .select(
      'id, email, name, employee_number, subscription_accounts!inner(auth_user_id)',
    )
    .eq('id', employeeId)
    .maybeSingle()

  if (readError || !employee) {
    return json({ error: readError?.message ?? 'employee_not_found' }, 404)
  }

  const ownerId = accountOwnerId(employee.subscription_accounts)
  if (ownerId !== userData.user.id) return json({ error: 'forbidden' }, 403)

  const email = employee.email as string
  const name = (employee.name as string | null) ?? email
  const employeeNumber = employee.employee_number as string
  const passwordLink = await passwordSetupLink(
    admin,
    email,
    employeeId,
    employeeNumber,
    passwordSetupUrl,
  )
  if ('error' in passwordLink) {
    return json({ error: passwordLink.error }, 502)
  }

  const mailError = await sendEmployeeEmail({
    apiKey: resendKey,
    from,
    to: email,
    name,
    nik: employeeNumber,
    passwordUrl: passwordLink.url,
    appUrl,
  })
  if (mailError) return json({ error: mailError }, 502)

  const { error: stampError } = await admin
    .from('employees')
    .update({ app_link_sent_at: new Date().toISOString() })
    .eq('id', employeeId)
  if (stampError) return json({ error: stampError.message }, 500)

  return json(
    {
      sent: true,
      password_url: passwordLink.url,
      app_url: appUrl,
    },
    200,
  )
}

async function passwordSetupLink(
  admin: ReturnType<typeof createClient>,
  email: string,
  employeeId: string,
  employeeNumber: string,
  redirectTo: string,
): Promise<{ url: string } | { error: string }> {
  const meta = {
    manufex_employee: true,
    employee_id: employeeId,
    employee_number: employeeNumber,
  }
  const invite = await admin.auth.admin.generateLink({
    type: 'invite',
    email,
    options: { redirectTo, data: meta },
  })
  if (!invite.error) {
    const url = actionLink(invite.data)
    return url ? { url } : { error: 'invite_link_missing' }
  }

  const recovery = await admin.auth.admin.generateLink({
    type: 'recovery',
    email,
    options: { redirectTo },
  })
  if (recovery.error) {
    return { error: recovery.error.message || invite.error.message }
  }

  const { error: metaError } = await admin.auth.admin.updateUserById(
    recovery.data.user.id,
    { user_metadata: meta },
  )
  if (metaError) {
    // Link still works; portal can fall back on recovery type.
    console.error('employee metadata update failed', metaError.message)
  }

  const url = actionLink(recovery.data)
  return url ? { url } : { error: 'recovery_link_missing' }
}

function actionLink(data: unknown): string | undefined {
  if (!data || typeof data !== 'object') return undefined
  const row = data as {
    properties?: { action_link?: unknown }
    action_link?: unknown
  }
  const link = row.properties?.action_link ?? row.action_link
  return typeof link === 'string' && link.length > 0 ? link : undefined
}

async function sendEmployeeEmail(input: {
  apiKey: string
  from: string
  to: string
  name: string
  nik: string
  passwordUrl: string
  appUrl: string
}): Promise<string | null> {
  const html = employeeAccessEmail({
    name: input.name,
    nik: input.nik,
    passwordUrl: input.passwordUrl,
    appUrl: input.appUrl,
  })
  const response = await fetch('https://api.resend.com/emails', {
    method: 'POST',
    headers: {
      Authorization: `Bearer ${input.apiKey}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({
      from: input.from,
      to: [input.to],
      subject: 'Akses Manufex: buat kata sandi dan unduh aplikasi',
      html,
    }),
  })
  if (response.ok) return null
  const body = await response.text()
  try {
    const parsed = JSON.parse(body) as { message?: string; name?: string }
    return parsed.message ?? parsed.name ?? `resend_${response.status}`
  } catch {
    return body || `resend_${response.status}`
  }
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

function isLocalhost(url: string): boolean {
  try {
    const host = new URL(url).hostname.toLowerCase()
    return (
      host === 'localhost' ||
      host === '127.0.0.1' ||
      host === '0.0.0.0' ||
      host.endsWith('.local')
    )
  } catch {
    return true
  }
}

function json(body: Record<string, unknown>, status: number) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...cors, 'Content-Type': 'application/json' },
  })
}
