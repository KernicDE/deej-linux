#!/bin/bash

# Warten bis PipeWire bereit ist (max 60s statt blindem sleep 30)
timeout 60 bash -c 'until wpctl status &>/dev/null; do sleep 2; done'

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
