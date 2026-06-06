# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

A Linux setup for [deej](https://github.com/omriharel/deej) — a hardware audio mixer controlled via Arduino/ESP32 sliders, adapted for PipeWire on Arch Linux. The repo contains the config, a native PipeWire loopback config for dual-output, and systemd service.

## Build & Run

The deej binary lives at `deej-official/cmd` (prebuilt ELF). To rebuild from source:

```bash
cd deej-official
go build -o cmd ./...
```

Run the PipeWire monitor demo (standalone, no install needed):

```bash
go run pw_demo.go
```

## Install / Deploy

```bash
# Run from repo root — copies binary + config + services to ~/deej/
bash install.sh

# Restart PipeWire to activate the loopback
systemctl --user restart pipewire pipewire-pulse

# Start deej
systemctl --user start deej.service

# Check status / logs
systemctl --user status deej.service
journalctl --user -u deej.service -f
```

## Architecture

### Dual audio output (stable approach)

The dual-output is handled by a **native PipeWire loopback** configured in `~/.config/pipewire/pipewire.conf.d/10-loopback-fiio.conf` (installed from `10-loopback-fiio.conf`).

- Default sink = internal audio (Lautsprecher)
- Loopback reads the internal audio sink's monitor and plays it to the FiiO E10 (Kopfhörer) simultaneously
- PipeWire manages the loopback natively — survives sleep/wake and PipeWire restarts
- No watchdog or `pactl load-module` needed (those disappear on PipeWire restart)

### Volume control via deej

Deej maps sliders to PipeWire sessions:

| Slider | Config entry | What it controls |
|---|---|---|
| 0 | `"Fiio E10 Analoges Stereo [Out]"` | Loopback stream into FiiO = **Kopfhörer-Lautstärke** |
| 1 | `"Internes Audio Analoges Stereo [Out]"` | Internal audio sink = **Lautsprecher-Lautstärke** |
| 2 | Discord | Discord voice output |
| 3 | zen-bin + electron | Browser + Deezer |
| 4 | deej.current | Focused window |

Slider 0 and 1 are independent: slider 0 is a headphone-only trim, slider 1 is master for speakers (and what the loopback mirrors to headphones).

### Services

Only one service is needed now:

- **`deej.service`** — starts the deej binary, depends on `pipewire.service` and `pipewire-pulse.service`

The old `deej-dual-audio.service` and `deej-loopback.service` (pactl watchdog) are obsolete and should not be enabled.

### `pw_demo.go`

Standalone diagnostic tool. Runs `pw-dump --monitor` and prints all active `Stream/Output/Audio` nodes with their binary name, PID, and node serial. Useful for finding the correct process name to put in `config.yaml`.

## Key device IDs (this machine)

| Device | ALSA name |
|---|---|
| Internal audio | `alsa_output.pci-0000_00_1f.3.analog-stereo` |
| FiiO E10 USB DAC | `alsa_output.usb-FiiO_DigiHug_USB_Audio-01.analog-stereo` |

These are hardcoded in `10-loopback-fiio.conf`. If the hardware changes, update that file and reinstall.

## Troubleshooting

- **No sound on FiiO after restart**: Check `pactl list short modules | grep loopback` — if empty, run `systemctl --user restart pipewire` (native config should auto-reload).
- **Sink not found by deej**: Run `pw_demo.go` or `pactl list short sinks` to verify names match `config.yaml`. For hardware sinks check `wpctl status`.
- **Serial port permission denied**: Add user to `uucp` group: `sudo usermod -aG uucp kernic`.
- **Graph change spam in deej logs every 5 seconds**: Old watchdog service still running — `systemctl --user stop deej-loopback.service && systemctl --user disable deej-loopback.service`.
