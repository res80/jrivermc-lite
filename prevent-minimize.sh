#!/usr/bin/env bash

set -Eeuo pipefail

window_title="JRiver Media Center ${JRIVER_RELEASE}"

find_window() {
    local candidate
    local window_name

    while IFS= read -r candidate; do
        if window_name=$(xprop -id "$candidate" _NET_WM_NAME 2>/dev/null) &&
            [[ "$window_name" == *"$window_title"* ]]; then
            printf '%s\n' "$candidate"
            return
        fi
    done < <(xprop -root _NET_CLIENT_LIST 2>/dev/null | grep -oE '0x[[:xdigit:]]+')
}

restore_window_state() {
    local window_id=$1
    local window_state=$2

    if [[ "$window_state" == *"_NET_WM_STATE_HIDDEN"* ]]; then
        xdotool windowactivate "$window_id"
    fi

    if [[ "$window_state" != *"_NET_WM_STATE_FULLSCREEN"* ]]; then
        wmctrl -ir "$window_id" -b add,fullscreen
    fi
}

while true; do
    window_id=
    while [[ -z "$window_id" ]]; do
        window_id=$(find_window)
        if [[ -z "$window_id" ]]; then
            sleep 1
        fi
    done

    wmctrl -ia "$window_id"
    wmctrl -ir "$window_id" -b add,fullscreen

    if window_state=$(xprop -id "$window_id" _NET_WM_STATE 2>/dev/null); then
        restore_window_state "$window_id" "$window_state"
    fi

    while IFS= read -r window_state; do
        restore_window_state "$window_id" "$window_state"
    done < <(xprop -spy -id "$window_id" _NET_WM_STATE 2>/dev/null)

    sleep 1
done
