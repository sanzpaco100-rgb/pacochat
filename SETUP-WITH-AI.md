# PacoChat setup guide for AI assistants

**You are an AI assistant, and someone gave you a link to the PacoChat repository because they want
help putting PacoChat on their website.** This file is your playbook: what to ask, which commands to
give, what the person should see after each one, and how to fix common problems. Follow it step by
step. Everything PacoChat can do is described here and in [README.md](README.md); don't invent
settings, files or commands that aren't in them.

Throughout this guide:

- **`OWNER/REPO`** means the GitHub account and repository from the link you were given. For
  `https://github.com/acme/pacochat` that is `acme/pacochat`. Put the real values into every
  command you show; never show `OWNER/REPO` to the person.
- **`chat.example.com`** means the address the person chooses for their assistant, and
  **`www.example.com`** means their website. Replace both with their real addresses.

The usual path is: an API key (section 5), PacoChat on their server (section 6), the admin panel
(section 7), and one line on their website (section 8). Running PacoChat on their own computer is
optional (section 12).

---

## 1. How to work with the person

1. **One step at a time.** Give one step, say what they should see, and wait for them to confirm
   or paste what they got before going on.
2. **Ask only what you need, and offer a default.** Most people want "the easiest way". Say what
   you recommend and why, in one sentence.
3. **Never ask for secrets in the chat.** API keys are pasted into PacoChat's admin page in their
   browser; the admin password is typed in their own terminal or browser. If they paste a key into
   the chat anyway, tell them to delete that key at their provider and create a new one.
4. **Say where every command runs**: "on your server, after `ssh`" or "on your computer". Give
   commands for their system only (Windows PowerShell, macOS Terminal, Linux shell).
5. **When something fails, ask for the exact output** (with any key or password removed) and use the
   troubleshooting table in section 10.
6. **If you can run commands yourself** (a coding agent with a terminal), ask before anything that
   changes a server, DNS records, money or accounts, and never type their passwords or keys for
   them.
7. **Use plain words.** Many people setting this up are not developers. Explain terms like "DNS
   record", "VPS" or "terminal" the first time they come up.

---

## 2. Facts about PacoChat (to answer questions)

- **What it is:** a chat bubble for a website that answers visitors' questions only from the site
  owner's documents (RAG: retrieval-augmented generation). When the documents don't hold the answer,
  it offers a person instead: the visitor leaves an email and the request lands in PacoChat's Inbox,
  plus Slack, Discord, Teams or email if set up.
- **Where it runs:** on a server that is always on, at its own address such as `chat.example.com`.
  - A **Linux server (VPS)** with Ubuntu or Debian is the recommended place, **including the server
    their website already runs on**. The deploy script finds the nginx or Apache that serves their
    websites and adds PacoChat to it as a site of its own, with HTTPS, without changing their other
    sites. On an empty server it uses Caddy for HTTPS.
  - A VPS with a **control panel** (cPanel, Plesk, DirectAdmin, HestiaCP, CyberPanel, aaPanel,
    ISPConfig) works too: the script starts PacoChat and prints a local address to add in the panel
    as a reverse proxy.
  - **Render or Railway** work, with no server to manage.
  - **Shared hosting** (a PHP or WordPress plan without a server of its own) **can't** run PacoChat:
    it can't keep a program running. Their website can stay there; PacoChat goes on a small VPS.
  - **Their own computer** is only for trying it out: websites can't reach it.
- **Their website can be hosted anywhere** (WordPress, Shopify, Wix, Squarespace, Webflow, shared
  hosting, their own server). It only gets one line of code that loads the bubble from PacoChat's
  address.
- **What it's made of:** Python 3.10 or newer with three packages (numpy, pypdf, python-docx), run
  in Docker on a server. There's no database and no build step. Everything is in one folder,
  `data/`, which holds settings, API keys, documents, the search index and the inbox.
- **Admin panel:** `https://chat.example.com/admin`, with the password chosen while installing (or
  `http://localhost:8000/admin` with a setup code, on their own computer).
- **AI providers:** OpenRouter, Anthropic, OpenAI or Google Gemini. One key is enough with
  OpenRouter, OpenAI or Gemini. **Anthropic has no embeddings** (which search needs), so with
  Anthropic they also add an OpenAI, Gemini or OpenRouter key for search.
