# Instructions for AI coding agents

## If someone asked you to install, deploy or set up PacoChat

Follow [SETUP-WITH-AI.md](SETUP-WITH-AI.md) from section 1. It has the questions to ask, the commands
for each system, the expected output and a troubleshooting table.

- PacoChat goes live on a server (a Linux VPS, possibly the one the website already runs on), not
  on the person's computer. Running it locally is optional, for trying it out (section 12).
- You may run the local steps yourself: installing Python packages into `.venv`, and starting
  PacoChat with `start.bat`, `sh start.sh` or `python app.py`.
- **Ask first** before anything on a server, before DNS changes, and before anything that costs money
  or creates accounts.
- **Never handle secrets.** The person pastes API keys into PacoChat's admin panel and types the admin
  password themselves. If you run `deploy/server.sh` without a terminal, it stops before the password
  step; ask the person to run that one command themselves, in their own `ssh` session.
- Server deployment is one command: `sh deploy/server.sh chat.example.com`. It is safe to repeat and
  also updates PacoChat. Run it once per website to host several on one server (`--list` shows
  them, `--update-all` updates them all).
- It detects what serves ports 80 and 443. With nginx or Apache it adds one site file and a
  Let's Encrypt certificate (certbot), checks the config before reloading and removes its file if
  the check fails; on an empty server it starts Caddy; with a control panel it changes nothing and
  prints the local address to proxy to. `WEB_SERVER=nginx|apache|caddy|none` overrides it.

## If you're changing the code

| Path | What it is |
|---|---|
| `engine.py` | Chunking, provider clients (OpenRouter, Anthropic, OpenAI, Gemini), embeddings, hybrid search (vectors + BM25), prompts, streaming |
| `app.py` | Python standard-library HTTP server: admin API, chat API, uploads, inbox, rate limits, settings in `data/config.json` |
| `static/admin.html` | The admin panel (one file, no build step) |
| `static/widget.js` | The chat bubble that websites embed (Shadow DOM, no dependencies) |
| `playground/` | Browser-only version. `engine.js` mirrors `engine.py`: keep chunking, prompts and the handover rules identical in both |
| `deploy/server.sh` | Installer for Ubuntu/Debian: Docker, PacoChat, and HTTPS through the server's nginx or Apache (certbot), or Caddy |

- Keep it small: the Python standard library plus `numpy`; `pypdf` and `python-docx` are optional
  for PDF and Word. No frameworks, no database, no build step.
- Run it: `python app.py`, then open http://localhost:8000/admin. The setup code is printed in the
  terminal, or set `ADMIN_PASSWORD` first.
- Never commit `data/`: it holds API keys, documents and visitor emails.
- User-facing text is plain and short; error messages say what to do next.
