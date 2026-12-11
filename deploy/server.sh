#!/bin/sh
# PacoChat on a Linux server (Ubuntu or Debian), with free HTTPS. It works on an empty server and on
# the server that already hosts your website:
#   - nginx or Apache already running: each chat address is added to it as a site of its own, with a
#     free Let's Encrypt certificate. Your existing sites are left as they are.
#   - nothing on ports 80 and 443: Caddy is started for HTTPS.
#   - a control panel (cPanel, Plesk...) or another web server: PacoChat is started, and the script
#     prints the local address to add in the panel as a reverse proxy.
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
# To choose the web server yourself: WEB_SERVER=nginx sh deploy/server.sh chat.example.com
# (nginx, apache, caddy, or none to only start PacoChat).
set -e
cd "$(dirname "$0")/.."
SUDO=""
[ "$(id -u)" = "0" ] || SUDO="sudo"
D="${SUDO:+$SUDO }docker"
ETC=/etc/pacochat
SITES=$ETC/sites          # one line per website: "address port"
WEBFILE=$ETC/webserver    # which web server gives the websites HTTPS: caddy, nginx, apache or none
CADDYFILE=$ETC/Caddyfile
ACME=/var/www/pacochat-acme   # where Let's Encrypt checks the address (nginx and Apache)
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

# ---- Which web server answers on ports 80 and 443?
listeners() {  # the names of the programs listening on ports 80 and 443, e.g. "nginx"
  if command -v ss >/dev/null 2>&1; then
    $SUDO ss -ltnpH '( sport = :80 or sport = :443 )' 2>/dev/null | grep -o '"[^"]*",pid=' | cut -d'"' -f2 | sort -u | tr '\n' ' ' | sed 's/ *$//'
  fi
}
detect_web() {  # sets WEB (caddy, nginx, apache or none) and WHO (what runs the web server)
  WHO=""
  for p in cpanel:cPanel psa:Plesk directadmin:DirectAdmin hestia:HestiaCP vesta:VestaCP CyberCP:CyberPanel ispconfig:ISPConfig; do
    if [ -d "/usr/local/${p%%:*}" ]; then WHO=${p#*:}; fi
  done
  if [ -d /www/server/panel ]; then WHO=aaPanel; fi
  if [ -n "$WHO" ]; then WEB=none; return 0; fi
  L=$(listeners)
  if [ -z "$L" ]; then  # nothing found; double-check by process name in case ss could not tell
    if pgrep -x nginx >/dev/null 2>&1; then L=nginx; elif pgrep -x apache2 >/dev/null 2>&1; then L=apache2; fi
  fi
  case "$L" in
    "") WEB=caddy ;;
    nginx) WEB=nginx ;;
    apache2|httpd) WEB=apache ;;
    caddy)
      if command -v docker >/dev/null 2>&1 && $D ps -a --format '{{.Names}}' 2>/dev/null | grep -qx caddy; then
        WEB=caddy  # the Caddy this script started earlier
      else
        WEB=none; WHO="Caddy (installed on this server)"
      fi ;;
    *) WEB=none; WHO="the program using ports 80 and 443 ($L)" ;;
  esac
}

if [ -n "$WEB_SERVER" ]; then
  case "$WEB_SERVER" in
    caddy|nginx|apache|none) WEB=$WEB_SERVER ;;
    *) echo "WEB_SERVER must be nginx, apache, caddy or none."; exit 1 ;;
  esac
elif [ -s "$WEBFILE" ]; then
  WEB=$(cat "$WEBFILE")
else
  detect_web
fi
[ -n "$WHO" ] || WHO="your web server or control panel"
SVC=$WEB
[ "$WEB" = apache ] && SVC=apache2
case "$WEB" in
  caddy) say "HTTPS: nothing else uses ports 80 and 443 here, so Caddy will provide it." ;;
  nginx|apache) say "Found $SVC on this server: each chat address becomes a site of its own in $SVC. Your other sites stay as they are." ;;
  none) say "This server's websites are run by $WHO, so this script won't change its web server settings." ;;
esac

if ! command -v docker >/dev/null 2>&1; then
  say "Installing Docker (one time, about a minute)..."
  curl -fsSL https://get.docker.com | $SUDO sh
fi

if [ "$WEB" != none ] && command -v ufw >/dev/null 2>&1 && $SUDO ufw status 2>/dev/null | grep -q "Status: active"; then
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
echo "$WEB" | $SUDO tee "$WEBFILE" >/dev/null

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
  TARGETS=$DOMAIN
else
  if [ ! -s "$SITES" ]; then echo "No websites yet. Add one with:  sh deploy/server.sh chat.example.com"; exit 0; fi
  TARGETS=$(awk 'NF { print $1 }' "$SITES")