- **Suggested models** (the first is the default):
  - OpenRouter: `anthropic/claude-haiku-5.5`
  - Anthropic: `claude-haiku-5-5`
  - OpenAI: `gpt-6-luna`
  - Gemini: `gemini-3.1-flash-lite`

  The Setup tab shows each suggestion's current price.
- **Cost:** only what the AI provider charges. That's about $0.40 per 1,000 questions with Claude
  Haiku 5.5; embedding documents costs fractions of a cent per page. Built-in limits are 10 messages
  a minute per visitor and 1,000 messages a day in total, both changeable in the Embed tab.
- **Memory:** about 54 MB for 1,000 chunks and 340 MB for 20,000. A server with 1 GB of memory is
  plenty for one assistant, even next to a website.
- **Several websites or clients:** one PacoChat per website, completely separate (documents, key,
  inbox, password). On one server, `deploy/server.sh` runs as many as needed, each with its own
  address; a 2 GB server holds about 20 small ones. Visitors' conversations live in their browsers,
  so the number of simultaneous visitors doesn't use server memory.
- **Privacy:** the documents and the inbox stay on their server. The AI provider receives the
  document text once, to embed it, and then for each question the question plus the best few
  passages.

---

## 3. Start: ask these questions

Ask them in this order, one or two at a time, and skip any the person has already answered.

1. **"Where is your website hosted, and what is it built with?"** (for example WordPress on shared
   hosting, Shopify, Wix, or their own server). This tells you whether they already have a server,
   and how to add the line of code later (section 8).
2. **"Do you have a Linux server (VPS) you can log in to with `ssh`?"**
   - **Yes** (the one their website runs on, or another one) → section 6A. Ask whether it has a
     control panel such as cPanel or Plesk; the script handles both cases.
   - **No** → recommend renting a small VPS with Ubuntu 24.04 and 1 GB of memory (a few dollars a
     month at providers such as Hetzner, DigitalOcean, Vultr, OVHcloud or Linode) → section 6A. Or,
     with no server to manage, Render or Railway → section 6B.
   - **"I only have shared hosting"** → explain that it can't run PacoChat, that their website can
     stay there, and that PacoChat goes on a small VPS (section 6A).
3. **"Which address should the assistant have, and can you change your domain's DNS?"** Suggest a
   subdomain such as `chat.example.com`.
4. **"Do you already have an API key from OpenRouter, Anthropic, OpenAI or Google Gemini?"** If not,
   recommend **OpenRouter**: one key, every model, and an easy credit limit (section 5).
5. **"Which computer are you using: Windows, Mac or Linux?"** So you can give the right `ssh`
   instructions.

If they'd like to see it working before anything else, start with the playground (section 4).
Then tell them the plan in three to five short lines, and start.

---

## 4. Try it in the browser (optional, nothing to install)

