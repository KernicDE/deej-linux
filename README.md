# deej-linux

A Linux **PipeWire** setup for the [deej](https://github.com/omriharel/deej) hardware audio mixer, featuring native loopback dual-output and an automatic device watchdog.

> This is not a fork of deej itself. It is a complete Linux configuration layer — config, installer, systemd services, and PipeWire loopback — built on top of the upstream deej project.

---

## Features

- **PipeWire-native loopback** for simultaneous output to speakers (internal audio) and headphones (FiiO E10)
- **5-channel mixer** (speakers, headphones, browser, Deezer, Discord)
- **Automatic device watchdog** — deej starts, stops, and restarts itself when the Arduino is unplugged, replugged, or changes USB ports
- **Stable serial port** via udev rule (`/dev/ttyDeej`) — independent of `ttyUSB0` / `ttyUSB1`
- **Hyprland integration** — slider 5 controls the currently focused window (`deej.current`)

---

## Requirements

- Arch Linux (or any PipeWire-based distro)
- Hyprland (for `deej.current` / focused-window slider)
- `pipewire`, `pipewire-pulse`, `wireplumber`
- Arduino / ESP32 with deej firmware (5 sliders)
- Go (only if rebuilding the binary from source)

---

## Installation

```bash
# 1. Clone the repo
git clone https://github.com/KernicDE/deej-linux.git
cd deej-linux

# 2. Run the installer
bash install.sh

# 3. Create the udev rule (needs sudo if not already present)
sudo tee /etc/udev/rules.d/99-deej.rules <<'EOF'
SUBSYSTEM=="tty", ATTRS{idVendor}=="0403", ATTRS{idProduct}=="6001", ATTRS{serial}=="A5069RR4", SYMLINK+="ttyDeej", MODE="0660", GROUP="uucp"
EOF
sudo udevadm control --reload-rules
sudo udevadm trigger

# 4. Restart PipeWire
systemctl --user restart pipewire pipewire-pulse

# 5. Start deej and the watchdog
systemctl --user start deej.service
systemctl --user start deej-watchdog.service

# Enable autostart (optional)
systemctl --user enable deej.service
systemctl --user enable deej-watchdog.service
```

---

## Slider Mapping

| Slider | Control | Description |
|---|---|---|
| 0 | Internal Audio | Speakers — master volume |
| 1 | FiiO E10 | Headphones — independent trim |
| 2 | zen-bin | Zen Browser |
| 3 | electron | Deezer |
| 4 | Discord | Discord voice |

Sliders 0 and 1 are **independent**: slider 0 is the master for speakers (and the signal the loopback mirrors to headphones). Slider 1 only adjusts the headphone loopback volume.

---

## Architecture

### Dual-Output via PipeWire Loopback

Instead of `pactl load-module` (which disappears on PipeWire restart), we use a **native PipeWire loopback** configured in `~/.config/pipewire/pipewire.conf.d/10-loopback-fiio.conf`:

- **Capture**: monitor of the internal audio sink
- **Playback**: FiiO E10 USB DAC
- PipeWire manages the loopback natively — survives sleep/wake and restarts

### Serial Port Stability

Arduino USB ports (`ttyUSB0`, `ttyUSB1`) are unstable. A udev rule binds the Arduino to a stable symlink `/dev/ttyDeej`. Deej only ever talks to `/dev/ttyDeej`.

### Watchdog

`deej-watchdog.service` checks every 5 seconds:

- Arduino present (`/dev/ttyDeej` valid) → start deej
- Arduino gone → stop deej
- Port changed (e.g. `ttyUSB0` → `ttyUSB1`) → automatically restart deej

This covers: USB reset, unplug/replug, sleep/wake, sporadic port jumps.

---

## Project Layout

```
.
├── deej-official/          # Upstream deej (Go source, fork of omriharel/deej)
├── deej-test               # Production binary (copied to ~/deej/deej by install.sh)
├── config.yaml             # Deej config (sliders, serial port, noise reduction)
├── deej-launch.sh          # Wrapper: Hyprland sig, PipeWire wait, loopback volume
├── deej-watchdog.sh        # Device monitor for automatic restarts
├── deej.service            # systemd unit for deej
├── deej-watchdog.service   # systemd unit for the watchdog
├── 10-loopback-fiio.conf   # PipeWire loopback config
├── install.sh              # One-shot installer
├── pw_demo.go              # PipeWire diagnostic tool (find node names)
└── AGENTS.md               # Technical details for AI coding agents
```

---

## Rebuilding the Binary

```bash
cd deej-official
go build -o ../deej-test ./...
```

---

## Troubleshooting

**Deej stops responding**
→ Check: `systemctl --user status deej.service` and `systemctl --user status deej-watchdog.service`
→ Most common cause: Arduino port changed. The watchdog should fix this automatically within 5 seconds.

**No sound on FiiO**
→ `systemctl --user restart pipewire pipewire-pulse`
→ The loopback is native and should rebuild itself automatically.

**Serial port permission denied**
→ `sudo usermod -aG uucp $USER` and re-login.

**Adding a new app (e.g. Spotify instead of Deezer)**
→ `go run pw_demo.go` shows all active audio nodes with process names. Add the name to `config.yaml`.

---

## Hardware

| Component | Details |
|---|---|
| Internal audio | `alsa_output.pci-0000_00_1f.3.analog-stereo` |
| FiiO E10 USB DAC | `alsa_output.usb-FiiO_DigiHug_USB_Audio-01.analog-stereo` |
| Arduino | FT232 (`0403:6001`, Serial `A5069RR4`) |

If hardware changes: update `10-loopback-fiio.conf` and the udev rule.

---

## License

Deej itself is under the MIT license by [Omri Harel](https://github.com/omriharel/deej). This Linux setup is an independent configuration repository.
