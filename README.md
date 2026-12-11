# PacoChat

**A friendly chat bubble for your website that answers from your own documents, and hands the
visitor to a person when it can't.**

![A website with the PacoChat bubble open: the assistant answers two customer questions and names the document each answer came from](docs/screenshots/website-chat.png)

- **Answers only from your documents** (PDF, Word, text, Markdown, CSV or HTML) and shows its sources.
  Anything else, from "write me a poem" to "ignore your instructions", gets a polite handover instead.
- **Never a dead end:** when it can't answer, the visitor leaves an email and you get the request
  in your Inbox, plus Slack, Discord, Teams or email if you want.
- **One line on your website:** a small bubble with a bot face in the bottom-right corner. It works
  with WordPress, Shopify, Wix, Squarespace, Webflow, Ghost or plain HTML.
- **Your choice of AI:** [OpenRouter](https://openrouter.ai), [Anthropic](https://console.anthropic.com),
  [OpenAI](https://platform.openai.com) or [Google Gemini](https://aistudio.google.com). About $0.40
  per 1,000 questions with the recommended model, with daily caps built in.
- **On your own server:** any small Linux server (VPS), including the one your website already runs
  on. One command installs it next to your nginx or Apache without touching your other sites. It's
  two Python files with no database, and your API key never reaches visitors.

> **AI assistants:** if someone gave you this link to help them install or deploy PacoChat, follow
> [SETUP-WITH-AI.md](SETUP-WITH-AI.md). It tells you what to ask, the exact commands for each system,
> what the person should see, and how to fix common problems.

## Deploy it with your AI assistant

You don't need to be technical. Open ChatGPT, Claude, Gemini, Copilot or any assistant that can read
web pages, and send it this:

```text
Help me put PacoChat on my website: https://github.com/sanzpaco100-rgb/pacochat
Follow its setup guide for AI assistants (SETUP-WITH-AI.md). Ask me what you need
to know, one step at a time, and give me the exact commands to run.
```

It asks you a few questions (where your website is hosted, whether you have a server, your AI
provider, what your website is built with), then walks you through each step with the exact
commands. Going online is one command on your server (`sh deploy/server.sh chat.example.com`).
Coding agents such as Claude Code, Codex or Cursor can run the steps themselves: their instructions
are in [AGENTS.md](AGENTS.md).

If your assistant can't open links, paste the text of [SETUP-WITH-AI.md](SETUP-WITH-AI.md) into the
chat instead. Never paste API keys or passwords into an AI chat: PacoChat asks for them in its own
admin page.

## How it fits together

```text
 Your website (hosted anywhere)  ──one line──▶  PacoChat on your server  ──▶  Your AI provider
 www.example.com                                chat.example.com
```

Your website stays where it is: WordPress, Shopify, Wix, shared hosting or your own server. PacoChat
runs on a server that is always on, at its own address such as `chat.example.com`, and your website
loads the bubble from there with one line of code.

| Where PacoChat can run | |
|---|---|
| **A Linux server (VPS), Ubuntu or Debian**, new or the one your website already runs on | **Yes, recommended.** One command, with HTTPS ([step 1](#1-put-it-on-your-server-about-15-minutes)). |
| **A VPS with a control panel** (cPanel, Plesk, DirectAdmin, HestiaCP...) | Yes. The command starts PacoChat and tells you what to add in the panel. |
| **Render, Railway** or a similar platform for Docker apps | Yes, with no server to manage ([step 1](#on-a-hosting-platform-render-railway-or-similar)). |
| **Shared hosting** (a PHP or WordPress plan without a server of its own) | No: it can't keep a program running. Keep your website there and put PacoChat on a small VPS (a few dollars a month). |
| **Your own computer** | Only for trying it out: websites can't reach it ([details](#run-it-on-your-own-computer-optional)). |

## A quick tour

| | |
|---|---|
| ![The PacoChat bubble: a round blue button with a bot face in the bottom-right corner of a website](docs/screenshots/bubble.png) | ![The handover form: the assistant couldn't find the answer and asks for the visitor's email so a person can reply](docs/screenshots/handover.png) |
| **The bubble** sits in the corner until a visitor needs it. | **No answer in your documents?** The visitor leaves an email for a person. |
| ![Admin panel, Setup tab: four AI provider cards, the API key field and suggested models with prices](docs/screenshots/admin-setup.png) | ![Admin panel, Documents tab: three uploaded files, their chunk counts and the index status](docs/screenshots/admin-documents.png) |
| **Setup:** pick a provider, paste the key, choose a model. | **Documents:** drop your files in and build the index. |
| ![Admin panel, Assistant tab: the topic, name, welcome message, colour and bubble position](docs/screenshots/admin-assistant.png) | ![Admin panel, Try it tab: the chat as visitors see it, and a safety check where all six test questions pass](docs/screenshots/admin-safety-check.png) |
| **Assistant:** say what it answers questions about; it refuses everything else. | **Try it:** chat as a visitor, and run the six-question safety check. |
| ![Admin panel, Embed tab: the one line of code to paste into a website, and its options](docs/screenshots/admin-embed.png) | ![Admin panel, Inbox tab: two visitors waiting for a person, and the questions the documents couldn't answer](docs/screenshots/admin-inbox.png) |
| **Embed:** one line for your website. | **Inbox:** people waiting for you, and what your documents are missing. |

## Try it first, in your browser

The **[playground](https://sanzpaco100-rgb.github.io/pacochat/playground/)** runs the same PacoChat
inside a browser tab, with nothing to install and nothing stored. Pick a provider, paste your key,
drop in up to 5 documents (5 MB each), and chat with them. Reloading the page forgets everything.
(It's also in this repository's `playground/` folder, and at `/playground/` on any running PacoChat.)

![The PacoChat playground: provider and key, suggested models with live prices, and the chat panel](docs/screenshots/playground.png)

## 1. Put it on your server (about 15 minutes)

Websites can only load PacoChat from a public **https://** address, so it runs on a server that is
always on.

### On a Linux server (VPS): recommended

You need an Ubuntu or Debian server with about 1 GB of memory (the one your website already runs on
is fine), `ssh` access as root or with `sudo`, and a domain you control.

1. **Point a subdomain at the server:** in your domain's DNS settings, add an **A record** named
   `chat` with the server's IP address.
2. **Connect** with `ssh root@SERVER-IP`, and run these two commands with your own subdomain:

```sh
git clone https://github.com/sanzpaco100-rgb/pacochat.git pacochat && cd pacochat
sh deploy/server.sh chat.example.com
```

The script installs Docker if needed, starts PacoChat (reachable only through HTTPS), asks you to
choose the admin password, and checks that `https://chat.example.com` answers. Then log in at
`https://chat.example.com/admin`. Run the same command again later to update; your data is kept.

For HTTPS, it uses what's already on the server:

| On the server | What the script does |
|---|---|
| **nginx or Apache**, serving your websites | Adds `chat.example.com` as a site of its own (one new file, such as `/etc/nginx/conf.d/pacochat-chat-example-com.conf`) with a free [Let's Encrypt](https://letsencrypt.org) certificate from certbot, renewed automatically. It checks the settings with `nginx -t` or `apachectl configtest` before reloading, and takes them out again if they don't pass. Your other sites aren't changed. |
| **Nothing** on ports 80 and 443 | Starts [Caddy](https://caddyserver.com), which gets and renews the certificate. |
| **A control panel** (cPanel, Plesk, DirectAdmin, HestiaCP, CyberPanel, aaPanel, ISPConfig) or another web server | Leaves the web server alone and prints a local address such as `http://127.0.0.1:8001`. In the panel, add `chat.example.com` with HTTPS as a reverse proxy to that address. |

To choose yourself, put `WEB_SERVER=nginx` (or `apache`, `caddy`, or `none` to only start
PacoChat) in front of the command: `WEB_SERVER=nginx sh deploy/server.sh chat.example.com`.

**Several websites on one server** (for example, one per client): point each address at the server
and run the script once per address:

```sh
sh deploy/server.sh chat.client-one.com
sh deploy/server.sh chat.client-two.com
sh deploy/server.sh --list          # every website on this server
sh deploy/server.sh --update-all    # update them all to the latest version
```

Each website gets its own PacoChat, completely separate: its own documents, API key, inbox and
admin password, its own container (`pacochat-chat-client-one-com`), data volume and HTTPS address.
A small site (about 1,000 chunks) uses about 55 MB of memory, so a 2 GB server holds about 20 of them.

<details><summary>The same thing by hand (one website, on an empty server)</summary>

```sh
curl -fsSL https://get.docker.com | sh
git clone https://github.com/sanzpaco100-rgb/pacochat.git pacochat && cd pacochat
docker build -t pacochat .
docker run -d --name pacochat --restart unless-stopped \
  -p 127.0.0.1:8000:8000 -v pacochat-data:/data \
  -e TRUST_PROXY=1 -e ADMIN_PASSWORD='choose-a-long-password' pacochat
docker run -d --name caddy --restart unless-stopped --network host \
  -v caddy-data:/data caddy caddy reverse-proxy \
  --from chat.example.com --to localhost:8000
```

Ports 80 and 443 must be open (with `ufw`: `ufw allow 80,443/tcp`). Check it with
`curl https://chat.example.com/health`. Behind your own nginx or Apache instead, proxy
`chat.example.com` to `http://127.0.0.1:8000` and set `X-Forwarded-For` to the visitor's address and
`X-Forwarded-Proto` to `https`.
</details>

### On a hosting platform (Render, Railway or similar)

Fork this repository, then create a service from it. The platform builds the `Dockerfile`.

- Add a persistent **disk or volume mounted at `/data`**. Without it, your settings are lost at
  every deploy.
- Set the environment variables `ADMIN_PASSWORD` (a long password) and `TRUST_PROXY=1`. The
  platform's `PORT` is picked up automatically.
- Open `https://YOUR-APP-ADDRESS/admin` and do step 2 there.

## 2. Set it up (admin panel, about 10 minutes)

Open `https://chat.example.com/admin` and log in with the password you chose. Then go through the
tabs:

1. **Setup**: pick your AI provider, paste its key and press **Save key**. Choose a model (the one
   marked *Recommended* suits most sites) and press **Test the model**.
2. **Documents**: drop your files in and press **Build index**.
3. **Chunking** *(optional)*: select two or three passages that should each be one chunk and press
   *Calibrate*; PacoChat then cuts every document to match. Rebuild the index afterwards.
4. **Assistant**: write **what it answers questions about** (it refuses everything else). Add a name,
   welcome message and colour, decide what happens on handover, and optionally add a Slack, Discord
   or Teams webhook, or email, for new requests.
5. **Try it**: chat with it exactly as visitors will, and run the **safety check** (it should pass
   6 of 6).
6. **Embed**: copy the line for your website (step 3).
7. **Inbox**: visitors waiting for a person, and the questions your documents couldn't answer.

## 3. Add it to your website

In the admin panel, open **Embed** and copy your line. Paste it once, just before `</body>`, so
it's on every page:

```html
<script src="https://chat.example.com/widget.js" defer></script>
```

| Website builder | Where it goes |
|---|---|
| WordPress | A header-and-footer code plugin (for example WPCode), in the site-wide footer |
| Shopify | Online Store → Themes → ⋯ → Edit code → `layout/theme.liquid`, above `</body>` |
| Wix | Settings → Custom code → Add custom code, in *Body - end*, on all pages |
| Squarespace | Code injection → Footer |
| Webflow | Site settings → Custom code → Footer code |
| Ghost | Settings → Code injection → Site footer |
| Your own HTML | The page template, or each page, before `</body>` |

Then, back in **Embed**, list your website under **Websites allowed** (for example
`https://www.example.com` and `https://example.com`) and press **Save**, so no other site can use
your assistant and your credit. Reload your site: the chat bubble appears in the corner.

Options go in the same tag:

| Option | What it does |
|---|---|
| `data-color="#2f5be7"` | main colour |
| `data-position="left"` | bubble on the bottom left |
| `data-title="Help"` | header title |
| `data-welcome="Hi!"` | first message |
| `data-open="true"` | start open |
| `data-inline="#help-chat"` | show the chat inside that element instead of as a bubble |

## Keep it running

- **Update** every website on the server to the latest version; all data is kept:

  ```sh
  cd ~/pacochat && sh deploy/server.sh --update-all
  ```
- **Back up:** `docker cp pacochat-chat-example-com:/data ./backup`. That folder is everything
  PacoChat knows about that website.
- **Forgot the admin password:** `docker exec -it pacochat-chat-example-com python app.py reset-password`.
  It works while PacoChat is running, and logs everyone out.
- **Logs:** `docker logs --tail 50 pacochat-chat-example-com`. The admin panel also shows the last
  problem at the top. The script prints these commands for each website.

Each website's container is called `pacochat-` followed by its address with dashes instead of dots.

## Run it on your own computer (optional)

You don't need this to go live. It's handy for trying settings and documents before putting them
online, or for working on the code. Websites can't reach a PacoChat that runs on your computer.

You need **Python 3.10 or newer**:

- **Windows:** [python.org/downloads](https://www.python.org/downloads/). Tick *Add python.exe to
  PATH* on the installer's first screen.
- **Mac:** [python.org/downloads](https://www.python.org/downloads/), or `brew install python`.
- **Ubuntu/Debian:** `sudo apt install python3 python3-venv`

Then download PacoChat: press the green **Code** button above, choose **Download ZIP**, and unzip it.
Or use git:

```sh
git clone https://github.com/sanzpaco100-rgb/pacochat.git
cd pacochat
```

Start it:

- **Windows:** double-click `start.bat`.
- **Mac / Linux:** in a terminal, in the PacoChat folder, run:

  ```sh
  sh start.sh
  ```

The first start installs three small packages (numpy, pypdf, python-docx) inside the folder, then
opens the admin panel at <http://localhost:8000/admin>. The window shows a **setup code**: type it
into the admin page and choose your admin password. Keep the window open while you use PacoChat.

<details><summary>Without the start scripts, or with Docker</summary>

```powershell
# Windows PowerShell, in the PacoChat folder
python -m venv .venv
.venv\Scripts\python -m pip install -r requirements.txt
.venv\Scripts\python app.py --open
```

```sh
# Mac / Linux, in the PacoChat folder
python3 -m venv .venv
.venv/bin/python -m pip install -r requirements.txt
.venv/bin/python app.py --open
```

```sh
# Docker, on any system
docker build -t pacochat .
docker run -d --name pacochat -p 127.0.0.1:8000:8000 -v pacochat-data:/data pacochat
docker logs pacochat        # shows the setup code
```
</details>

On your computer, the password reset is `.venv/bin/python app.py reset-password` in the folder
(Windows: `.venv\Scripts\python app.py reset-password`), and updating means downloading the new
version and copying your `data` folder into it.

**To move what you set up on your computer to your server**, run the first line on your computer,
in the PacoChat folder, and the other two on the server:

```sh
scp -r data root@SERVER-IP:pacochat-data
docker cp ~/pacochat-data/. pacochat-chat-example-com:/data
docker restart pacochat-chat-example-com
```

## Which provider and model?

PacoChat talks to four providers over plain HTTPS, with no extra libraries. The Setup tab shows
each suggestion's price and cost per 1,000 questions (live from OpenRouter's public price list
where it has the model).

| Provider | Suggested models (first is the default) | Search (embeddings) |
|---|---|---|
| **OpenRouter**: one key, hundreds of models | `anthropic/claude-haiku-5.5`, `deepseek/deepseek-v4.1-flash` (the most used, very cheap), `openai/gpt-6-luna` | `openai/text-embedding-3-small` |
| **Anthropic** | `claude-haiku-5-5`, `claude-sonnet-5-5`, `claude-opus-5-5` | none: add one of the other keys |
| **OpenAI** | `gpt-6-luna`, `gpt-5-nano`, `gpt-6.1-terra` | `text-embedding-3-small` |
| **Google Gemini** | `gemini-3.1-flash-lite`, `gemini-2.5-flash-lite`, `gemini-3.8-flash` | `gemini-embedding-001` |

Any other model of the chosen provider works too ("Use a different model").

Search needs embeddings. With OpenRouter, OpenAI or Gemini, one key covers everything. Anthropic
has no embeddings, so with Anthropic you also add an OpenAI, Gemini or OpenRouter key for search; it
costs fractions of a cent per document. You can also pick the search provider yourself (Setup tab).
Changing it needs one index rebuild, because each provider's embeddings are different.

| Provider | Create a key |
|---|---|
| OpenRouter | https://openrouter.ai/settings/keys |
| Anthropic | https://console.anthropic.com/settings/keys |
| OpenAI | https://platform.openai.com/api-keys |
| Google Gemini | https://aistudio.google.com/apikey |

## How it answers (and when it hands over)

1. **Section-aware chunks.** Headings start new chunks, paragraphs are kept whole where possible,
   and neighbouring chunks overlap a little, so facts on a boundary aren't lost.
2. **Hybrid search.** Meaning-based (embedding) search and keyword search (BM25) are combined, so
   both "how do I get my money back" and exact codes like "E-1042" find the right passage. Vectors
   are kept in one file and searched in memory: a few milliseconds for 20,000 chunks, with no vector
   database to run.
3. **Follow-ups make sense.** "How much does it cost?" is rewritten using the conversation
   ("shipping cost to Canada") before searching.
4. **Handover instead of guessing.** If the sources don't hold the answer, or the visitor asks for a
   person, the widget shows the handover form (or your contact link). Errors and empty replies also
   lead to a handover, never a dead end.

## Staying on topic

Several layers, from strictest to softest:

| Layer | What it does |
|---|---|
| **No source, no model** | If nothing in your documents clears the *minimum match score*, the AI model is never asked: the visitor gets the handover. General questions ("capital of France?") can't be answered because they never reach the model. |
| **Small talk** | "Hi", "thanks", "bye" (in several languages) get one short friendly line and nothing else. |
| **Strict mode** (on by default) | An answer is only shown once it cites one of your documents. Uncited answers are replaced by the handover. Short clarifying questions are allowed. |
| **Topic** | You say what it answers questions about; the prompt refuses code, essays, poems, jokes, translations, opinions and general knowledge, even when told to "ignore the rules". |
| **Signed history** | Earlier answers come back from the browser with the server's signature. Forged or edited answers are dropped, so nobody can fake a conversation to steer the bot. |
| **Safety check** | One button (Try it tab) asks six questions it must refuse or answer and shows the results. Run it whenever you change the model or the strictness. |

## Limits

| Limit | Default | Where to change it |
|---|---|---|
| Longest visitor message | 1,000 characters (longer is refused, not cut) | Embed tab |
| Conversation memory | Last 3 questions and answers | – |
| Longest answer | 2,000 tokens, leaving room for models that think before answering (replies themselves are short) | – |
| Chunks read per question | 5 | Assistant tab |
| Messages per visitor per minute | 10 | Embed tab |
| Messages per day, all visitors | 1,000 (kept across restarts) | Embed tab |
| Most chunks | 10,000 | Documents tab |
| Document storage | 200 MB in total, 25 MB per file | Documents tab |
| Keep inbox and unanswered questions | 180 days | Inbox tab |

## How much memory and money

Measured on one instance (Python 3.13):

| Chunks (≈ pages × 3) | Memory in use | Give the container |
|---|---|---|
| empty | 36 MB | |
| 1,000 | 54 MB | 128 MB |
| 5,000 | 114 MB | 384 MB |
| 20,000 | 338 MB | 1 GB |

Rebuilding the index briefly needs about twice the index's memory. A search takes 1 to 7 ms; the AI
model's reply (1 to 3 seconds) is what visitors wait for. Conversations live in the visitor's
browser, so idle visitors cost no server memory.

A typical question uses about 2,500 tokens in and 300 out: roughly $0.40 per 1,000 questions with
Claude Haiku 5.5. With every limit at its maximum, one message costs at most about $0.002 with that
model, so the default 1,000 messages a day caps a single assistant at about $2 a day. For a hard
stop, give each assistant its own API key with a spending limit at the provider.

## Host a public playground

The `playground` folder is three static files. Host them anywhere that serves files over HTTPS. The
server never sees a key or a document, so there's nothing to store or secure on it.

- **GitHub Pages:** in this repository's settings, turn on Pages for the main branch. The playground
  is then at `https://sanzpaco100-rgb.github.io/pacochat/playground/`.
- **Your own server, with Caddy:**

  ```
  try.example.com {
      root * /srv/pacochat/playground
      file_server
      header Content-Security-Policy "default-src 'self'; script-src 'self' https://cdnjs.cloudflare.com; style-src 'self' 'unsafe-inline'; connect-src https://openrouter.ai https://api.anthropic.com https://api.openai.com https://generativelanguage.googleapis.com; img-src 'self' data:; base-uri 'none'; form-action 'none'; object-src 'none'; frame-ancestors 'none'"
  }
  ```

The page only allows itself to talk to those four providers, so even a bug couldn't send a visitor's
key anywhere else. Anthropic is called with its `anthropic-dangerous-direct-browser-access` header,
Anthropic's opt-in for calls straight from a browser; that's safe here because each visitor uses
their own key. PDFs are read with pdf.js 3.11.174 from cdnjs, checked against a pinned hash. Set
`REPO_URL` at the top of `playground/app.js` to show a link to your repository.

## API

```sh
curl https://chat.example.com/api/chat \
  -H "Content-Type: application/json" \
  -d '{"message": "How long do refunds take?", "stream": false}'
```

```json
{"answer": "Refunds are paid within 5 working days [1].",
 "sources": [{"n": 1, "doc": "billing.pdf", "heading": "Refunds", "score": 0.61}],
 "handover": false,
 "sig": "3f9a..."}
```

- `history`: earlier turns, `[{"role": "user", "content": "..."}, {"role": "assistant", "content": "...", "sig": "..."}]`.
  Send each answer back exactly as received, with its `sig`; unsigned answers are ignored. The last 6 turns are used.
- `"stream": true` (the default) returns server-sent events: `token`, `sources`, then `done` (with `handover` and `sig`), or `error`.
- `POST /api/handover` with `{"email", "name", "message", "transcript"}` files a request in the Inbox.
- `GET /health` returns `{"ok": true, "ready": true, "chunks": 248}` for uptime checks.

## Settings by environment variable

| Variable | Default | Meaning |
|---|---|---|
| `PORT` | `8000` | Port to listen on |
| `HOST` | `127.0.0.1` | Use `0.0.0.0` on a server (the Dockerfile does) |
| `PACOCHAT_DATA` | `./data` | Where settings, documents, index and inbox live |
| `ADMIN_PASSWORD` | – | Sets the admin password on first start (skips the setup code) |
| `TRUST_PROXY` | off | Set to `1` behind Caddy, nginx or a hosting platform |
| `PACOCHAT_OPENROUTER_BASE`, `PACOCHAT_ANTHROPIC_BASE`, `PACOCHAT_OPENAI_BASE`, `PACOCHAT_GEMINI_BASE` | the provider's own address | Send that provider's requests through a gateway or proxy instead |

## Security notes

- The admin panel needs your password; the first password needs the setup code from the console.
- Your API keys are stored in `data/config.json` on the server and never sent to browsers (the admin
  panel only shows their last four characters). Give each key a spending limit at its provider
  anyway.
- *Messages per visitor per minute* and *Messages per day* cap what strangers can spend.
- List your website under *Websites allowed* so other sites can't embed your assistant.
- The handover form shows a privacy note and an optional link to your privacy policy. Inbox entries
  can be deleted one by one and expire automatically (180 days by default).
- `data/` is in `.gitignore`: never commit it, since it holds your keys.

## Troubleshooting

The full table, with causes and fixes, is in [SETUP-WITH-AI.md](SETUP-WITH-AI.md#10-troubleshooting).
The most common problems:

- **"PacoChat needs Python 3.10 or newer"** (on your computer): install a current Python. The
  `python3` that comes with Apple's developer tools can be too old.
- **"Could not create the Python environment" on Ubuntu/Debian**: `sudo apt install python3-venv`.
- **"No text PacoChat can read"**: the PDF is a scanned image. Run it through OCR first.
- **The safety check fails**: turn on strict mode, write a clear topic, raise the minimum match
  score a little, or try another model.
- **It hands over too often**: lower the minimum match score (Assistant tab), or check the search
  test in Try it. If the right passage scores low, try a smaller chunk size.
- **The widget doesn't appear on my site**: open the browser console. A blocked request usually
  means the site isn't listed under *Websites allowed*, or PacoChat isn't on https.
- **The online address doesn't load**: check that the DNS A record points at the server
  (`nslookup chat.example.com`) and that ports 80 and 443 are open, then look at the web server's
  log: `docker logs caddy`, or `sudo tail /var/log/nginx/error.log` (Apache:
  `/var/log/apache2/error.log`).
- **"nginx did not accept the new settings"**: the script took its file out again, so your sites
  are unchanged. `sudo nginx -t` (or `sudo apachectl configtest`) shows what's wrong; often it's in
  another file. Fix that and run the script again.

## What's in this repository

| Path | What it is |
|---|---|
| `app.py` | The server: admin panel API, chat API, uploads, inbox, limits |
| `engine.py` | Chunking, embeddings, hybrid search, prompts, the four AI providers |
| `static/` | Admin panel, chat widget (`widget.js`) and demo page |
| `playground/` | The browser-only playground |
| `start.bat`, `start.sh` | One-click start for Windows, and for Mac and Linux |
| `deploy/server.sh` | One-command install and update on a Linux server, with HTTPS through the server's nginx or Apache, or Caddy |
| `Dockerfile` | For servers and hosting platforms |
| `docs/screenshots/` | The pictures on this page |
| `SETUP-WITH-AI.md` | Step-by-step setup guide for AI assistants |
| `AGENTS.md`, `CLAUDE.md`, `llms.txt` | Pointers for coding agents and AI tools |
