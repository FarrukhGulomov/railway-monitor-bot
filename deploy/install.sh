#!/usr/bin/env bash
# Botni Ubuntu 24.04 VPS'ga o'rnatadi yoki yangilaydi (systemd xizmati).
#   sudo bash install.sh            — o'rnatish; qayta ishga tushirilsa — yangilash
#   sudo bash install.sh --token    — bot tokeni va admin ID ni qayta kiritish
set -euo pipefail

REPO="https://github.com/FarrukhGulomov/railway-monitor-bot.git"
APP=/opt/railway-bot
DATA=/var/lib/railway-bot
ENV_FILE=/etc/railway-bot.env
SVC=railway-bot
SITE="https://eticket.uzrailpass.uz/uz/home"

die() { echo "XATO: $*" >&2; exit 1; }

[ "$(id -u)" -eq 0 ] || die "sudo bilan ishga tushiring: sudo bash $0"
command -v apt-get >/dev/null || die "faqat Ubuntu/Debian qo'llab-quvvatlanadi"

echo "==> Paketlar"
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq
apt-get install -y -qq git curl ca-certificates python3 python3-venv tzdata >/dev/null

echo "==> Ulanish tekshiruvi"
curl -sS -m 20 -o /dev/null "$SITE" \
  || die "bu serverdan sayt ochilmayapti. IP O'zbekistonda bo'lgan boshqa server kerak."
curl -sS -m 20 -o /dev/null https://api.telegram.org \
  || die "bu serverdan Telegram API ochilmayapti."

if [ ! -f "$ENV_FILE" ] || [ "${1:-}" = "--token" ]; then
  read -rsp "Bot tokeni (yozganda ko'rinmaydi): " TOKEN </dev/tty; echo
  [[ "$TOKEN" =~ ^[0-9]+:[A-Za-z0-9_-]{30,}$ ]] || die "token formati noto'g'ri"
  # Token buyruq qatorida (ps) ko'rinmasligi uchun curl'ga stdin orqali beriladi
  printf 'url = "https://api.telegram.org/bot%s/getMe"\n' "$TOKEN" \
    | curl -sS -m 20 --config - | grep -q '"ok":true' || die "Telegram bu tokenni qabul qilmadi"
  read -rp "Admin Telegram ID (bir nechta bo'lsa vergul bilan): " ADMINS </dev/tty
  [[ "$ADMINS" =~ ^[0-9]+(,[0-9]+)*$ ]] || die "admin ID faqat raqam bo'lishi kerak"
  ( umask 077
    cat > "$ENV_FILE" <<ENV
BOT_TOKEN=$TOKEN
ADMIN_IDS=$ADMINS
CHECK_INTERVAL=60
DATA_DIR=$DATA
TZ=Asia/Tashkent
ENV
  )
  chmod 600 "$ENV_FILE"
fi

echo "==> Kod"
id railbot >/dev/null 2>&1 || useradd --system --home-dir "$DATA" --shell /usr/sbin/nologin railbot
install -d -o railbot -g railbot -m 750 "$DATA"
if [ -d "$APP/.git" ]; then
  git -C "$APP" fetch -q origin main
  git -C "$APP" reset -q --hard origin/main
else
  git clone -q --branch main "$REPO" "$APP"
fi
[ -x "$APP/.venv/bin/python" ] || python3 -m venv "$APP/.venv"
"$APP/.venv/bin/pip" install -q --disable-pip-version-check -r "$APP/requirements.txt"

echo "==> Xizmat"
cat > "/etc/systemd/system/$SVC.service" <<UNIT
[Unit]
Description=Railway Monitor Telegram bot
After=network-online.target
Wants=network-online.target

[Service]
User=railbot
WorkingDirectory=$DATA
EnvironmentFile=$ENV_FILE
ExecStart=$APP/.venv/bin/python $APP/bot.py
Restart=always
RestartSec=10
NoNewPrivileges=true
PrivateTmp=true
ProtectSystem=strict
ProtectHome=true
ReadWritePaths=$DATA

[Install]
WantedBy=multi-user.target
UNIT
systemctl daemon-reload
systemctl enable -q "$SVC"
systemctl restart "$SVC"
sleep 8
systemctl is-active -q "$SVC" || { journalctl -u "$SVC" -n 30 --no-pager; die "bot ishga tushmadi"; }

echo "TAYYOR. Telegram'da botga /start yozing."
echo "Loglar:     journalctl -u $SVC -f"
echo "To'xtatish: systemctl stop $SVC"
