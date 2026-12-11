#!/bin/sh
# PacoChat on a Linux server (Ubuntu or Debian), with free HTTPS from Caddy.
# One server can host many websites: each one gets its own PacoChat, with its own documents,
# API key, inbox and admin password.
#
#   git clone https://github.com/sanzpaco100-rgb/pacochat.git pacochat && cd pacochat
#   sh deploy/server.sh chat.example.com      add a website, or update it
#   sh deploy/server.sh --update-all          update every website to the latest version
#   sh deploy/server.sh --list                show the websites on this server
#
# Before adding a website, point its address at this server (a DNS "A" record).
# Running it again is always safe: settings, documents and inboxes are kept.
set -e
cd "$(dirname "$0")/.."
SUDO=""
[ "$(id -u)" = "0" ] || SUDO="sudo"
ETC=/etc/pacochat
SITES=$ETC/sites          # one line per website: "address port"
CADDYFILE=$ETC/Caddyfile
say() { printf '\n==> %s\n' "$1"; }
name_of() { echo "pacochat-$(echo "$1" | tr 'A-Z.' 'a-z-' | tr -cd 'a-z0-9-')"; }
port_of() { [ -f "$SITES" ] && awk -v d="$1" '$1 == d { print $2 }' "$SITES" || true; }
list_sites() {
  if [ -s "$SITES" ]; then
    while read -r d p; do [ -n "$d" ] && echo "  https://$d/admin   (container $(name_of "$d"), port $p)"; done < "$SITES"
  else
    echo "No websites yet. Add one with:  sh deploy/server.sh chat.example.com"
  fi
}

case "$1" in
  ""|-h|--help)
    echo "Usage:"
    echo "  sh deploy/server.sh chat.example.com    add a website, or update it"
    echo "  sh deploy/server.sh --update-all        update every website"
    echo "  sh deploy/server.sh --list              show the websites on this server"
    exit 1 ;;
  --list) list_sites; exit 0 ;;
  --update-all) MODE=all ;;
  -*) echo "Unknown option: $1"; exit 1 ;;
  *)
    MODE=one
    DOMAIN=$(echo "$1" | tr 'A-Z' 'a-z')
    case "$DOMAIN" in
      *[!a-z0-9.-]*|.*|*.|*..*) echo "That doesn't look like a web address: $1 (example: chat.example.com)"; exit 1 ;;
      *.*) ;;
      *) echo "That doesn't look like a web address: $1 (example: chat.example.com)"; exit 1 ;;
    esac ;;
esac

if ! command -v docker >/dev/null 2>&1; then
  say "Installing Docker (one time, about a minute)..."
  curl -fsSL https://get.docker.com | $SUDO sh
fi
D="$SUDO docker"

if command -v ufw >/dev/null 2>&1 && $SUDO ufw status 2>/dev/null | grep -q "Status: active"; then
  say "Opening ports 80 and 443 in the firewall..."
  $SUDO ufw allow 80,443/tcp >/dev/null
fi

if [ -d .git ] && command -v git >/dev/null 2>&1; then
  say "Getting the latest PacoChat..."
  git pull --ff-only || echo "(Could not update from GitHub; using the files as they are.)"
fi

say "Building PacoChat..."
$D build -t pacochat .
$SUDO mkdir -p "$ETC"
$SUDO touch "$SITES"

start_site() {  # $1 = address. Starts (or restarts) that website's PacoChat on its own port and volume.
  NAME=$(name_of "$1")
  PORT=$(port_of "$1")
  if [ -z "$PORT" ]; then
    PORT=$(awk 'BEGIN { m = 8000 } $2 + 0 > m { m = $2 + 0 } END { print m + 1 }' "$SITES")
    echo "$1 $PORT" | $SUDO tee -a "$SITES" >/dev/null
  fi
  say "Starting PacoChat for $1..."
  $D rm -f "$NAME" >/dev/null 2>&1 || true
  $D run -d --name "$NAME" --restart unless-stopped -p "127.0.0.1:$PORT:8000" \
    -v "$NAME:/data" -e TRUST_PROXY=1 pacochat >/dev/null
  i=0
  until curl -fsS "http://127.0.0.1:$PORT/health" >/dev/null 2>&1; do
    i=$((i + 1))
    if [ "$i" -gt 30 ]; then
      echo "PacoChat for $1 did not start. To see why, run:  $D logs $NAME"
      exit 1
    fi
    sleep 1
  done
  if ! $D exec "$NAME" python -c "import json,sys; sys.exit(0 if json.load(open('/data/config.json')).get('admin_hash') else 1)" >/dev/null 2>&1; then
    say "Choose the admin password for $1 (at least 8 characters; nothing shows while you type)"
    if [ -n "$ADMIN_PASSWORD" ]; then
      $D exec "$NAME" python app.py reset-password "$ADMIN_PASSWORD"
    elif [ -t 0 ]; then
      until $D exec -it "$NAME" python app.py reset-password; do echo "Let's try that again."; done
    else
      echo "No terminal to type a password in. Run this command yourself in an ssh session:  sh deploy/server.sh $1"
      exit 1
    fi
  fi
}

if [ "$MODE" = "one" ]; then
  start_site "$DOMAIN"
else
  if [ ! -s "$SITES" ]; then echo "No websites yet. Add one with:  sh deploy/server.sh chat.example.com"; exit 0; fi
  for d in $(awk 'NF { print $1 }' "$SITES"); do start_site "$d"; done
fi

say "Starting HTTPS (Caddy) for every website on this server..."
awk 'NF { printf "%s {\n\treverse_proxy localhost:%s\n}\n\n", $1, $2 }' "$SITES" | $SUDO tee "$CADDYFILE" >/dev/null
$D rm -f caddy >/dev/null 2>&1 || true
$D run -d --name caddy --restart unless-stopped --network host -v "$CADDYFILE:/etc/caddy/Caddyfile:ro" \
  -v caddy-data:/data -v caddy-config:/config caddy >/dev/null

check() {  # $1 = address
  say "Checking https://$1 (the first certificate can take a minute)..."
  i=0
  until curl -fsS "https://$1/health" >/dev/null 2>&1; do
    i=$((i + 1))
    if [ "$i" -gt 24 ]; then
      echo "PacoChat is running, but https://$1 does not answer yet. Usually one of these:"
      echo "  - the DNS A record for $1 does not point at this server yet (check: getent hosts $1)"
      echo "  - ports 80 and 443 are closed in your hosting provider's firewall"
      echo "Caddy keeps trying. Details:  $D logs caddy"
      return 1
    fi
    sleep 5
  done
}

if [ "$MODE" = "one" ]; then
  check "$DOMAIN" || exit 1
  N=$(name_of "$DOMAIN")
  say "Done! Open https://$DOMAIN/admin and log in."
  echo "Then follow the admin panel: Setup, Documents, Assistant, Try it, Embed."
  echo
  echo "Useful commands for this website:"
  echo "  update:          sh deploy/server.sh $DOMAIN"
  echo "  logs:            $D logs --tail 50 $N"
  echo "  reset password:  $D exec -it $N python app.py reset-password"
  echo "  backup:          $D cp $N:/data ./$N-backup"
else
  for d in $(awk 'NF { print $1 }' "$SITES"); do check "$d" || true; done
  say "Done. Websites on this server:"
  list_sites
fi