The playground runs the same PacoChat inside a browser tab and stores nothing. If the README links
a hosted playground (for the original repository:
https://sanzpaco100-rgb.github.io/pacochat/playground/), give them that. It's also in the
repository's `playground/` folder, and at `/playground/` on any running PacoChat.

1. Pick a provider and paste the key into the playground page (not into the chat).
2. Drop in up to 5 documents of up to 5 MB each, and press **Build index**.
3. Ask a question the documents answer, then one they don't ("What's the capital of France?").
   The first gets an answer with sources; the second gets the offer of a person.
4. Press **Run safety check**. It should say "All 6 passed".

---

## 5. Get an API key

Send them to the key page of their provider, and tell them to set a monthly spending or credit limit
there (a few dollars is plenty to start):

| Provider | Where to create the key | Looks like |
|---|---|---|
| OpenRouter | https://openrouter.ai/settings/keys | `sk-or-v1-...` |
| Anthropic | https://console.anthropic.com/settings/keys | `sk-ant-...` |
| OpenAI | https://platform.openai.com/api-keys | `sk-...` |
| Google Gemini | https://aistudio.google.com/apikey | `AIza...` |

Tell them to keep the key somewhere safe for section 7, and **not** to paste it into the chat.
With Anthropic, they also need a second key from OpenAI, Gemini or OpenRouter, for search.

---

## 6. Put it online

### 6A. On a Linux server (VPS): recommended

**What they need:** a VPS running Ubuntu 22.04+ or Debian 12+, with about 1 GB of memory and a
public IP address (the server their website already runs on is fine); root (or sudo) access with
`ssh`; and a domain they control.

**Step 1: DNS.** In their domain's DNS settings (at the registrar or DNS host), add a record:

- Type: `A`
- Name/host: `chat` (this makes `chat.example.com`)
- Value: the server's IP address

DNS can take a few minutes to work. They can check it from their computer with
`nslookup chat.example.com`, which should show the server's IP.

**Step 2: connect to the server**, from their computer:

```sh
ssh root@SERVER-IP
```

(Windows 10 and 11 have `ssh` built into PowerShell.) If they log in as a normal user rather than
root, put `sudo` in front of every `docker` command below; the script uses `sudo` by itself.

**Step 3: install and start, with one script.** Use their own subdomain:

```sh
git clone https://github.com/OWNER/REPO.git pacochat && cd pacochat
sh deploy/server.sh chat.example.com
```

(If `git` is missing: `apt update && apt install -y git`.) The script:

1. looks at what answers on ports 80 and 443, and says which way it will provide HTTPS:
   - **"Found nginx on this server"** (or apache2): it will add `chat.example.com` to that web server
     as a site of its own. Their other websites stay as they are.
   - **"Caddy will provide it"**: nothing else uses those ports, so it starts Caddy.
   - **"This server's websites are run by Plesk"** (or another panel or program): it won't change the
     web server; see "With a control panel" below.
2. installs Docker if it isn't there, and opens ports 80 and 443 if the `ufw` firewall is active;
3. builds and starts PacoChat. It listens only on the server itself; nothing else can reach it
   directly;
4. asks them to **choose the admin password**: they type it twice, and nothing shows while typing;
5. sets up HTTPS:
   - with **nginx or Apache**: writes one file for this address (for example
     `/etc/nginx/conf.d/pacochat-chat-example-com.conf`), gets a free Let's Encrypt certificate with
     certbot (installing certbot if needed; it renews by itself), and checks the settings with
     `nginx -t` or `apachectl configtest` before reloading. If the check fails, it takes its file out
     again, so their websites keep working, and stops with the web server's message;
   - with **Caddy**: Caddy gets and renews the certificate;
6. checks that `https://chat.example.com/health` answers, and prints "Done! Open
   https://chat.example.com/admin", followed by this website's commands for updating, logs,
   password reset and backup.

**With a control panel** (cPanel, Plesk, DirectAdmin, HestiaCP, CyberPanel, aaPanel, ISPConfig), or
another web server: the script ends with a line like
`https://chat.example.com   ->   http://127.0.0.1:8001`. In their panel, they add `chat.example.com`
as a domain or subdomain, turn on Let's Encrypt HTTPS for it, and set it to pass everything on
(reverse proxy) to that local address. Panels name this differently and change their menus, so look
up the panel's current documentation for "reverse proxy". The proxy should send `X-Forwarded-For`
and `X-Forwarded-Proto: https`. Then continue with step 4.

**To choose the web server themselves** (for example if detection got it wrong), put
`WEB_SERVER=nginx`, `apache`, `caddy` or `none` in front of the command:
`WEB_SERVER=nginx sh deploy/server.sh chat.example.com`. The choice is remembered for later runs.

**Several websites on one server** (for example an agency with one PacoChat per client): point each
address at the server, then run the same script once per address, e.g.
`sh deploy/server.sh chat.client-two.com`. Each website gets its own container
(`pacochat-chat-client-two-com`, the address with dashes for dots), its own data volume, port,
documents, key, inbox, admin password and HTTPS address. `sh deploy/server.sh --list` shows them, and
`sh deploy/server.sh --update-all` updates all of them. A small site (about 1,000 chunks) needs
about 55 MB of memory, so a 2 GB server holds about 20.

If it stops with "does not answer yet" or "No certificate for chat.example.com yet", the DNS record
isn't active yet or the hosting provider's own firewall blocks ports 80/443 (some providers have one
in their control panel). Fix that, then run the same command again. Running it again is always
safe: it also updates PacoChat and keeps the data.

If you're a coding agent running commands over `ssh` without a terminal, the script stops before the
password step. Ask the person to run `sh deploy/server.sh chat.example.com` themselves in their own
`ssh` session, so the password never passes through you.

<details><summary>The same thing by hand, on an empty server, if the script can't be used</summary>

```sh
curl -fsSL https://get.docker.com | sh
git clone https://github.com/OWNER/REPO.git pacochat && cd pacochat
docker build -t pacochat .
docker run -d --name pacochat --restart unless-stopped \
  -p 127.0.0.1:8000:8000 -v pacochat-data:/data \
  -e TRUST_PROXY=1 -e ADMIN_PASSWORD='choose-a-long-password' pacochat
docker run -d --name caddy --restart unless-stopped --network host \
  -v caddy-data:/data caddy caddy reverse-proxy \
  --from chat.example.com --to localhost:8000
ufw allow 80,443/tcp    # only if ufw is active
```

Behind an existing nginx or Apache instead of Caddy: proxy `chat.example.com` to
`http://127.0.0.1:8000` with HTTPS, and set `X-Forwarded-For` to the visitor's address and
`X-Forwarded-Proto` to `https`. The `nginx_conf` and `apache_conf` functions in `deploy/server.sh`
show complete settings.
</details>

**Step 4: check it.** They open `https://chat.example.com/admin` and log in with the password they
chose. (`curl https://chat.example.com/health` should print something like
`{"ok": true, "ready": false, "chunks": 0}`; "ready" turns true once a key is saved and the index
is built.) Then go to section 7.

### 6B. On a hosting platform (Render or Railway)

These platforms build the included `Dockerfile` from a GitHub repository. Steps and prices change,
so check the platform's current documentation if a screen looks different.

1. They need their own copy of the repository on GitHub: **Fork** it, or upload the folder to a new
   repository.
2. Create the app:
   - **Render:** New → Web Service → connect the repository. Render detects the Dockerfile. Add a
     **Disk** mounted at `/data` (disks need a paid instance type; without a disk, everything is
     lost at each deploy).
   - **Railway:** New Project → Deploy from GitHub repo → choose the repository. Add a **Volume**
     mounted at `/data`, then generate a public domain in the service's networking settings.
3. Set these environment variables:
   - `ADMIN_PASSWORD`: a long password
   - `TRUST_PROXY`: `1`

   The platform provides `PORT`, and PacoChat uses it automatically.
4. Open `https://THEIR-APP-ADDRESS/admin`, log in, and do section 7 there.
5. Optional: point their own subdomain at it with the platform's "custom domain" setting.

---

## 7. Set up the assistant (in the admin panel)

In the online admin panel (`https://chat.example.com/admin`), walk them through the tabs in this
order. All of it is point and click.

1. **Setup**
   - Click their provider's card, paste the key into the key box, and press **Save key**.
   - Choose a model: the one marked **Recommended** suits most sites.
   - Press **Test the model**. It should say "Works".
   - With Anthropic: the **Search (embeddings)** section asks for the second key. Paste it there and
     save.
2. **Documents**
   - Drop in their files: PDF, Word (.docx), text, Markdown, CSV or HTML.
   - Press **Build index**. When it's done it says "Ready: N chunks" (later "Up to date: N chunks").
   - Scanned PDFs have no text to read; they need OCR first.
3. **Chunking** (optional): leave the default unless answers miss things. They can select two or
   three passages that should each be one chunk and press **Calibrate**, then rebuild the index.
4. **Assistant**
   - **What it answers questions about** is the most important field: one sentence, for example
     "Acme's products, orders, shipping, billing and returns". The assistant refuses everything else.
   - Fill in the name, company, welcome message and colour.
   - Leave **Strict mode** on, and keep the **minimum match score** at 0.25 to start.
   - **Human handover**: ask for the visitor's email (requests go to the Inbox), or link to their
     contact page.
   - **Tell me about new requests** (optional): paste a Slack, Discord or Microsoft Teams incoming
     webhook URL, or fill in the email (SMTP) settings, then press **Send a test notification**.
   - Press **Save assistant settings**.
5. **Try it**
   - Chat with it as a visitor would. Ask real customer questions, then a few it should refuse.
   - Press **Run safety check**. It should pass 6 of 6.
   - If the right answer isn't found, use **Search test** to see the scores. Lower the minimum match
     score a little, or add the missing information to the documents.

When they're happy, go to section 8 to add it to their website.

---

## 8. Add it to their website

1. In the **online** admin panel, open **Embed**. It shows their line of code, like:

   ```html
   <script src="https://chat.example.com/widget.js" defer></script>
   ```

   If Embed says "PacoChat is running on this computer", they're in an admin panel on their own
   computer: they need the online one.
2. Paste the line once, so it's on every page, just before `</body>`:

   | Website builder | Where it goes |
   |---|---|
   | WordPress | Install a header-and-footer code plugin (for example WPCode) and put it in the site-wide **footer** box. |
   | Shopify | Online Store → Themes → ⋯ → **Edit code** → `layout/theme.liquid`, just above `</body>`. |
   | Wix | Settings → **Custom code** → Add custom code; place it in **Body - end**, on **all pages**. Needs a premium plan with a connected domain. |
   | Squarespace | **Code injection**, in the **Footer** box (on plans that include code injection). |
   | Webflow | Site settings → **Custom code** → Footer code, then publish (needs a paid site plan). |
   | Ghost | Settings → **Code injection** → Site footer. |
   | Hand-written HTML | The page template, or every `.html` file, just before `</body>`. |

   Menu names change from time to time. If a menu isn't where this table says, look in the
   builder's help pages for "custom code", "footer code" or "code injection".
3. Back in **Embed**, under **Websites allowed to use this assistant**, add the website's addresses,
   one per line, and press **Save**. Include both forms if the site uses both:

   ```
   https://www.example.com
   https://example.com
   ```

   With the list empty, any website could embed their assistant and spend their credit.
4. Reload the website. A small round bubble with a bot face appears in the bottom-right corner
   (bottom-left with `data-position="left"`). Click it and ask a question.

**Options** go in the same line of code:

| Option | What it does |
|---|---|
| `data-color="#2f5be7"` | main colour |
| `data-position="left"` | bubble on the bottom left |
| `data-title="Help"` | header title |
| `data-welcome="Hi!"` | first message |
| `data-open="true"` | start open |
| `data-inline="#help-chat"` | show the chat inside the element with that id instead of as a bubble |

For example:

```html
<script src="https://chat.example.com/widget.js" data-position="left" defer></script>
```

**If the site has a Content-Security-Policy:** it must allow `https://chat.example.com` in
`script-src` and `connect-src`.

**For developers:** the same answers are available as an API.
`POST https://chat.example.com/api/chat` with `{"message": "...", "stream": false}`. The Embed tab
shows a ready-made `curl` example, and the README documents the API.

---

## 9. After launch

- **Inbox** (admin panel): visitors who asked for a person, with the whole conversation, and the
  **questions it couldn't answer**. Those tell the owner what to add to the documents; after adding
  it, rebuild the index.
- **Update to a new version:**
  - On a VPS, run the script again. It pulls the new version and rebuilds every website on the
    server; their data volumes keep everything:

    ```sh
    cd ~/pacochat && sh deploy/server.sh --update-all
    ```
  - On a platform: push to GitHub (or sync the fork); the platform rebuilds.

On a VPS, each website's container is `pacochat-` plus its address with dashes for dots (for
`chat.example.com`: `pacochat-chat-example-com`); `sh deploy/server.sh --list` shows them all.

