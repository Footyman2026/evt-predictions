# Ethan v Trevor – predictions website

A free website for your Premier League and Boro score predictions. Anyone with the link can view it.
You and Trevor sign in with an email and password to enter and lock in picks.

| Part | What it does | Cost |
|---|---|---|
| `docs/` | The website, hosted by **GitHub Pages** | Free |
| `supabase/` | The database (fixtures, picks, lock-ins) and its rules, on **Supabase** | Free plan |
| `updater/` + `.github/workflows/` | Every Sunday at 11pm, pulls Premier League and Boro Championship fixtures and results from **football-data.org** | Free |

The rules are enforced by the database, not just the page:
- you can only save your own picks
- no pick can be changed after kick-off, or after you've locked in that week
- a lock-in can't be undone
- each player's picks for a week stay hidden until both of you have locked in, or the game kicks off
- only Ethan (admin) can enter scores or add fixtures

Setup takes about 20 minutes. Do the steps in order.

---

## 1. Get a football-data.org token (2 min)
1. Go to https://www.football-data.org/client/register and sign up for the free plan.
2. They email you an **API token**. Keep it for step 4.

## 2. Create the database on Supabase (8 min)
1. Sign up at https://supabase.com and click **New project**. Name it `evt-predictions`, choose the **London** region, set a database password (save it somewhere), then **Create**.
2. When it's ready, open **SQL Editor > New query**.
3. Open `supabase/schema.sql`. Near the bottom, **change the two email addresses** to the ones you and Trevor will sign in with. Paste the whole file into the editor and click **Run**. It should say "Success".
4. Open a new query, paste the whole of `supabase/seed.sql` (the season so far: 164 fixtures and 289 picks) and click **Run**.
5. Copy three values into a Notepad file for now:
   - **Project URL**: click the green **Connect** button at the top of the project (or go to **Project Settings > Data API**). It looks like `https://abcd1234.supabase.co`.
   - **Publishable key**: go to **Project Settings > API Keys**. It starts `sb_publishable_`. This one goes into the website.
   - **Secret key**: on the same page, click the eye icon to reveal it, then copy it. It starts `sb_secret_`. This one **only** goes into GitHub secrets, never into the website.
   - If you only see a **Legacy API Keys** tab with **anon** and **service_role** keys, those work too: anon in place of the publishable key, service_role in place of the secret key.

## 3. Put the website on GitHub Pages (6 min)
1. Sign up at https://github.com and click **New repository**. Name it `evt-predictions`, make it **Public**, then **Create repository**.
2. Click **uploading an existing file**. Drag in **everything inside** this folder: `docs`, `supabase`, `updater`, `.github` and `README.md`. Then **Commit changes**.
   - On Windows, if you can't see `.github`, turn on **View > Show > Hidden items** in File Explorer.
3. In the repo, open `docs/config.js` and click the pencil icon. Paste your **Project URL** and **Publishable key** in place of the placeholders, then **Commit changes**.
4. Go to **Settings > Pages**. Under *Build and deployment*, choose **Deploy from a branch**, branch **main**, folder **/docs**, then **Save**.
5. After a minute or two the page shows your address, e.g. `https://yourname.github.io/evt-predictions/`. That's the link to share with Trevor.
6. Back in Supabase, go to **Authentication > URL Configuration** and set **Site URL** to that address, so sign-up confirmation emails link back to the site.

## 4. Switch on the Sunday update (3 min)
1. In the GitHub repo, go to **Settings > Secrets and variables > Actions > New repository secret** and add three secrets:
   - `SUPABASE_URL` = your Project URL
   - `SUPABASE_SERVICE_KEY` = the **Secret key** (`sb_secret_...`)
   - `FOOTBALL_DATA_TOKEN` = your football-data.org token
2. Open the **Actions** tab, click **Weekly fixtures and results**, then **Run workflow**. After about a minute it should go green. Click into it to see what was added.

From now on it runs every Sunday at 11pm (midnight during British Summer Time). You can also run it by hand any time from the Actions tab.

## 5. Sign in (2 min each)
1. Open the site, click **Sign in**, enter your email (the one in `schema.sql`) and a password, then click **Create account**.
2. Confirm the email Supabase sends you, then sign in. The header should say **Signed in as Ethan (admin)**.
3. Trevor does the same with his email.

Using a different email than the one in `schema.sql`? Change it in Supabase **Table Editor > players**.

---

## Good to know
- **Boro cup games:** football-data.org's free plan has the Premier League and the Championship, but not the FA Cup or Carabao Cup. Add those with the **Add a fixture** form at the bottom of the Upcoming tab (only visible to Ethan). After a game kicks off, Ethan also sees an **Enter final score** box on any game with no score yet.
- **Scores timing:** the free plan's scores can be slightly delayed, but by Sunday night every game from the weekend will be in.
- **Supabase free plan:** it pauses projects that go a week without activity. The Sunday update writes to the database every week, so this shouldn't happen. If it ever does, open the project in Supabase and click **Resume**.
- **GitHub schedule:** GitHub switches off schedules in repos with no activity for 60 days. The workflow saves `updater/last-run.txt` each week to stop that.
- **Fixing a mistake:** in Supabase **Table Editor** you can edit any score, pick or lock-in directly.
- **Never share the Secret key.** The publishable key in `config.js` is designed to be public.
