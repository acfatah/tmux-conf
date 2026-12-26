#!/usr/bin/env bash
# List every window, or every session, in a popup, and jump to one or
# kill it. Bound in tmux.conf to prefix + w (windows) and prefix + s
# (sessions), in the same style as the agent list (agent-list.sh). The
# built-in lists are still on prefix + W and prefix + S.
#
# Usage:
#   window-list.sh popup CLIENT CURRENT [KIND]
#                                       open the list in a popup on CLIENT
#   window-list.sh pick CLIENT CURRENT [KIND]
#                                       run the list (inside the popup)
#   window-list.sh kill CLIENT TARGET [KIND]
#                                       ask, then kill TARGET (Alt-x in pick)
#   window-list.sh list [KIND]          print the list, for testing
#
# KIND is windows (the default) or sessions.
#
# CLIENT is passed in because run-shell and display-popup commands do not
# know which terminal pressed the key; see agent-list.sh. CURRENT is
# where the key was pressed, as SESSION_ID:WINDOW_INDEX for windows or
# SESSION_ID: for sessions, and the cursor starts on that row.
#
# Each line is a tmux target in the same form as CURRENT and the text
# shown, separated by a tab. A window target uses the session id and not
# the window id, because a window can be linked into several sessions and
# the jump should land in the one that was picked. A session target ends
# in a colon, which means the session's current window.

set -u

self="$(readlink -f "$0")"

red=$'\e[1;31m' amber=$'\e[33m' green=$'\e[1;32m' dim=$'\e[2m'
cyan=$'\e[36m' dimcyan=$'\e[2;36m' off=$'\e[0m'

# Set $mark for the most urgent state in STATES, one state or several
# separated by spaces. Marks match agent-list.sh and @agent_mark in
# tmux.conf; keep them in step. Without an agent the mark is blank.
set_mark() {
    case "$1" in
    *needs*) mark="${red}●${off}" ;;
    *error*) mark="${red}✗${off}" ;;
    *working*) mark="${amber}◐${off}" ;;
    *done*) mark="${green}✓${off}" ;;
    *idle*) mark="${dim}○${off}" ;;
    *) mark=' ' ;;
    esac
}

# Both lists sort sessions by name. LC_ALL=C makes the sort
# case-sensitive like the tree on prefix + W, so a session whose name
# starts with a capital letter stays at the top.
#
# A tab is IFS whitespace, so an empty field would collapse into its
# neighbour. No field that can be empty is printed bare, except the
# window name, which comes last.

# One row per window: agent mark, attached mark, session:window, the git
# branch of the active pane, and the window name.
#
# The attached mark is ◆ for a window that a terminal shows right now,
# ◇ for another window of an attached session, and blank when the session
# is detached. It is a diamond because circles already mean agent state.
list_windows() {
    tmux list-windows -a -F \
        '#{session_name}	#{window_index}	#{session_id}	#{?@agent_window_state,#{@agent_window_state},none}	#{?session_attached,#{?window_active,shown,attached},detached}	#{pane_current_path}	#{window_name}' |
        LC_ALL=C sort -t $'\t' -k1,1 -k2,2n |
        while IFS=$'\t' read -r session index id state attached path name; do
            set_mark "$state"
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

# One row per session: the most urgent agent mark of its windows, ◆ when
# it is attached, its name, the number of windows, when it was last
# attached, and the name of its current window. #{W:...} repeats its
# text for each window of the session, which collects their states.
list_sessions() {
    tmux list-sessions -F \
        '#{session_name}	#{session_id}	states: #{W:#{@agent_window_state} }	#{?session_attached,attached,detached}	#{session_windows}	#{?session_last_attached,#{t/p:session_last_attached},-}	#{window_name}' |
        LC_ALL=C sort -t $'\t' -k1,1 |
        while IFS=$'\t' read -r session id states attached count time name; do
            set_mark "$states"
            view=' '
            [ "$attached" = attached ] && view="${cyan}◆${off}"
            noun=windows
            [ "$count" = 1 ] && noun=window
            printf '%s\t%s %s %-32.32s %3s %-8s %-6s %s\n' \
                "$id:" "$mark" "$view" \
                "$session" "$count" "$noun" "$time" "$name"
        done
}

# Read one key from the terminal into $key, waiting at most SECONDS when
# given. An arrow or Alt key sends several bytes, so the rest is read
# and dropped; otherwise fzf would get it as filter text.
read_key() {
    local rest
    key=
    {
        IFS= read -rsn1 ${1:+-t "$1"} key
        while IFS= read -rsn1 -t 0.05 rest; do :; done
    } </dev/tty
}

# Show MESSAGE until a key is pressed, or for 3 seconds, then end. The
# list redraws over the screen as soon as the script exits.
stop_with() {
    printf '\n%s\n' "$1"
    read_key 3
    exit 0
}

# Print the id and label of the row whose hidden field is TARGET, and the
# number of sessions it is in, separated by tabs. Prints nothing when it
# is gone. This compares strings instead of asking tmux to resolve the
# target, because tmux may fall back to another window or session.
find_target() {
    if [ "$kind" = sessions ]; then
        tmux list-sessions -F '#{session_id}:	#{session_id}	1	#{session_name}'
    else
        tmux list-windows -a -F \
            '#{session_id}:#{window_index}	#{window_id}	#{window_linked_sessions}	#{session_name}:#{window_index}'
    fi | target="$1" awk -F '\t' '$1 == ENVIRON["target"]' | cut -f 2-
}

# Print the ids of the sessions that remain once ID is killed, the most
# recently attached first. A session ends with its last window, so
# killing a window leaves only the sessions that have another one.
survivors() {
    tmux list-windows -a -F \
        '#{?session_last_attached,#{session_last_attached},0}	#{session_id}	#{window_id}' |
        awk -F '\t' -v id="$1" '$2 != id && $3 != id && !seen[$2]++' |
        sort -t $'\t' -k1,1nr | cut -f 2
}

# Check KIND and set what differs between the two lists.
set_kind() {
    kind="${1:-windows}"
    case "$kind" in
    windows) title=' Windows ' noun=window tree=(-Zw -O name) ;;
    sessions) title=' Sessions ' noun=session tree=(-Zs) ;;
    *)
        echo "window-list.sh: unknown list '$kind'" >&2
        exit 2
        ;;
    esac
}