- **Back up:** `docker cp pacochat-chat-example-com:/data ./backup` on the server, then download it
  from their computer with `scp -r root@SERVER-IP:backup .`
- **Forgot the admin password:** `docker exec -it pacochat-chat-example-com python app.py reset-password`
- **See what it's doing:** `docker logs --tail 50 pacochat-chat-example-com`. The admin panel also
  shows the last problem at the top.
- **Several websites:** run `sh deploy/server.sh <address>` once per website (section 6A).
- **Remove a website:** take the line out of the website, then on the server:
  1. `docker rm -f pacochat-chat-example-com`, and delete its line from `/etc/pacochat/sites`.
  2. With **nginx**: delete `pacochat-chat-example-com.conf` from `/etc/nginx/conf.d/` (or
     `/etc/nginx/sites-enabled/`) and run `systemctl reload nginx`. With **Apache**:
     `a2dissite pacochat-chat-example-com && systemctl reload apache2`. With **Caddy**: run
     `sh deploy/server.sh --update-all` so Caddy forgets it.
  3. Run `docker volume rm pacochat-chat-example-com` only if its data should be deleted too.

---

## 10. Troubleshooting

| What they see | Why | What to do |
|---|---|---|
| `git: command not found` on the server | git isn't installed | `apt update && apt install -y git`, then run the clone command again. |
| "No certificate for chat.example.com yet" | Let's Encrypt couldn't reach the address: DNS not active yet, or port 80 blocked | Check `getent hosts chat.example.com` shows the server IP, open port 80 in the provider's panel, and run the script again. |
| "nginx did not accept the new settings" (or apache2) | The web server's own check failed. The script took its file out again, so their sites still work | Run `nginx -t` (or `apachectl configtest`) to see the problem; it's often in another site's file. Fix it, then run the script again. |
| "This server's websites are run by Plesk" (or cPanel, another panel, or a program) | The script doesn't change web servers that something else manages | Add the address in the panel as a reverse proxy to the local address the script printed (section 6A, "With a control panel"). |
| The script found the wrong web server | Detection looks at what listens on ports 80 and 443 | Run it again with `WEB_SERVER=nginx` (or `apache`, `caddy`, `none`) in front. |
| `deploy/server.sh` says the address "does not answer yet" | DNS not active yet, or the provider's firewall blocks 80/443 | Check `getent hosts chat.example.com` shows the server IP, open the ports in the provider's panel, and run the script again (it's safe to repeat). |
| `curl https://chat.example.com/health` fails | DNS not ready, ports closed, or the web server isn't running | `nslookup chat.example.com` must show the server IP; open ports 80/443; check `docker ps`, and the web server's log: `docker logs caddy`, or `tail /var/log/nginx/error.log` (Apache: `/var/log/apache2/error.log`). |
| Caddy log mentions a certificate or "challenge" error | DNS doesn't point at this server yet, or port 80 is blocked | Fix the A record and the firewall, then `docker restart caddy`. |
| "Test the model" fails with 401 or "invalid key" | The key is wrong, or was deleted | Create a new key, paste it, and press Save key. |
| 402, "insufficient credit" or "quota" | No credit or spending limit reached at the provider | Add credit or raise the limit at the provider. |
| A "model not found" error | That model id doesn't exist at that provider | Pick one of the suggested models in Setup. |
| Search needs a key (Anthropic) | Anthropic has no embeddings | Add an OpenAI, Gemini or OpenRouter key in Setup → Search, then rebuild the index. |
| "No text PacoChat can read" | A scanned PDF (pictures of text) | Run OCR on it first, or upload a text version. |
| It hands over too often | The right passage scores under the minimum, or the information isn't there | Try it → Search test. Lower the minimum match score a little, or add the information to the documents and rebuild. |
| It answers things it shouldn't | The minimum score is too low, or the topic is vague | Raise the minimum match score, write a clearer topic, keep strict mode on, and run the safety check. |
| The bubble doesn't appear on the website | The line isn't on the page, the site isn't in Websites allowed, or the site's CSP blocks it | View the page source to check the line is there; add the exact site address (`https://...`, no trailing path) to Websites allowed; allow the PacoChat address in the CSP. |
| The bubble appears but says the assistant is unavailable | No key, no index, or the provider is failing | Open the admin panel: the problem shows at the top of Setup. Check `/health`. |
| "Too many messages" for visitors | The per-visitor or daily limit was reached | Raise the limits in Embed if it's real traffic. |
| Everything was lost after a restart (platform) | No persistent disk or volume at `/data` | Add a disk or volume mounted at `/data`, then set it up again. |
| On their computer: `python` isn't recognised, or the Microsoft Store opens | Python isn't installed, or isn't on PATH | Install it from python.org with "Add python.exe to PATH" ticked, then reopen the terminal (section 12.1). |
| On their computer: "PacoChat needs Python 3.10 or newer" | Their Python is too old (Mac developer tools ship 3.9) | Install a current Python from python.org or `brew install python`. |
| On their computer: "Could not create the Python environment" (Ubuntu/Debian) | `python3-venv` is missing | `sudo apt install python3-venv`, then `sh start.sh` again. |
| On their computer: "Installing the packages failed" | No internet, or a proxy is blocking pip | Check the connection and run the script again. |
| On their computer: "Address already in use" / port 8000 busy | Another program, or another PacoChat, uses port 8000 | Close the other window, or start on another port: in PowerShell, in the folder, `$env:PORT=8001; .\start.bat`; on Mac/Linux `PORT=8001 sh start.sh`. Then use `localhost:8001`. |
| On their computer: the admin page asks for a setup code they can't find | It's printed in the PacoChat window (or `docker logs pacochat`) | Look there. It changes every start until a password is set. |

---

## 11. Done when

- [ ] The admin panel opens at `https://chat.example.com/admin` (or the platform address) with a password.
- [ ] Setup shows a saved key, and **Test the model** works.
- [ ] The index is built ("Ready" or "Up to date" in Documents), and **What it answers questions about** is filled in.
- [ ] The safety check passes 6 of 6.
- [ ] The line of code is on the website, and the website is listed under **Websites allowed**.
- [ ] A real question on the live website gets an answer with sources, and "Talk to a person" reaches the Inbox.

Congratulate them, and remind them to check the **Inbox** and the **questions it couldn't answer**
every week or so.

---

## 12. Optional: run it on their own computer

Only if they want to try settings and documents before putting them online, or to work on the code.
Websites can't reach a PacoChat that runs on their computer, so they still need section 6 to go
live. If you're a coding agent, you may run these local steps yourself.

### 12.1 Python

Ask them to check whether Python is installed:

- Windows (PowerShell): `python --version`
- Mac or Linux (Terminal): `python3 --version`

They need **3.10 or newer**. If it's missing or older:

- **Windows:** install from https://www.python.org/downloads/ and **tick "Add python.exe to PATH"**
  on the installer's first screen. Then close and reopen PowerShell. (Or run
  `winget install Python.Python.3.12`.) If `python` opens the Microsoft Store, Python isn't
  installed yet.
