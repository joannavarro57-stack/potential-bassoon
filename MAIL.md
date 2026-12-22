# Mail (alwaysbready.me/mail)
A private mailbox for every `@alwaysbready.me` address, built like Polybelle's. Resend receives and sends the mail; Supabase project `ntohdxudxfggsmhxhvho` stores it (`ab_inbox`, `ab_emails`, private bucket `ab-inbox`). Only emails in `ab_admins` can sign in.

Setup:
1. Use a Resend account of its own for alwaysbready.me. A webhook covers every domain in its account, so sharing Polybelle's would mix the two inboxes.
2. Resend → Domains: add `alwaysbready.me`, enable receiving, and add the DNS records it shows in Vercel. Delete the three Zoho MX records; Zoho then stops receiving.
3. Resend → API Keys: create a **Full access** key. Save it in Supabase → Edge Functions → Secrets as `AB_RESEND_API_KEY`.
4. Resend → Webhooks: endpoint `https://ntohdxudxfggsmhxhvho.supabase.co/functions/v1/ab-email-inbound`, event `email.received`. Save its signing secret as `AB_RESEND_WEBHOOK_SECRET`.
