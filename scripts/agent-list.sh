#!/usr/bin/env bash
# List every Claude Code agent across all tmux sessions and jump to one.
# Bound in tmux.conf to prefix + A (popup list) and prefix + N (next
# agent that needs you). Reads the pane option @agent_state that
# agent-state.sh records from Claude Code hooks.
#
# Usage:
#   agent-list.sh popup CLIENT          open the list in a popup on CLIENT
#   agent-list.sh pick CLIENT           run the list (inside the popup)
#   agent-list.sh next CLIENT PANE_ID   jump to the next agent after
#                                       PANE_ID that needs you
#   agent-list.sh copy SESSION_ID       copy "claude --resume SESSION_ID"
#                                       to the clipboard (Ctrl-y in pick)
#   agent-list.sh list                  print the list, for testing
#
# Why CLIENT is passed in: run-shell and display-popup commands do not
# know which terminal pressed the key. With one session attached in
# several terminals, switch-client without -c could move the wrong one.
# tmux.conf passes #{client_name}, which run-shell expands at key press.
#
# The list holds every pane that runs claude or has a state, most urgent
# first (needs you, error, working, done, idle, no state yet), then by
# session:window.pane. Each line is the pane id, the full Claude session
# id, and the text shown, separated by tabs. The text is a state mark,
# the target, the git branch, the first 8 characters of the session id
# and Claude's task title. fzf shows only the text (--with-nth 3) and
# keeps the two ids for the preview, the jump and Ctrl-y.

set -u

self="$(readlink -f "$0")"

# Marks match the window list in tmux.conf (● needs you, ✗ error,
# ◐ working, ✓ done), plus ○ for idle and · for a pane whose agent
# started before the hooks existed. Keep them in step with @agent_mark.
list() {
    local red=$'\e[1;31m' amber=$'\e[33m' green=$'\e[1;32m' dim=$'\e[2m' off=$'\e[0m'
    # A tab is IFS whitespace, so an empty field would collapse into its
    # neighbour and shift every later field. A pane without a state
    # therefore prints "none", and the title, the only other field that
    # can be empty, comes last. (A control character such as the unit
    # separator does not work: tmux prints it as the text \037.)
    tmux list-panes -a -F \
        '#{pane_id}	#{pane_current_command}	#{?@agent_state,#{@agent_state},none}	#{?@agent_session,#{@agent_session},none}	#{pane_pid}	#{session_name}:#{window_index}.#{pane_index}	#{pane_current_path}	#{pane_title}' |
        while IFS=$'\t' read -r id cmd state session pid target path title; do
            [ "$state" = none ] && state=
            [ "$session" = none ] && session="$(session_from_pid "$pid")"
            [ -n "$session" ] || session=-
            [ "$cmd" = claude ] || [ -n "$state" ] || continue
            case "$state" in
            needs) rank=6 mark="${red}●${off}" ;;
            error) rank=5 mark="${red}✗${off}" ;;
            working) rank=4 mark="${amber}◐${off}" ;;
            done) rank=3 mark="${green}✓${off}" ;;
            idle) rank=2 mark="${dim}○${off}" ;;
            *) rank=1 mark="${dim}·${off}" ;;
            esac
            branch="$(git -C "$path" branch --show-current 2>/dev/null)"
            [ -n "$branch" ] || branch=-
            # Claude Code starts its pane title with a status glyph;
            # drop it, as automatic-rename-format does.
            [ "$cmd" = claude ] && title="${title#* }"
            printf '%s\t%s\t%s\t%s\t%s %-28.28s %-24.24s %-8.8s %s\n' \
                "$rank" "$target" "$id" "$session" \
                "$mark" "$target" "$branch" "$session" "$title"
        done |
        sort -t $'\t' -k1,1nr -k2,2 |
        cut -f 3-
}

# The session id of the claude process in a pane, for agents that
# started before agent-state.sh recorded @agent_session. Claude Code
# writes ~/.claude/sessions/<pid>.json with a sessionId for each running
# process. That file is not a documented interface, so this is only the
# fallback; the hook value wins whenever it is set. PANE_PID is the
# pane's shell, so look for a claude child first, then the pane process
# itself for a pane started as "claude" directly. Prints nothing when
# there is no file, as for "claude agents", which has no session.
session_from_pid() {
    local pid file
    pid="$(pgrep -P "$1" -x claude | head -n 1)"
    [ -n "$pid" ] || pid="$1"
    file="$HOME/.claude/sessions/$pid.json"
    [ -f "$file" ] || return 0
    jq -r '.sessionId // empty' "$file" 2>/dev/null
}