case "${1:-}" in
list)
    set_kind "${2:-}"
    "list_$kind"
    ;;
popup)
    client="${2:?usage: window-list.sh popup CLIENT CURRENT}"
    current="${3:?usage: window-list.sh popup CLIENT CURRENT}"
    set_kind "${4:-}"
    # Without fzf, fall back to the built-in list, so the key always works.
    command -v fzf >/dev/null 2>&1 || {
        tmux choose-tree "${tree[@]}" -t "$current"
        exit 0
    }
    tmux display-popup -c "$client" -E -w 90% -h 85% -T "$title" \
        "$(printf '%q pick %q %q %q' "$self" "$client" "$current" "$kind")"
    ;;
pick)
    client="${2:?usage: window-list.sh pick CLIENT CURRENT}"
    current="${3:?usage: window-list.sh pick CLIENT CURRENT}"
    set_kind "${4:-}"
    lines="$("list_$kind")"
    position="$(printf '%s\n' "$lines" |
        awk -F '\t' -v cur="$current" '$1 == cur { print NR; exit }')"
    # Enter jumps with become(...), not by parsing fzf's output; see
    # agent-list.sh for why. The preview shows the active pane of the
    # window, or of the session's current window. Its $(...) drops the
    # blank rows below a shell prompt, which would otherwise fill the
    # preview. It stays in single quotes because fzf runs it and sets
    # $FZF_PREVIEW_LINES.
    # Alt-v toggles the preview, after the v that does so in choose-tree.
    # Plain v would filter, and Windows Terminal takes Ctrl-v to paste.
    # Alt-x kills the row after a prompt, then reloads the list. load fires
    # again after each reload, so it is unbound once the cursor is on the
    # starting row; otherwise every kill would move it back there.
    # reload-sync keeps the old rows until the new ones are ready, which
    # keeps the cursor near the killed row.
    # The preview border matches popup-border-style in tmux.conf.
    # shellcheck disable=SC2016
    printf '%s\n' "$lines" | fzf --ansi --no-sort --layout reverse \
        --delimiter $'\t' --with-nth 2 \
        --header "type to filter   enter: go to $noun   alt-x: kill $noun   alt-v: toggle preview   esc: cancel" \
        --preview 'printf "%s\n" "$(tmux capture-pane -ep -t {1})" | tail -n "$FZF_PREVIEW_LINES"' \
        --preview-window 'down,60%' \
        --color 'preview-border:#22d3ee' \
        --bind 'alt-v:toggle-preview' \
        --bind "load:pos(${position:-1})+unbind(load)" \
        --bind "alt-x:execute($(printf '%q kill %q {1} %q' "$self" "$client" "$kind"))+reload-sync($(printf '%q list %q' "$self" "$kind"))" \
        --bind "enter:become(tmux switch-client -c $(printf '%q' "$client") -t {1})"
    exit 0
    ;;
kill)
    client="${2:?usage: window-list.sh kill CLIENT TARGET}"
    # fzf passes an empty target when the filter matches nothing.
    target="${3:-}"
    set_kind "${4:-}"
    [ -n "$target" ] || exit 0
    # Clear first: earlier prompts are still on this screen, below fzf's.
    printf '\e[H\e[2J'
    # Ask about, and kill, the tmux id. The row holds a window index,
    # which can belong to another window by the time y is pressed.
    IFS=$'\t' read -r id linked name < <(find_target "$target")
    [ -n "${id:-}" ] || stop_with "This $noun is already gone."
    note=
    [ "$linked" -gt 1 ] && note=", linked into $linked sessions"
    printf 'Kill %s %s%s? (y/n) ' "$noun" "$name" "$note"
    read_key
    [ "$key" = y ] || exit 0

    # Check again, so that the terminal is not moved for nothing.
    if [ "$kind" = sessions ]; then
        tmux list-sessions -F '#{session_id}'
    else
        tmux list-windows -a -F '#{window_id}'
    fi | grep -Fxq -- "$id" || stop_with "This $noun is already gone."

    # tmux exits with its last session.
    remaining="$(survivors "$id")"
    [ -n "$remaining" ] ||
        stop_with "Not killed: this is the last session, and tmux would exit."

    # A terminal whose session is killed is detached, so first move the
    # one that pressed the key. Others attached to it do detach.
    current="$(tmux list-clients -F '#{client_name}	#{session_id}' |
        client="$client" awk -F '\t' '$1 == ENVIRON["client"] { print $2 }')"
    if [ -n "$current" ] && ! grep -Fxq -- "$current" <<<"$remaining"; then
        error="$(tmux switch-client -c "$client" -t "${remaining%%$'\n'*}:" 2>&1)" ||
            stop_with "Not killed: $error"
    fi
    error="$(tmux "kill-$noun" -t "$id" 2>&1)" || stop_with "Not killed: $error"
    exit 0
    ;;
*)
    echo "usage: window-list.sh popup|pick CLIENT CURRENT [KIND] | kill CLIENT TARGET [KIND] | list [KIND]" >&2
    exit 2
    ;;
esac
