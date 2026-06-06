# deej-linux

Deej-Hardware-Audio-Mixer für Linux mit **PipeWire**, nativem Loopback-Dual-Output und automatischem Geräte-Watchdog.

> Dies ist kein Fork von deej selbst, sondern ein komplettes Linux-Setup inkl. Config, Installer, systemd-Services und PipeWire-Loopback – gebaut auf [omriharel/deej](https://github.com/omriharel/deej).

---

## Features

- **PipeWire-native Loopback** für gleichzeitige Ausgabe auf Lautsprecher (Internes Audio) und Kopfhörer (FiiO E10)
- **5-Kanal-Mixer** (Lautsprecher, Kopfhörer, Browser, Deezer, Discord)
- **Automatischer Geräte-Watchdog** – Deej startet, stoppt und restartet sich selbst, wenn der Arduino abgezogen, umgesteckt oder der USB-Port wechselt
- **Stabiler Serial-Port** via udev-Rule (`/dev/ttyDeej`) – unabhängig von `ttyUSB0`/`ttyUSB1`
- **Hyprland-Integration** – Slider 5 steuert das aktive Fenster (`deej.current`)

---

## Voraussetzungen

- Arch Linux (oder PipeWire-Distro)
- Hyprland (für `deej.current` / Focused-Window-Slider)
- `pipewire`, `pipewire-pulse`, `wireplumber`
- Arduino/ESP32 mit deej-Firmware (5 Slider)
- Go (nur zum Rebuild vom Binary)

---

## Installation

```bash
# 1. Repo klonen
git clone https://github.com/KernicDE/deej-linux.git
cd deej-linux

# 2. Installer ausführen
bash install.sh

# 3. udev-Rule anlegen (braucht sudo, falls noch nicht vorhanden)
sudo tee /etc/udev/rules.d/99-deej.rules <<'EOF'
SUBSYSTEM=="tty", ATTRS{idVendor}=="0403", ATTRS{idProduct}=="6001", ATTRS{serial}=="A5069RR4", SYMLINK+="ttyDeej", MODE="0660", GROUP="uucp"
EOF
sudo udevadm control --reload-rules
sudo udevadm trigger

# 4. PipeWire neustarten
systemctl --user restart pipewire pipewire-pulse

# 5. Deej + Watchdog starten
systemctl --user start deej.service
systemctl --user start deej-watchdog.service

# Autostart enablen (optional)
systemctl --user enable deej.service
systemctl --user enable deej-watchdog.service
```

---

## Slider-Zuordnung

| Slider | Steuerung | Beschreibung |
|---|---|---|
| 0 | Internes Audio | Lautsprecher – Master-Volume |
| 1 | FiiO E10 | Kopfhörer – unabhängiger Trim |
| 2 | zen-bin | Zen Browser |
| 3 | electron | Deezer |
| 4 | Discord | Discord Voice |

Slider 0 und 1 sind **unabhängig**: Slider 0 ist der Master für Lautsprecher (und damit auch das Signal, das der Loopback auf den Kopfhörer spiegelt). Slider 1 regelt nur die Lautstärke des Kopfhörer-Loopbacks.

---

## Architektur

### Dual-Output via PipeWire Loopback

Statt `pactl load-module` (was nach PipeWire-Restart verschwindet) nutzen wir einen **nativen PipeWire-Loopback** in `~/.config/pipewire/pipewire.conf.d/10-loopback-fiio.conf`:

- **Capture**: Monitor vom internen Audio-Sink
- **Playback**: FiiO E10 USB DAC
- PipeWire verwaltet den Loopback nativ – überlebt Sleep/Wake und Restarts

### Serial-Port-Stabilität

Arduino-USB-Ports (`ttyUSB0`, `ttyUSB1`) sind instabil. Ein udev-Rule bindet den Arduino an einen festen Symlink `/dev/ttyDeej`. Deej spricht nur noch `/dev/ttyDeej` an.

### Watchdog

`deej-watchdog.service` prüft alle 5 Sekunden:

- Arduino da (`/dev/ttyDeej` gültig) → Deej starten
- Arduino weg → Deej stoppen
- Port gewechselt (z. B. `ttyUSB0` → `ttyUSB1`) → Deej automatisch neu starten

Das deckt ab: USB-Reset, Umstecken, Sleep/Wake, sporadische Port-Sprünge.

---

## Projektstruktur

```
.
├── deej-official/          # Upstream deej (Go-Source, fork von omriharel/deej)
├── deej-test               # Produktions-Binary (wird nach ~/deej/deej kopiert)
├── config.yaml             # Deej-Konfig (Slider, Serial-Port, Noise-Reduction)
├── deej-launch.sh          # Wrapper: Hyprland-Sig, PipeWire-Wait, Loopback-Volume
├── deej-watchdog.sh        # Geräte-Monitor für automatische Restarts
├── deej.service            # systemd-Unit für deej
├── deej-watchdog.service   # systemd-Unit für den Watchdog
├── 10-loopback-fiio.conf   # PipeWire Loopback-Konfig
├── install.sh              # One-Shot-Installer
├── pw_demo.go              # PipeWire-Diagnose-Tool (Node-Namen finden)
└── AGENTS.md               # Technische Details für AI-Coding-Agenten
```

---

## Rebuild vom Binary

```bash
cd deej-official
go build -o ../deej-test ./...
```

---

## Troubleshooting

**Deej reagiert nicht mehr**
→ Prüfen: `systemctl --user status deej.service` und `systemctl --user status deej-watchdog.service`
→ Meistens: Arduino-Port hat gewechselt. Der Watchdog sollte das in < 5 Sekunden selbst fixen.

**Kein Sound auf FiiO**
→ `systemctl --user restart pipewire pipewire-pulse`
→ Loopback läuft nativ, sollte sich selbst wieder aufbauen.

**Serial-Port Permission denied**
→ `sudo usermod -aG uucp $USER` und Re-Login.

**Neue App finden (z. B. Spotify statt Deezer)**
→ `go run pw_demo.go` zeigt alle aktiven Audio-Nodes mit Prozessnamen. Den Namen in `config.yaml` eintragen.

---

## Hardware

| Komponente | Details |
|---|---|
| Internes Audio | `alsa_output.pci-0000_00_1f.3.analog-stereo` |
| FiiO E10 USB DAC | `alsa_output.usb-FiiO_DigiHug_USB_Audio-01.analog-stereo` |
| Arduino | FT232 (`0403:6001`, Serial `A5069RR4`) |

Bei Hardware-Wechsel: `10-loopback-fiio.conf` und udev-Rule anpassen.

---

## Lizenz

Deej selbst steht unter der MIT-Lizenz von [Omri Harel](https://github.com/omriharel/deej). Dieses Linux-Setup ist ein unabhängiges Konfigurations-Repository.
