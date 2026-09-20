# AGENTS.md

This file provides guidance to AI coding agents working with code in this repository.

## What this is

A Linux setup for [deej](https://github.com/omriharel/deej) — a hardware audio mixer controlled via Arduino/ESP32 sliders, adapted for PipeWire on Arch Linux. The repo contains the config, a native PipeWire loopback config for dual-output, systemd services, and a device watchdog.

## Project layout

| File / Dir | Purpose |
|---|---|
| `deej-official/` | Upstream deej Go source + prebuilt binaries |
| `deej-test` | **Current production binary** (copied to `~/deej/deej` by `install.sh`) |
| `cmd` | Alternative prebuilt binary in `deej-official/` (older) |
| `config.yaml` | Active deej configuration (slider mapping, serial port, noise reduction) |
| `deej-launch.sh` | Wrapper: sets Hyprland sig, waits for PipeWire, starts deej |
| `deej-watchdog.sh` | Monitors `/dev/ttyDeej` and restarts/stops deej on device changes |
| `deej.service` | systemd user unit that runs `deej-launch.sh` |
| `deej-watchdog.service` | systemd user unit that runs `deej-watchdog.sh` |
| `10-loopback-eq-split.conf` | Native PipeWire loopback config (Z4-EQ sink → DT990-EQ sink) |
| `30-z4-eq.conf` | PipeWire filter-chain sink: Logitech Z4 music EQ |
| `31-dt990pro-eq.conf` | PipeWire filter-chain sink: DT990Pro + FiiO E10 gaming EQ |
| `99-deej.rules` | udev rule: stable `/dev/ttyDeej` symlink + disables USB autosuspend |
| `install.sh` | One-shot installer: copies binaries, configs, services, enables units |

## Build & Run

The production binary is `deej-test` in the repo root. To rebuild from source:

```bash
cd deej-official
go build -o ../deej-test ./...
```

Run the PipeWire monitor demo (standalone, no install needed):

```bash
go run pw_demo.go
```

## Install / Deploy

```bash
# Run from repo root — copies binary + config + services + udev rule
bash install.sh

# If you prefer manual udev setup:
sudo cp 99-deej.rules /etc/udev/rules.d/99-deej.rules
sudo udevadm control --reload-rules
sudo udevadm trigger

# Restart PipeWire to activate the EQ sinks and loopback
systemctl --user restart pipewire pipewire-pulse

# Start deej + watchdog
systemctl --user start deej.service
systemctl --user start deej-watchdog.service

# Check status / logs
systemctl --user status deej.service
journalctl --user -u deej.service -f
journalctl --user -u deej-watchdog.service -f
```

## Architecture

### Dual audio output with per-device EQ (stable approach)

The dual-output is handled by **two native PipeWire filter-chain sinks** plus a **loopback**:

- `z4-eq-sink` is the default sink. Apps play here.
  - Applies a music-focused EQ for the **Logitech Z4** speakers.
  - Outputs to the internal audio sink (`alsa_output.pci-0000_00_1f.3.analog-stereo`).
- A loopback reads `z4-eq-sink`'s monitor (unprocessed signal) and feeds the `dt990-eq-sink`.
- `dt990-eq-sink` applies a gaming-focused EQ for the **DT990Pro 250 Ω** on the **FiiO E10**.
  - Outputs to the FiiO USB DAC sink (`alsa_output.usb-FiiO_DigiHug_USB_Audio-01.analog-stereo`).

Configs in `~/.config/pipewire/pipewire.conf.d/`:
- `30-z4-eq.conf` — Logitech Z4 EQ
- `31-dt990pro-eq.conf` — DT990Pro + FiiO E10 EQ
- `10-loopback-eq-split.conf` — loopback from Z4-EQ to DT990-EQ

This gives each device its own tone while both play the same source simultaneously.

### Volume control via deej

Deej maps sliders to PipeWire sessions:

| Slider | Config entry | What it controls |
|---|---|---|
| 0 | `"Internes Audio Analoges Stereo [Out]"` | Speaker volume (Z4 EQ output stream) |
| 1 | `"Fiio E10 Analoges Stereo"` | FiiO E10 headphone volume |
| 2 | `"Antlion USB Microphone Mono"` | Microphone input gain |
| 3 | `zen`, `brave`, `Discord`, `steam`, `electron` | Browsers, Discord, Steam, Deezer/Electron apps |
| 4 | `steamwebhelper`, `proton`, `wine64-preloader`, `wine`, ... | Steam helpers, Proton, and most Windows/Proton games |

> **Notes:**
> - deej matches on `application.process.binary`. Most Proton/Windows games appear as `wine64-preloader`; add other game-specific names as needed.
> - On startup, deej waits **3 seconds** before applying slider values. This lets noisy potentiometer readings settle and prevents volume jumps to phantom values.
> - `noise_reduction` is set to `high` to avoid OSD spam when a slider is near 0 %.

Slider 0 and 1 are independent: slider 0 controls speakers, slider 1 controls headphones.

### Serial port stability

The Arduino has an unstable USB port assignment (`ttyUSB0` / `ttyUSB1`). A **udev rule** binds it to a stable symlink `/dev/ttyDeej` based on the FTDI USB serial. Deej is configured to use `/dev/ttyDeej` instead of a raw `ttyUSB` path.

### Services

| Service | Purpose |
|---|---|
| `deej.service` | Starts `deej-launch.sh` (sets Hyprland sig, waits for PipeWire, sets default sink to `z4-eq-sink`, sets loopback volume, then runs deej). Depends on `pipewire.service` and `pipewire-pulse.service`. |
| `deej-watchdog.service` | Monitors `/dev/ttyDeej` every 5 s. Starts deej when the device appears, stops it when it disappears, restarts it when the port changes. |

**Obsolete services — must not be enabled:**
- `deej-dual-audio.service` (removed)

### `pw_demo.go`

Standalone diagnostic tool. Runs `pw-dump --monitor` and prints all active `Stream/Output/Audio` nodes with their binary name, PID, and node serial. Useful for finding the correct process name to put in `config.yaml`.

## Key device IDs (this machine)

| Device | ALSA name |
|---|---|
| Internal audio | `alsa_output.pci-0000_00_1f.3.analog-stereo` |
| FiiO E10 USB DAC | `alsa_output.usb-FiiO_DigiHug_USB_Audio-01.analog-stereo` |
| Arduino FT232 | `idVendor=0403`, `idProduct=6001`, `serial=A5069RR4` |

These are hardcoded in `10-loopback-fiio.conf` and the udev rule. If the hardware changes, update both files and reinstall.

## Troubleshooting

- **No sound on FiiO after restart**: Run `systemctl --user restart pipewire` to reload the native loopback + filter-chain config. Check `wpctl status` that `dt990-eq-sink` and `loopback_playback_fiio` exist.
- **Sink not found by deej**: Run `pw_demo.go` or `pactl list short sinks` to verify names match `config.yaml`. For hardware sinks check `wpctl status`.
- **Serial port permission denied**: Add user to `uucp` group: `sudo usermod -aG uucp $USER`.
- **Serial port keeps changing (ttyUSB0 / ttyUSB1)**: The udev rule in `/etc/udev/rules.d/99-deej.rules` creates `/dev/ttyDeej`. If the hardware changes, update both `99-deej.rules` and `AGENTS.md`, then reload with `sudo udevadm control --reload-rules && sudo udevadm trigger`.
- **Deej reacts with a delay after inactivity (>1 min)**: USB autosuspend puts the FTDI chip to sleep. The `99-deej.rules` now sets `ATTR{power/control}="on"` for the device. Re-plug the Arduino or run `sudo udevadm trigger` to apply.
- **Deej stops reacting after Arduino is unplugged / re-plugged**: The `deej-watchdog.service` should handle this automatically. Check its status with `systemctl --user status deej-watchdog.service`.
- **Graph change spam in deej logs every 5 seconds**: Old watchdog service still running — `systemctl --user stop deej-loopback.service && systemctl --user disable deej-loopback.service`.
