#!/usr/bin/env bash
# List every window across all tmux sessions in a popup and jump to one.
# Bound in tmux.conf to prefix + w, in the same style as the agent list
# (agent-list.sh). The built-in tree is still on prefix + W.
#
# Usage:
#   window-list.sh popup CLIENT CURRENT   open the list in a popup on CLIENT
#   window-list.sh pick CLIENT CURRENT    run the list (inside the popup)
#   window-list.sh list                   print the list, for testing
#
# CLIENT is passed in because run-shell and display-popup commands do not
# know which terminal pressed the key; see agent-list.sh. CURRENT is the
# window the key was pressed in, as SESSION_ID:WINDOW_INDEX, and the
# cursor starts on it.
#
# Each line is SESSION_ID:WINDOW_INDEX and the text shown, separated by a
# tab. The text is the agent mark, the attached mark, session:window, the
# git branch of the active pane and the window name. The hidden target
# uses the session id and not the window id, because a window can be
# linked into several sessions and the jump should land in the one that
# was picked.

set -u

self="$(readlink -f "$0")"

# Sessions sort by name and windows by number. LC_ALL=C makes the sort
# case-sensitive like the tree on prefix + W, so a session whose name
# starts with a capital letter stays at the top.
#
# Marks match agent-list.sh and @agent_mark in tmux.conf; keep them in
# step. A window without an agent gets a blank mark.
#
# The attached mark is ◆ for a window that a terminal shows right now,
# ◇ for another window of an attached session, and blank when the session
# is detached. It is a diamond because circles already mean agent state.
list() {
    local red=$'\e[1;31m' amber=$'\e[33m' green=$'\e[1;32m' dim=$'\e[2m'
    local cyan=$'\e[36m' dimcyan=$'\e[2;36m' off=$'\e[0m'
    # A tab is IFS whitespace, so an empty field would collapse into its
    # neighbour. An unset state prints "none", and the window name, which
    # can be empty, comes last.
    tmux list-windows -a -F \
        '#{session_name}	#{window_index}	#{session_id}	#{?@agent_window_state,#{@agent_window_state},none}	#{?session_attached,#{?window_active,shown,attached},detached}	#{pane_current_path}	#{window_name}' |
        LC_ALL=C sort -t $'\t' -k1,1 -k2,2n |
        while IFS=$'\t' read -r session index id state attached path name; do
            case "$state" in
            needs) mark="${red}●${off}" ;;
            error) mark="${red}✗${off}" ;;
            working) mark="${amber}◐${off}" ;;
            done) mark="${green}✓${off}" ;;
            idle) mark="${dim}○${off}" ;;
            *) mark=' ' ;;
            esac
            case "$attached" in
            shown) view="${cyan}◆${off}" ;;
            attached) view="${dimcyan}◇${off}" ;;
            *) view=' ' ;;
            esac
            branch="$(git -C "$path" branch --show-current 2>/dev/null)"
            [ -n "$branch" ] || branch=-
            printf '%s\t%s %s %-32.32s %-24.24s %s\n' \
                "$id:$index" "$mark" "$view" \
                "$session:$index" "$branch" "$name"
        done
}

case "${1:-}" in
list)
    list
    ;;
popup)
    client="${2:?usage: window-list.sh popup CLIENT CURRENT}"
    current="${3:?usage: window-list.sh popup CLIENT CURRENT}"
    # Without fzf, fall back to the tree, so prefix + w always works.
    command -v fzf >/dev/null 2>&1 || {
        tmux choose-tree -Zw -O name -t "$current"
        exit 0
    }
    tmux display-popup -c "$client" -E -w 90% -h 85% -T ' Windows ' \
        "$(printf '%q pick %q %q' "$self" "$client" "$current")"
    ;;
pick)
    client="${2:?usage: window-list.sh pick CLIENT CURRENT}"
    current="${3:?usage: window-list.sh pick CLIENT CURRENT}"
    lines="$(list)"
    position="$(printf '%s\n' "$lines" |
        awk -F '\t' -v cur="$current" '$1 == cur { print NR; exit }')"
    # Enter jumps with become(...), not by parsing fzf's output; see
    # agent-list.sh for why. The preview shows the window's active pane.
    # Its $(...) drops the blank rows below a shell prompt, which would
    # otherwise fill the preview. It stays in single quotes because fzf
    # runs it and sets $FZF_PREVIEW_LINES.
    # Alt-v toggles the preview, after the v that does so in choose-tree.
    # Plain v would filter, and Windows Terminal takes Ctrl-v to paste.
    # shellcheck disable=SC2016
    printf '%s\n' "$lines" | fzf --ansi --no-sort --layout reverse \
        --delimiter $'\t' --with-nth 2 \
        --header 'type to filter   enter: go to window   alt-v: toggle preview   esc: cancel' \
        --preview 'printf "%s\n" "$(tmux capture-pane -ep -t {1})" | tail -n "$FZF_PREVIEW_LINES"' \
        --preview-window 'down,60%' \
        --bind 'alt-v:toggle-preview' \
        --bind "load:pos(${position:-1})" \
        --bind "enter:become(tmux switch-client -c $(printf '%q' "$client") -t {1})"
    exit 0
    ;;
*)
    echo "usage: window-list.sh popup|pick CLIENT CURRENT | list" >&2
    exit 2
    ;;
esac
