#!/bin/bash
set -e

DEEJ_DIR="$HOME/deej"
mkdir -p "$DEEJ_DIR"

# --- Binary + Config + Scripts ---
cp deej-test "$DEEJ_DIR/deej"
cp config.yaml "$DEEJ_DIR/config.yaml"
cp deej-launch.sh "$DEEJ_DIR/deej-launch.sh"
cp deej-watchdog.sh "$DEEJ_DIR/deej-watchdog.sh"
chmod +x "$DEEJ_DIR/deej" "$DEEJ_DIR/deej-launch.sh" "$DEEJ_DIR/deej-watchdog.sh"

echo "Deej installiert nach $DEEJ_DIR"

# --- udev Rule (braucht sudo) ---
if command -v sudo &>/dev/null; then
    sudo cp 99-deej.rules /etc/udev/rules.d/99-deej.rules
    sudo udevadm control --reload-rules
    sudo udevadm trigger
    echo "udev-Rule installiert und neu geladen"
else
    echo "HINWEIS: sudo nicht verfuegbar. udev-Rule manuell installieren:"
    echo "  sudo cp 99-deej.rules /etc/udev/rules.d/99-deej.rules"
    echo "  sudo udevadm control --reload-rules && sudo udevadm trigger"
fi

# --- PipeWire nativer Loopback + EQ Sinks ---
PIPEWIRE_CONF_DIR="$HOME/.config/pipewire/pipewire.conf.d"
mkdir -p "$PIPEWIRE_CONF_DIR"
cp 10-loopback-eq-split.conf "$PIPEWIRE_CONF_DIR/10-loopback-eq-split.conf"
cp 30-z4-eq.conf "$PIPEWIRE_CONF_DIR/30-z4-eq.conf"
cp 31-dt990pro-eq.conf "$PIPEWIRE_CONF_DIR/31-dt990pro-eq.conf"
rm -f "$PIPEWIRE_CONF_DIR/10-loopback-fiio.conf"
echo "PipeWire Loopback- + EQ-Configs installiert nach $PIPEWIRE_CONF_DIR"

# --- Systemd Services ---
mkdir -p "$HOME/.config/systemd/user"
cp deej.service "$HOME/.config/systemd/user/"
cp deej-watchdog.service "$HOME/.config/systemd/user/"

# Pfade im Service an $DEEJ_DIR anpassen
sed -i "s|/home/kernic/deej|$DEEJ_DIR|g" "$HOME/.config/systemd/user/deej.service"
sed -i "s|/home/kernic/deej|$DEEJ_DIR|g" "$HOME/.config/systemd/user/deej-watchdog.service"

# --- Alte / obsolete Services aufräumen ---
echo "Räume alte Services auf..."
systemctl --user stop deej-loopback.service 2>/dev/null || true
systemctl --user disable deej-loopback.service 2>/dev/null || true
rm -f "$HOME/.config/systemd/user/deej-loopback.service"
rm -f "$HOME/.config/systemd/user/deej-dual-audio.service"
rm -f "$DEEJ_DIR/loopback-watchdog.sh"
rm -f "$DEEJ_DIR/deej-dual-audio.sh"

systemctl --user daemon-reload

# --- Neue Services enablen ---
systemctl --user enable deej.service
systemctl --user enable deej-watchdog.service

echo ""
echo "Installation abgeschlossen!"
echo ""
echo "Nächste Schritte:"
echo "  1. PipeWire neu starten:  systemctl --user restart pipewire pipewire-pulse"
echo "  2. Deej starten:           systemctl --user start deej.service"
echo "  3. Watchdog starten:       systemctl --user start deej-watchdog.service"
echo ""
echo "  Logs:  journalctl --user -u deej.service -f"
echo "         journalctl --user -u deej-watchdog.service -f"
echo ""
echo "HINWEIS: Der udev-Rule in /etc/udev/rules.d/99-deej.rules"
echo "         muss manuell gepflegt werden (braucht sudo)."
echo "         Siehe AGENTS.md fuer Details."
echo ""
echo "Oder logout/login fuer Autostart."