fi
for d in $TARGETS; do start_site "$d"; done

# ---- HTTPS with Caddy (an empty server)
caddy_all() {
  say "Starting HTTPS (Caddy) for every website on this server..."
  awk 'NF { printf "%s {\n\treverse_proxy localhost:%s\n}\n\n", $1, $2 }' "$SITES" | $SUDO tee "$CADDYFILE" >/dev/null
  $D rm -f caddy >/dev/null 2>&1 || true
  $D run -d --name caddy --restart unless-stopped --network host -v "$CADDYFILE:/etc/caddy/Caddyfile:ro" \
    -v caddy-data:/data -v caddy-config:/config caddy >/dev/null
}

# ---- HTTPS with the nginx or Apache that already runs the server's websites
conf_file() {  # $1 = address: the settings file for it
  if [ "$WEB" = apache ]; then
    echo "/etc/apache2/sites-available/$(name_of "$1").conf"
  elif grep -qs '^[^#]*include[^;]*conf\.d/\*\.conf' /etc/nginx/nginx.conf; then
    echo "/etc/nginx/conf.d/$(name_of "$1").conf"
  else
    echo "/etc/nginx/sites-enabled/$(name_of "$1").conf"
  fi
}
has_cert() { $SUDO test -f "/etc/letsencrypt/live/$1/fullchain.pem"; }
nginx_conf() {  # $1 = address, $2 = port, $3 = yes once the certificate exists
  V6=""
  if [ -f /proc/net/if_inet6 ]; then V6=yes; fi
  echo "# PacoChat for $1. Written by deploy/server.sh, which rewrites this file each time it runs."
  echo "server {"
  echo "    listen 80;"
  if [ -n "$V6" ]; then echo "    listen [::]:80;"; fi
  echo "    server_name $1;"
  echo "    location /.well-known/acme-challenge/ { root $ACME; }"
  if [ "$3" != yes ]; then
    echo "    location / { return 404; }"
    echo "}"
    return 0
  fi
  echo "    location / { return 301 https://\$host\$request_uri; }"
  echo "}"
  echo "server {"
  echo "    listen 443 ssl;"
  if [ -n "$V6" ]; then echo "    listen [::]:443 ssl;"; fi
  cat <<EOF
    server_name $1;
    ssl_certificate /etc/letsencrypt/live/$1/fullchain.pem;
    ssl_certificate_key /etc/letsencrypt/live/$1/privkey.pem;
    client_max_body_size 30m;
    location / {
        proxy_pass http://127.0.0.1:$2;
        proxy_http_version 1.1;
        proxy_set_header Host \$host;
        proxy_set_header X-Forwarded-For \$remote_addr;
        proxy_set_header X-Forwarded-Proto https;
        proxy_read_timeout 300s;
    }
}
EOF
}
apache_conf() {  # $1 = address, $2 = port, $3 = yes once the certificate exists
  cat <<EOF
# PacoChat for $1. Written by deploy/server.sh, which rewrites this file each time it runs.
<VirtualHost *:80>
    ServerName $1
    DocumentRoot $ACME
    <Directory $ACME>
        Options None
        AllowOverride None
        Require all granted
    </Directory>
EOF
  if [ "$3" != yes ]; then
    echo "</VirtualHost>"
    return 0
  fi
  cat <<EOF
    RewriteEngine On
    RewriteCond %{REQUEST_URI} !^/\.well-known/acme-challenge/
    RewriteRule ^ https://%{HTTP_HOST}%{REQUEST_URI} [R=301,L]
</VirtualHost>
<VirtualHost *:443>
    ServerName $1
    SSLEngine on
    SSLCertificateFile /etc/letsencrypt/live/$1/fullchain.pem
    SSLCertificateKeyFile /etc/letsencrypt/live/$1/privkey.pem
    ProxyPreserveHost On
    ProxyAddHeaders Off
    RequestHeader set X-Forwarded-For "expr=%{REMOTE_ADDR}"
    RequestHeader set X-Forwarded-Proto "https"
    ProxyPass / http://127.0.0.1:$2/ flushpackets=on timeout=300
    ProxyPassReverse / http://127.0.0.1:$2/
</VirtualHost>
EOF
}
web_test() { if [ "$WEB" = nginx ]; then $SUDO nginx -t; else $SUDO apache2ctl configtest; fi; }
web_reload() {
  if command -v systemctl >/dev/null 2>&1; then $SUDO systemctl reload "$SVC"
  elif [ "$WEB" = nginx ]; then $SUDO nginx -s reload
  else $SUDO apache2ctl graceful; fi
}
put_conf() {  # $1 = file; the new settings come on stdin. They are only kept if the web server accepts them.
  NEW=$(mktemp)
  cat > "$NEW"
  OLD=""
  if $SUDO test -f "$1"; then OLD=$(mktemp); $SUDO cat "$1" > "$OLD"; fi
  $SUDO cp "$NEW" "$1"
  $SUDO chmod 644 "$1"
  rm -f "$NEW"
  if [ "$WEB" = apache ]; then $SUDO a2ensite -q "$(basename "$1" .conf)" >/dev/null; fi
  if OUT=$(web_test 2>&1); then
    web_reload
    if [ -n "$OLD" ]; then rm -f "$OLD"; fi
    return 0
  fi
  if [ -n "$OLD" ]; then
    $SUDO cp "$OLD" "$1"
    rm -f "$OLD"
  else
    if [ "$WEB" = apache ]; then $SUDO a2dissite -q "$(basename "$1" .conf)" >/dev/null 2>&1 || true; fi
    $SUDO rm -f "$1"
  fi
  echo "$OUT"
  echo
  echo "$SVC did not accept the new settings, so they were taken out again and your websites are"
  echo "unchanged. The lines above say why."
  exit 1
}
get_cert() {  # $1 = address
  if ! command -v certbot >/dev/null 2>&1; then
    if ! command -v apt-get >/dev/null 2>&1; then
      echo "Please install certbot (https://certbot.eff.org), then run this command again."
      exit 1
    fi
    say "Installing certbot, for free HTTPS certificates from Let's Encrypt..."
    $SUDO apt-get update -qq
    $SUDO apt-get install -y -qq certbot >/dev/null
  fi
  say "Getting a free HTTPS certificate for $1 from Let's Encrypt..."
  if ! $SUDO certbot certonly --webroot -w "$ACME" -d "$1" --cert-name "$1" --non-interactive \
       --agree-tos --register-unsafely-without-email --keep-until-expiring \
       --deploy-hook "systemctl reload $SVC"; then
    echo
    echo "No certificate for $1 yet. Usually one of these:"
    echo "  - the DNS A record for $1 does not point at this server yet (check: getent hosts $1)"
    echo "  - port 80 is closed in your hosting provider's firewall"
    echo "Fix that, then run the same command again:  sh deploy/server.sh $1"
    exit 1
  fi
}
web_site() {  # $1 = address: adds it to nginx or Apache, with HTTPS
  P=$(port_of "$1")
  F=$(conf_file "$1")
  $SUDO mkdir -p "$ACME"
  if ! has_cert "$1"; then
    say "Adding $1 to $SVC, to get its certificate..."
    if [ "$WEB" = nginx ]; then nginx_conf "$1" "$P" no; else apache_conf "$1" "$P" no; fi | put_conf "$F"
    get_cert "$1"
  fi
  say "Adding $1 to $SVC with HTTPS ($F)..."
  if [ "$WEB" = nginx ]; then nginx_conf "$1" "$P" yes; else apache_conf "$1" "$P" yes; fi | put_conf "$F"
}

