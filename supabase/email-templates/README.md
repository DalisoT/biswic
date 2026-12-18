# Supabase email templates

This directory holds the HTML templates for Supabase Auth emails
(password reset, magic link, confirm signup, etc.).

## How Supabase email templates work

Supabase doesn't read these files at runtime — they're **only stored
in the Supabase dashboard** under **Authentication → Email Templates**.

The flow:
1. You edit the HTML in your preferred editor (e.g. VS Code)
2. You open the Supabase dashboard, click the email template, paste
   the HTML, hit Save
3. Next time Supabase sends that email, it uses your version

## Pasting the reset-password template

1. Open <https://supabase.com/dashboard/project/ecazhcauszvmcttmpalu/auth/templates>
2. Find the **"Reset password"** template card
3. Click it → opens the template editor
4. **Subject line**: `Set your BISWIC password` (or keep the default)
5. **Body**: paste the entire HTML from `reset-password.html`
   (the file is already a single self-contained HTML body — no
   `<html>` or `<head>` wrappers needed, Supabase provides those)
6. Hit **Save**

> Variables Supabase supports in these templates (Go template syntax):
> - `{{ .TokenHash }}` — one-time token for this recovery request (used by the token_hash pattern)
> - `{{ .Email }}` — the recipient's email address
> - `{{ .SiteURL }}` — your configured Site URL
> - `{{ .RedirectTo }}` — where the link sends the user after reset
> - `{{ .ConfirmationURL }}` — Supabase's prebuilt link (NOT used by our template)

## Prerequisites for the reset flow to work for real members

The template alone is not enough. The reset flow uses the token_hash
pattern and depends on these settings:

1. **Site URL** — Authentication → URL Configuration:
   `Site URL` = `https://biswic.vercel.app`
2. **Redirect URLs** — same page, add
   `https://biswic.vercel.app/auth/callback` (or `https://biswic.vercel.app/**`)
3. **Vercel env** — `NEXT_PUBLIC_APP_URL = https://biswic.vercel.app`
   (redeploy after adding it)
4. **SMTP** — Authentication → SMTP Settings. The built-in sender is
   rate-limited and not meant for real members, so wire up
   Resend / SendGrid / SES before going live.
5. **Member emails** — `requestPasswordResetAction` looks up the member
   by service number and sends to the email on file. Placeholder
   addresses (`@biswic.coop`) will not deliver; members can set a real
   one at `/settings`, or the Secretary at `/members/<id>/edit`.
6. **Template** — paste the updated `reset-password.html` (uses
   `{{ .TokenHash }}` + `/auth/callback`, not `{{ .ConfirmationURL }}`).

## Optional: customize the "Confirm signup" / "Welcome" template

If you want to send a proper welcome email (not just a recovery-link
email) to new members, you'd also configure the **Confirm signup**
template. Today the BISWIC onboarding flow uses the reset-password
flow for new members (`createMemberAction` calls
`admin.auth.resetPasswordForEmail(...)`), so the
reset-password template is the only one strictly needed.

## Customizing the sender name + email

Set the **Sender name** and **Sender email** at
<https://supabase.com/dashboard/project/ecazhcauszvmcttmpalu/settings/auth>
under "SMTP Settings" once you wire up Resend / SendGrid / SES.
