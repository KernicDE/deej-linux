# deej-linux

A Linux **PipeWire** setup for the [deej](https://github.com/omriharel/deej) hardware audio mixer, featuring native dual-output with per-device EQ and an automatic device watchdog.

> This is not a fork of deej itself. It is a complete Linux configuration layer — config, installer, systemd services, and PipeWire loopback — built on top of the upstream deej project.

---

## Features

- **PipeWire-native dual-output with per-device EQ**: Logitech Z4 speakers (music EQ) and DT 990 Pro on FiiO E10 (gaming EQ) play the same source simultaneously
- **5-channel mixer** (speakers, headphones, microphone, browser/Discord/Steam/Deezer, games)
- **Automatic device watchdog** — deej starts, stops, and restarts itself when the Arduino is unplugged, replugged, or changes USB ports
- **Stable serial port** via udev rule (`/dev/ttyDeej`) — independent of `ttyUSB0` / `ttyUSB1`

---

## Requirements

- Arch Linux (or any PipeWire-based distro)
- `pipewire`, `pipewire-pulse`, `wireplumber`
- Arduino / ESP32 with deej firmware (5 sliders)
- Go (only if rebuilding the binary from source)

---

## Installation

```bash
# 1. Clone the repo
git clone https://github.com/KernicDE/deej-linux.git
cd deej-linux

# 2. Run the installer (needs sudo for the udev rule)
bash install.sh

# 3. Restart PipeWire
systemctl --user restart pipewire pipewire-pulse

# 4. Start deej and the watchdog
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
| 2 | Antlion USB Microphone Mono | Microphone input gain |
| 3 | di-tui, zen, brave, Discord, steam, electron | Terminal player, browser, Discord, Steam, Deezer (Electron) |
| 4 | steamwebhelper, proton, wine64-preloader, wine, ... | Steam helpers, Proton, and most Windows/Proton games |

Sliders 0 and 1 are **independent**: slider 0 controls the speakers, slider 1 the headphones.

> **Notes:**
> - Most Proton/Windows games appear as `wine64-preloader` in PipeWire, so slider 4 covers them generically. Some games may need their specific name added to `config.yaml`.
> - Use `go run pw_demo.go` to look up process names for new apps/games.
> - On startup, deej waits **3 seconds** to let noisy potentiometer readings settle before applying the slider values.

---

## Architecture

### Dual-Output with EQ via PipeWire

Instead of `pactl load-module` (which disappears on PipeWire restart), two **native filter-chain sinks** plus a **loopback** live in `~/.config/pipewire/pipewire.conf.d/`:

- `30-z4-eq.conf`: `z4-eq-sink` (default sink, music EQ) outputs to the internal audio sink for the Logitech Z4
- `31-dt990pro-eq.conf`: `dt990-eq-sink` (gaming EQ) outputs to the FiiO E10 USB DAC for the DT 990 Pro
- `10-loopback-eq-split.conf`: loopback from the unprocessed `z4-eq-sink` signal to `dt990-eq-sink`

PipeWire manages everything natively — survives sleep/wake and restarts. `deej-launch.sh` sets `z4-eq-sink` as default sink on start.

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
├── deej-launch.sh          # Wrapper: PipeWire wait, default sink, loopback volume
├── deej-watchdog.sh        # Device monitor for automatic restarts
├── deej.service            # systemd unit for deej
├── deej-watchdog.service   # systemd unit for the watchdog
├── 10-loopback-eq-split.conf  # PipeWire loopback Z4-EQ -> DT990-EQ
├── 30-z4-eq.conf           # PipeWire filter-chain sink: Logitech Z4 EQ
├── 31-dt990pro-eq.conf     # PipeWire filter-chain sink: DT990Pro + FiiO E10 EQ
├── 99-deej.rules           # udev rule: /dev/ttyDeej + no USB autosuspend
├── docs/                   # Plans and specs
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
→ `wpctl status` must list `dt990-eq-sink` and `loopback_playback_fiio`.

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

If hardware changes: update the EQ configs (`30-z4-eq.conf`, `31-dt990pro-eq.conf`) and the udev rule.

---

## License

Deej itself is under the MIT license by [Omri Harel](https://github.com/omriharel/deej). This Linux setup is an independent configuration repository.