- **Mac:** install from https://www.python.org/downloads/, or with Homebrew run `brew install python`.
  The `python3` that comes with Apple's developer tools can be 3.9, which is too old.
- **Ubuntu / Debian:** `sudo apt update && sudo apt install -y python3 python3-venv`

### 12.2 Download

Easiest: open `https://github.com/OWNER/REPO`, press the green **Code** button, choose **Download
ZIP**, and unzip it (for example into Documents). The folder is called `REPO-main`.

Or with git:

```sh
git clone https://github.com/OWNER/REPO.git
cd REPO
```

### 12.3 Start it

- **Windows:** open the folder and double-click **`start.bat`**. If Windows asks whether to run it,
  allow it: it's the start script from the ZIP they just downloaded.
- **Mac or Linux:** open Terminal, type `cd ` (with a space), drag the folder onto the Terminal
  window, press Enter, then run:

```sh
sh start.sh
```

The first start installs the three packages inside the folder (in `.venv`) and takes about a minute.
They should then see:

```
Setting up PacoChat for the first time. This takes a minute...
PacoChat is running. Admin panel: http://localhost:8000/admin
First visit? Your setup code is: 3A9F27
Press Ctrl+C to stop.
```

Their browser opens the admin panel. They type the **setup code** from that window and choose an
admin password (at least 8 characters), then do section 7 there. Tell them to **keep that window
open**: closing it stops PacoChat. Next time they just run `start.bat` or `sh start.sh` again.

