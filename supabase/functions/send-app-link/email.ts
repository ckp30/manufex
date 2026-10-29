/** One employee-access email: password setup first, then the app download. */
export function employeeAccessEmail(input: {
  name: string
  nik: string
  passwordUrl: string
  appUrl: string
}): string {
  const name = escapeHtml(input.name)
  const nik = escapeHtml(input.nik)
  const passwordUrl = escapeAttr(input.passwordUrl)
  const appUrl = escapeAttr(input.appUrl)
  const appLabel = escapeHtml(input.appUrl)
  return `<!DOCTYPE html>
<html lang="id" dir="ltr">
  <head>
    <meta charset="utf-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1" />
    <title>Akses Manufex</title>
  </head>
  <body style="margin:0;padding:0;background:#f4f6f8;">
    <div lang="id" dir="ltr" style="display:none;max-height:0;overflow:hidden;mso-hide:all;">
      Buat kata sandi Manufex, lalu unduh aplikasi. Satu email, dua langkah.
    </div>
    <table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0" style="background:#f4f6f8;">
      <tr>
        <td align="center" style="padding:32px 16px;">
          <table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0" style="max-width:560px;">
            <tr>
              <td lang="id" dir="ltr" style="background:#071018;padding:22px 28px;border-radius:16px 16px 0 0;">
                <p style="margin:0;font-family:Georgia, 'Times New Roman', serif;font-size:22px;line-height:1.2;font-weight:700;letter-spacing:-0.3px;color:#f5f7ff;">
                  Manufex
                </p>
                <p style="margin:6px 0 0;font-family:Arial, Helvetica, sans-serif;font-size:12px;line-height:1.4;font-weight:700;letter-spacing:1.2px;text-transform:uppercase;color:#6ef3c5;">
                  Akses karyawan
                </p>
              </td>
            </tr>
            <tr>
              <td lang="id" dir="ltr" style="background:#ffffff;padding:32px 28px 28px;border:1px solid #e4e8ef;border-top:0;border-radius:0 0 16px 16px;">
                <h1 style="margin:0;font-family:Arial, Helvetica, sans-serif;font-size:24px;line-height:1.3;font-weight:700;color:#12151c;">
                  Halo ${name}
                </h1>
                <p style="margin:16px 0 0;font-family:Arial, Helvetica, sans-serif;font-size:16px;line-height:1.55;color:#3d4556;">
                  Akun Manufex Anda sudah disiapkan. Username aplikasi adalah NIK / nomor induk
                  <strong style="color:#12151c;">${nik}</strong>.
                  Selesaikan kedua langkah di bawah dalam urutan ini.
                </p>

                <table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0" style="margin:28px 0 0;">
                  <tr>
                    <td style="background:#f3fbf7;border:1px solid #c9efe2;border-radius:12px;padding:20px 18px;">
                      <p style="margin:0;font-family:Arial, Helvetica, sans-serif;font-size:12px;line-height:1.4;font-weight:700;letter-spacing:1.1px;text-transform:uppercase;color:#1a3d36;">
                        Langkah 1 · Buat kata sandi
                      </p>
                      <p style="margin:10px 0 0;font-family:Arial, Helvetica, sans-serif;font-size:15px;line-height:1.55;color:#3d4556;">
                        Buka tautan ini untuk membuat kata sandi baru. Tautan hanya untuk Anda dan berlaku terbatas.
                      </p>
                      <table role="presentation" cellpadding="0" cellspacing="0" border="0" style="margin:18px 0 0;">
                        <tr>
                          <td style="border-radius:10px;background:#0e3b2e;">
                            <a href="${passwordUrl}" style="display:inline-block;padding:12px 18px;font-family:Arial, Helvetica, sans-serif;font-size:15px;font-weight:700;color:#ffffff;text-decoration:none;">
                              Buat kata sandi
                            </a>
                          </td>
                        </tr>
                      </table>
                    </td>
                  </tr>
                </table>

                <table role="presentation" width="100%" cellpadding="0" cellspacing="0" border="0" style="margin:16px 0 0;">
                  <tr>
                    <td style="background:#f7f8fb;border:1px solid #e4e8ef;border-radius:12px;padding:20px 18px;">
                      <p style="margin:0;font-family:Arial, Helvetica, sans-serif;font-size:12px;line-height:1.4;font-weight:700;letter-spacing:1.1px;text-transform:uppercase;color:#5c6578;">
                        Langkah 2 · Unduh aplikasi
                      </p>
                      <p style="margin:10px 0 0;font-family:Arial, Helvetica, sans-serif;font-size:15px;line-height:1.55;color:#3d4556;">
                        Setelah kata sandi dibuat, unduh aplikasi Android Manufex, lalu masuk dengan NIK
                        <strong style="color:#12151c;">${nik}</strong>
                        dan kata sandi Anda.
                      </p>
                      <table role="presentation" cellpadding="0" cellspacing="0" border="0" style="margin:18px 0 0;">
                        <tr>
                          <td style="border-radius:10px;background:#12151c;">
                            <a href="${appUrl}" style="display:inline-block;padding:12px 18px;font-family:Arial, Helvetica, sans-serif;font-size:15px;font-weight:700;color:#ffffff;text-decoration:none;">
                              Unduh aplikasi
                            </a>
                          </td>
                        </tr>
                      </table>
                      <p style="margin:14px 0 0;font-family:Arial, Helvetica, sans-serif;font-size:13px;line-height:1.5;color:#5c6578;word-break:break-all;">
                        ${appLabel}
                      </p>
                    </td>
                  </tr>
                </table>

                <p style="margin:28px 0 0;padding-top:18px;border-top:1px solid #e4e8ef;font-family:Arial, Helvetica, sans-serif;font-size:13px;line-height:1.5;color:#5c6578;">
                  Jika Anda tidak mengharapkan email ini, abaikan saja. Pertanyaan ke
                  <a href="mailto:sales@manufex.app" style="color:#0e3b2e;text-decoration:underline;">sales@manufex.app</a>.
                </p>
              </td>
            </tr>
          </table>
        </td>
      </tr>
    </table>
  </body>
</html>`
}

function escapeHtml(value: string): string {
  return value
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;')
}

function escapeAttr(value: string): string {
  return escapeHtml(value).replaceAll("'", '&#39;')
}
