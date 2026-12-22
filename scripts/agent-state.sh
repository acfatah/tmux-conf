#!/usr/bin/env bash
# Record a Claude Code agent's state on its tmux pane and window, so the
# window list shows which agents need you. Called from Claude Code hooks
# in ~/.claude/settings.json, one entry per event, all running this
# script with no arguments. The hook payload arrives as JSON on stdin.
#
# Why: with many Claude sessions open across tmux sessions, the window
# names say what each agent works on but not whether it is waiting for
# a permission answer, still working, or done.
#
# States, from most to least urgent:
#   needs    waiting for you: a permission prompt, an AskUserQuestion
#            question, a plan to approve, or an elicitation dialog
#   error    the turn ended on an API error (StopFailure)
#   working  a prompt was submitted or a tool is running
#   done     the turn finished (Stop)
#   idle     the session started and has had no prompt yet
#
# How it works:
#   1. The pane option @agent_state holds this pane's state. SessionEnd
#      unsets it.
#   2. The window option @agent_window_state holds the most urgent state
#      of any pane in the window, so a window with two agents shows the
#      one that needs you. The names differ on purpose: a pane option
#      that is not set inherits the window option of the same name, and
#      that would make an unset pane look like it has a state.
#   3. tmux.conf reads @agent_window_state in window-status-format.
#   4. The pane option @agent_session holds the Claude session id, for
#      agent-list.sh. It is set on SessionStart, which fires again with
#      the new id after /clear, /resume, compaction or a fork, and on
#      UserPromptSubmit, so a pane that missed SessionStart catches up
#      on its next prompt. SessionEnd unsets it. Other events skip it, to
#      keep the hooks that fire on every tool call to as few tmux calls
#      as before.
#
# Outside tmux ($TMUX_PANE empty) or without jq it does nothing, and it
# always exits 0, so a hook failure never blocks Claude Code.

set -u

pane="${TMUX_PANE:-}"
[ -n "$pane" ] || exit 0
command -v jq >/dev/null 2>&1 || exit 0

# One line: event, tool name, notification type and session id, joined
# by the ASCII unit separator. Not tabs: a tab counts as whitespace in
# IFS, so two tabs around an empty tool name collapse into one, and the
# notification type would land in $tool.
IFS=$'\x1f' read -r event tool ntype session < <(
    jq -r '[.hook_event_name // "", .tool_name // "",
        .notification_type // "", .session_id // ""] | join("\u001f")' \
        2>/dev/null
) || exit 0

case "$event" in
SessionStart) state=idle ;;
UserPromptSubmit | PostToolUse | PostToolUseFailure) state=working ;;
PreToolUse)
    case "$tool" in
    AskUserQuestion | ExitPlanMode) state=needs ;;
    *) state=working ;;
    esac
    ;;
PermissionRequest) state=needs ;;
Notification)
    case "$ntype" in
    permission_prompt | elicitation_dialog) state=needs ;;
    # idle_prompt fires about a minute after Stop; the state is
    # already done, so leave it.
    *) exit 0 ;;
    esac
    ;;
Stop) state="done" ;;
StopFailure) state=error ;;
SessionEnd) state= ;;
*) exit 0 ;;
esac

if [ -n "$state" ]; then
    tmux set -p -t "$pane" @agent_state "$state" 2>/dev/null || exit 0
else
    tmux set -pu -t "$pane" @agent_state 2>/dev/null || exit 0
fi

case "$event" in
SessionStart | UserPromptSubmit)
    [ -n "$session" ] && tmux set -p -t "$pane" @agent_session "$session" 2>/dev/null
    ;;
SessionEnd) tmux set -pu -t "$pane" @agent_session 2>/dev/null ;;
esac

# Roll the panes up into one window state, most urgent first.
window_state="$(
    tmux list-panes -t "$pane" -F '#{@agent_state}' 2>/dev/null |
        awk '
            BEGIN { rank["needs"] = 5; rank["error"] = 4
                rank["working"] = 3; rank["done"] = 2; rank["idle"] = 1 }
            ($0 in rank) && rank[$0] > best { best = rank[$0]; top = $0 }
            END { print top }'
)"

if [ -n "$window_state" ]; then
    tmux set -w -t "$pane" @agent_window_state "$window_state" 2>/dev/null
else
    tmux set -wu -t "$pane" @agent_window_state 2>/dev/null
fi
exit 0