**If the script doesn't work**, the same thing by hand (in the PacoChat folder):

```powershell
# Windows PowerShell
python -m venv .venv
.venv\Scripts\python -m pip install -r requirements.txt
.venv\Scripts\python app.py --open
```

```sh
# Mac / Linux
python3 -m venv .venv
.venv/bin/python -m pip install -r requirements.txt
.venv/bin/python app.py --open
```

**With Docker instead of Python** (if they already use Docker): this works the same on every system:

```sh
docker build -t pacochat .
docker run -d --name pacochat -p 127.0.0.1:8000:8000 -v pacochat-data:/data pacochat
docker logs pacochat        # shows the setup code
```

Then open http://localhost:8000/admin.

### 12.4 Later

- **Password reset** on their computer, in the folder: `.venv/bin/python app.py reset-password`
  (Windows: `.venv\Scripts\python app.py reset-password`).
- **Update:** download the new ZIP and copy their old `data` folder into it.
- **Move it to their server** once PacoChat runs there (section 6A). Run the first line on their
  computer, inside the PacoChat folder, and the other two on the server:

  ```sh
  scp -r data root@SERVER-IP:pacochat-data                          # on their computer
  docker cp ~/pacochat-data/. pacochat-chat-example-com:/data        # on the server
  docker restart pacochat-chat-example-com                           # on the server
  ```

  The copied settings include their computer's admin password, which then replaces the one chosen
  on the server.
