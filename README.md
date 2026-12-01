# Garmin Forerunner 255 — Quick Thought Capture & Instant AI Email

Capture thoughts day and night directly on your **Garmin Forerunner 255** (5 buttons, no mic, no touchscreen), queue them offline with timestamps, and automatically receive clean **Gemini Flash–summarized instant emails** whenever your watch syncs with your phone.

---

## What's Inside

- `watch-app/` — **Garmin Connect IQ (Monkey C)** watch app + Glance + 15-minute background sync for `fr255`, `fr255m`, `fr255s`, `fr255sm`:
  - **Quick-Log (Default):** Pick a Category (`To-do`, `Respond`, `Idea`, `Personal`, `Health`, `School`, `Project`, `Shopping`, `Random`) → **Skip & Save**, pick 1+ **Quick Hints** (`call`, `text`, `email`, `buy`, `check`, `look up`, `ask`, `fix`, `read`, `watch`, `write`, `plan`, `remember`, `Mom`, `Dad`, `friend`, `doctor`, `app`), or **Spell Word** with the 3-Way Split Picker.
  - **3-Way Split Picker:** Reach any letter `A–Z` or `SPACE` in **exactly 3 short button taps** (`UP`, `START`, `DOWN`). Press `BACK` to step back or save/undo. Zero long-presses (never triggers the 255's Music shortcut).
  - **Instant Vibration + Offline Queue:** Double-buzz confirmation on save; syncs immediately when your phone is connected, or queues safely offline and retries every 15 minutes in the background.
- `backend/` — **Zero-database Cloudflare Worker** (free tier):
  - Receives batches at `POST /thoughts`
  - Cleans up watch shorthand & summarizes with **Google Gemini Flash** (`gemini-flash-latest` free tier)
  - Sends an instant formatted email via **Resend** (free tier) behind a pluggable `DeliveryAdapter` interface

---

## Step 1: Deploy the Free Backend (5 Minutes)

### 1. Get two free API keys
1. **Gemini Flash API key:** Go to [Google AI Studio](https://aistudio.google.com/apikey) → Create API Key (free tier).
2. **Resend Email API key:** Go to [Resend](https://resend.com) → Sign up (free tier = 3,000 emails/month) → Create API Key.
   - *Tip:* Using Resend's default `onboarding@resend.dev` sender works immediately with **no custom domain** as long as `TO_EMAIL` is the email address you signed up to Resend with.

### 2. Install Node.js (if not installed) & deploy to Cloudflare Workers
1. Install Node.js LTS from [nodejs.org](https://nodejs.org) (or `brew install node`).
2. Create a free account at [dash.cloudflare.com](https://dash.cloudflare.com).
3. In your terminal:
   ```bash
   cd garmin-thought-capture/backend
   npm install
   npx wrangler login
   ```
4. Set your 4 secrets (Cloudflare will prompt for each value):
   ```bash
   npx wrangler secret put API_KEY         # invent any secret password, e.g. my-watch-2026-secret
   npx wrangler secret put GEMINI_API_KEY  # from Google AI Studio
   npx wrangler secret put RESEND_API_KEY  # from Resend (starts with re_)
   npx wrangler secret put TO_EMAIL        # your email address
   ```
5. Deploy:
   ```bash
   npm run deploy
   ```
   Cloudflare prints your HTTPS URL, e.g. `https://garmin-thought-capture.<your-subdomain>.workers.dev`.

### 3. Test it before touching the watch!
```bash
chmod +x test-sync.sh
./test-sync.sh https://garmin-thought-capture.<your-subdomain>.workers.dev/thoughts YOUR_API_KEY
```
You should receive a summarized email in your inbox within a few seconds!

---

## Step 2: Build & Install the Watch App on Your Forerunner 255

### 1. Install Garmin Connect IQ SDK Manager
1. Download the **Connect IQ SDK Manager** from [developer.garmin.com/connect-iq/sdk/](https://developer.garmin.com/connect-iq/sdk/).
2. Open SDK Manager → download the latest **SDK** and the **Forerunner 255** device profile (`fr255`, `fr255m`, `fr255s`, or `fr255sm` matching your watch).
3. In **VS Code**, install the official **Monkey C** extension (`garmin.monkey-c`) and generate a developer key (`Monkey C: Generate a Developer Key`).

### 2. Bake in your Webhook URL & API Key
Copy `watch-app/resources/settings/properties.xml.example` to `watch-app/resources/settings/properties.xml` and update:
- `webhookUrl` → `https://garmin-thought-capture.<your-subdomain>.workers.dev/thoughts`
- `apiKey` → the exact `API_KEY` you set in Cloudflare
- *(Optional)* Edit `categories` and `hints` right here too!

### 3. Test in the Forerunner 255 Simulator
Open `watch-app/` in VS Code → press `F5` (or `Monkey C: Run`) → pick your Forerunner 255 model.

### 4. Put it on your real watch
You have two options:

- **Option A — Fast USB Sideload (2 minutes, great for testing):**
  1. In VS Code, run `Monkey C: Build for Device` → choose your exact 255 model (`fr255`, `fr255m`, `fr255s`, or `fr255sm`).
  2. Plug your Forerunner 255 into your Mac via USB (on macOS, use [OpenMTP](https://openmtp.ganeshrvel.com/) or Android File Transfer for MTP devices).
  3. Copy the compiled `.prg` file into `GARMIN/APPS/` on the watch and safely eject.
- **Option B — Private Beta on Connect IQ Store (Recommended for daily use):**
  1. Run `Monkey C: Export Project` to create an `.iq` file.
  2. Upload it as a **Beta App** in the [Connect IQ Developer Dashboard](https://apps.garmin.com/developer/dashboard) (free, private — only your own Garmin account can see/install it).
  3. Install wirelessly via the **Garmin Connect IQ** phone app — this unlocks the **Settings screen on your phone** so you can edit your Categories and Quick Hints anytime without rebuilding!

### 5. Pin it for 2-Press Launch
On your Forerunner 255:
- Hold `UP` → **Appearance** → **Glances** → add **Quick Thought** and move it to the **top** of your glance loop.
- Now from your watch face, pressing **`UP` → `START`** (2 blind presses, even in the dark) launches Quick Thought immediately!

---

## Switching Email to Notion / Telegram / Obsidian Later

All delivery logic lives in `backend/src/deliver/`:
1. Create a new file (e.g. `backend/src/deliver/telegram.ts` or `notion.ts`) implementing `DeliveryAdapter` (`send(digest: DigestPayload)`).
2. Register it in `backend/src/deliver/adapter.ts`.
3. Update `DELIVERY_PROVIDER` in `backend/wrangler.toml` and run `npm run deploy`.

Zero changes required on the watch!