message() {
    tmux display-message -c "$1" "$2"
}

case "${1:-}" in
list)
    list
    ;;
copy)
    session="${2:-}"
    # "-" is the placeholder for a pane without a session id.
    case "$session" in "" | -) exit 1 ;; esac
    printf 'claude --resume %s' "$session" | "${self%/*}/clipboard-copy.sh"
    ;;
popup)
    client="${2:?usage: agent-list.sh popup CLIENT}"
    command -v fzf >/dev/null 2>&1 || {
        message "$client" "agent-list: fzf is not installed"
        exit 0
    }
    if [ -z "$(list)" ]; then
        message "$client" "agent-list: no Claude Code agents"
        exit 0
    fi
    tmux display-popup -c "$client" -E -w 90% -h 85% -T ' Claude agents ' \
        "$(printf '%q pick %q' "$self" "$client")"
    ;;
pick)
    client="${2:?usage: agent-list.sh pick CLIENT}"
    # Enter runs the jump inside fzf with become(...), where {1} is the
    # hidden pane id of the selected line. Parsing fzf's printed output
    # instead is not safe: fzf 0.44 with --no-sort can print only the
    # --with-nth text and drop the id.
    # The preview shows the bottom of the pane's screen, where Claude's
    # last answer and any open question are. $FZF_PREVIEW_LINES stays in
    # single quotes: fzf sets it when it runs the preview.
    # The preview border matches popup-border-style in tmux.conf.
    # shellcheck disable=SC2016
    # Alt-v toggles the preview; see window-list.sh for why not Ctrl-v.
    # Ctrl-y copies the resume command for the session id in {2}, and
    # the prompt says whether it worked; typing resets the prompt.
    list | fzf --ansi --no-sort --layout reverse \
        --delimiter $'\t' --with-nth 3 \
        --header 'type to filter   enter: go to agent   ctrl-y: copy resume command   alt-v: toggle preview   esc: cancel' \
        --preview 'tmux capture-pane -ep -t {1} | tail -n "$FZF_PREVIEW_LINES"' \
        --preview-window 'down,60%' \
        --color 'preview-border:#22d3ee' \
        --bind "enter:become(tmux switch-client -c $(printf '%q' "$client") -t {1})" \
        --bind "ctrl-y:execute-silent($(printf '%q' "$self") copy {2})+change-prompt(copied > )" \
        --bind 'alt-v:toggle-preview' \
        --bind 'change:change-prompt(> )'
    exit 0
    ;;
next)
    client="${2:?usage: agent-list.sh next CLIENT PANE_ID}"
    current="${3:-}"
    # Panes in list-panes -a order (session, window, pane) whose agent
    # waits for you or stopped on an error. Take the first one after the
    # current pane, wrapping around, so repeated presses visit each.
    mapfile -t waiting < <(
        tmux list-panes -a -F '#{pane_id} #{@agent_state}' |
            awk '$2 == "needs" || $2 == "error" { print $1 }'
    )
    if [ "${#waiting[@]}" -eq 0 ]; then
        message "$client" "No agent needs you"
        exit 0
    fi
    all="$(tmux list-panes -a -F '#{pane_id}')"
    after="$(printf '%s\n' "$all" | awk -v cur="$current" 'found; $0 == cur { found = 1 }')"
    target=
    for id in $after $all; do
        for w in "${waiting[@]}"; do
            if [ "$id" = "$w" ] && [ "$id" != "$current" ]; then
                target="$id"
                break 2
            fi
        done
    done
    if [ -z "$target" ]; then
        message "$client" "Only this agent needs you"
        exit 0
    fi
    tmux switch-client -c "$client" -t "$target"
    ;;
*)
    echo "usage: agent-list.sh popup|pick CLIENT | next CLIENT PANE_ID | list" >&2
    exit 2
    ;;
esac
