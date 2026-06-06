#!/bin/bash
# Deej device watchdog – restartet deej, wenn sich der Arduino-Port ändert

last_device=""
while true; do
    sleep 5

    if [ -L /dev/ttyDeej ] && [ -c /dev/ttyDeej ]; then
        current_device=$(readlink -f /dev/ttyDeej)

        if [ "$current_device" != "$last_device" ]; then
            if systemctl --user is-active deej.service >/dev/null 2>&1; then
                echo "[$(date '+%H:%M:%S')] Device changed ($last_device -> $current_device), restarting deej"
                systemctl --user restart deej.service
            else
                echo "[$(date '+%H:%M:%S')] Device $current_device found, starting deej"
                systemctl --user start deej.service
            fi
            last_device="$current_device"
        fi
    else
        if [ -n "$last_device" ]; then
            if systemctl --user is-active deej.service >/dev/null 2>&1; then
                echo "[$(date '+%H:%M:%S')] Device $last_device gone, stopping deej"
                systemctl --user stop deej.service
            fi
            last_device=""
        fi
    fi
done
