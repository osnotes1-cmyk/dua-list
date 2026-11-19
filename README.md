# Tawaf Duas

> © 2026 Osama Syed. All rights reserved. Proprietary — see [LICENSE](LICENSE). Not open source.

Collect dua requests from family and friends before Hajj or Umrah, and let them know when you've made theirs. A replacement for the yearly Google Form.

## What it does

- **Pilgrims** sign up, create a list (Umrah, Hajj, Ramadan, travel…), and get a share link + one-tap WhatsApp share.
- **Anyone with the link** submits a dua with no account. They can stay anonymous and optionally leave an email (or WhatsApp number) to be notified.
- **Dashboard** with "To make / Made / Hidden" tabs, progress bar, undo, hide, delete, close/reopen the list, per-person limits, and a word limit.
- **Tawaf mode**: full-screen, one dua at a time, big text, "Later" / "✓ Made this dua". Works offline: taps are saved on the phone and sync automatically when signal comes back. Open it once with signal so the page is cached.
- **Co-pilgrims**: add a spouse or travel companion by email; they can read and complete duas but can't edit or delete the list.
- **Private**: only the creator and co-pilgrims can read duas. Arabic and any other language display correctly.
- **Installable** on a phone's home screen (PWA).

## Run it locally

Requires Ruby 3.3+.

```bash
bundle install
bin/rails db:setup        # creates the database and loads demo data
bin/dev                   # http://localhost:3000
```

Demo login: `demo@example.com` / `password123`

Run the tests: `bin/rails test`

In development, emails aren't sent; they're printed in the server log.

## Environment variables (production)

| Variable | Purpose |
|---|---|
| `APP_HOST` | Your domain, e.g. `yourdomain.com` (used in email links) |
| `MAIL_BCC` | Optional: an address that gets a copy of every email sent (for your records) |
| `MAIL_REPLY_TO` | Where replies to the site's emails go |
| `CONTACT_TO` | Where contact-form messages are delivered |
| `MAIL_FROM` | e.g. `Tawaf Duas <duas@yourdomain.com>` |
| `SMTP_ADDRESS`, `SMTP_PORT`, `SMTP_USERNAME`, `SMTP_PASSWORD` | Any SMTP provider (Resend, Postmark, SendGrid, Gmail) |
| `TWILIO_ACCOUNT_SID`, `TWILIO_AUTH_TOKEN`, `TWILIO_WHATSAPP_FROM` | Optional. When all three are set, the WhatsApp number field appears on the share page and submitters get a WhatsApp message when their dua is made. |
| `RAILS_MASTER_KEY` | Contents of `config/master.key` (never commit that file) |

## Deploying

The app uses SQLite with Solid Queue/Cache/Cable (Rails 8 defaults), so it needs a host with a **persistent disk**:

- **Kamal** (already configured in `config/deploy.yml`) to any VPS, e.g. a $5 Hetzner or DigitalOcean box
- **Fly.io** with a volume mounted at `/rails/storage`
- **Hatchbox** or **Render** (paid plan with a disk)

## Code map

| Path | What it is |
|---|---|
| `app/models/dua_list.rb` | A pilgrim's list; share slug, open/closed, progress |
| `app/models/dua_request.rb` | One dua; validation, limits, `complete!` (sends notifications) |
| `app/models/list_membership.rb` | Co-pilgrims |
| `app/controllers/submissions_controller.rb` | Public share page (`/d/:slug`) |
| `app/controllers/dua_lists_controller.rb` | Pilgrim dashboard + tawaf mode |
| `app/javascript/controllers/tawaf_controller.js` | Offline-friendly tawaf mode |
| `app/views/pwa/service-worker.js` | Offline caching |
| `app/services/whatsapp_notifier.rb` | Twilio WhatsApp sender |
