#!/bin/bash

# Hyprland instance signature dynamisch ermitteln
sig=$(ls "$XDG_RUNTIME_DIR/hypr/" 2>/dev/null | head -1)
if [ -n "$sig" ]; then
    export HYPRLAND_INSTANCE_SIGNATURE="$sig"
fi

# Warten bis PipeWire und USB-Geräte vollständig initialisiert sind
sleep 30

# Loopback auf 1.0 setzen sobald er bereit ist (Hintergrund-Task)
(
    for i in $(seq 1 20); do
        sleep 1
        id=$(wpctl status 2>/dev/null | awk '/loopback_playback_fiio/{gsub(/\./,""); print $1+0; exit}')
        if [ -n "$id" ] && [ "$id" -gt 0 ] 2>/dev/null; then
            wpctl set-volume "$id" 1.0
            break
        fi
    done
) &

exec "$(dirname "$0")/deej"
