# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this repo is

A Linux configuration layer for [deej](https://github.com/omriharel/deej) — a hardware audio mixer controlled via Arduino/ESP32 sliders. This is **not a Go application to develop** — it is a collection of shell scripts, systemd units, a PipeWire config, and a udev rule that together make deej work reliably on Arch Linux with PipeWire + Hyprland. The Go binary (`deej-test`) is prebuilt from `deej-official/` and committed directly.

## Build

```bash
# Rebuild the binary from upstream source
cd deej-official
go build -o ../deej-test ./...

# Run the PipeWire diagnostic tool (find process names for config.yaml)
go run pw_demo.go
```

## Install / Deploy

```bash
# Full install: copies binary + config + scripts + services + udev rule
bash install.sh

# Then restart PipeWire and start services
systemctl --user restart pipewire pipewire-pulse
systemctl --user start deej.service
systemctl --user start deej-watchdog.service
```

`install.sh` installs to `~/deej/`. The service unit files contain hardcoded `/home/kernic/deej` paths that `install.sh` rewrites with `sed` at install time.

## Logs and status

```bash
systemctl --user status deej.service
systemctl --user status deej-watchdog.service
journalctl --user -u deej.service -f
journalctl --user -u deej-watchdog.service -f
```

## Architecture

See `AGENTS.md` for a detailed breakdown. The key design decisions:

- **PipeWire loopback** (`10-loopback-fiio.conf`) is installed to `~/.config/pipewire/pipewire.conf.d/` and managed natively by PipeWire — no `pactl load-module` or watchdog needed for the loopback itself.
- **Stable serial symlink** `/dev/ttyDeej` via udev rule in `99-deej.rules`. The Arduino's FTDI chip (VID `0403`, PID `6001`, serial `A5069RR4`) is matched by hardware identity, not port number.
- **Watchdog** (`deej-watchdog.sh`) polls `/dev/ttyDeej` every 5 seconds and calls `systemctl --user start/stop/restart deej.service` accordingly.
- **`deej-launch.sh`** resolves the Hyprland instance signature at startup, polls until PipeWire is ready, then sets the loopback volume to 1.0 and execs deej.
- **Startup behavior**: the deej binary waits 3 seconds after detecting the sliders before applying their values. This avoids volume jumps caused by noisy initial potentiometer reads.

## Hardware IDs (this machine)

| Device | Identifier |
|---|---|
| Internal audio sink | `alsa_output.pci-0000_00_1f.3.analog-stereo` |
| FiiO E10 USB DAC | `alsa_output.usb-FiiO_DigiHug_USB_Audio-01.analog-stereo` |
| Arduino FT232 | VID `0403`, PID `6001`, serial `A5069RR4` |

If hardware changes, update `10-loopback-fiio.conf`, `99-deej.rules`, and this file, then re-run `install.sh`.

## Obsolete services — must not be enabled

`deej-dual-audio.service` is removed. If it appears enabled on the system, `install.sh` disables and removes it.

The dual-output loopback is handled natively by PipeWire via `10-loopback-fiio.conf`; no extra systemd service is needed for it.