# ---- Another web server or a control panel: show what to add there
proxy_help() {
  say "PacoChat is running. To put it online, add each address below to $WHO"
  echo "as a (sub)domain with HTTPS (Let's Encrypt) that passes everything on (a reverse proxy) to the"
  echo "local address next to it:"
  while read -r d p; do
    if [ -n "$d" ]; then echo "  https://$d   ->   http://127.0.0.1:$p"; fi
  done < "$SITES"
  echo "The proxy should send the visitor's address (X-Forwarded-For) and X-Forwarded-Proto: https."
  echo "Then open https://<address>/admin and log in."
}

case "$WEB" in
  caddy) caddy_all ;;
  nginx|apache)
    if [ "$WEB" = apache ]; then $SUDO a2enmod -q proxy proxy_http headers ssl rewrite >/dev/null; fi
    for d in $TARGETS; do web_site "$d"; done ;;
  none) proxy_help; exit 0 ;;
esac

check() {  # $1 = address
  say "Checking https://$1 (the first certificate can take a minute)..."
  i=0
  until curl -fsS "https://$1/health" >/dev/null 2>&1; do
    i=$((i + 1))
    if [ "$i" -gt 24 ]; then
      echo "PacoChat is running, but https://$1 does not answer yet. Usually one of these:"
      echo "  - the DNS A record for $1 does not point at this server yet (check: getent hosts $1)"
      echo "  - ports 80 and 443 are closed in your hosting provider's firewall"
      if [ "$WEB" = caddy ]; then
        echo "Caddy keeps trying. Details:  $D logs caddy"
      else
        echo "Details:  ${SUDO:+$SUDO }tail -n 20 /var/log/$SVC/error.log"
      fi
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
  for d in $TARGETS; do check "$d" || true; done
  say "Done. Websites on this server:"
  list_sites
fi
