# tmux-conf

<p>
  <a href="./LICENSE">
    <img
      alt="License"
      src="https://img.shields.io/github/license/acfatah/tmux-conf?style=flat-square"
    ></a>
  <a href="https://github.com/acfatah/tmux-conf/commits/main">
    <img
      alt="Last commit"
      src="https://img.shields.io/github/last-commit/acfatah/tmux-conf?display_timestamp=committer&style=flat-square"
    ></a>
</p>

My tmux configuration, tuned for WSL and for working with Claude Code in
tmux.

## Features

- **Prefix `Ctrl-a`** (screen-style), which frees `Ctrl-b` for Vim's page-up.
- **Persistent sessions** with tmux-resurrect and tmux-continuum: saves every
  15 minutes and restores when the tmux server starts. See
  [docs/persist-sessions.md](docs/persist-sessions.md).
- **Resurrect repair script.** `resurrect-fix-last.sh` fixes a dangling
  `last` symlink that makes restore silently do nothing.
- **Automatic window names.** Claude Code panes take the task summary that
  Claude writes into the pane title; other panes take the current folder
  name.
- **Pane border labels** with the pane's name and git branch, so split panes
  and forked Claude sessions stay distinguishable.
- **Claude Code agent state in the window list.** `agent-state.sh`, run from
  Claude Code hooks, marks each window: red `●` when an agent waits for you,
  red `✗` after an API error, amber `◐` while it works, green `✓` when it is
  done.
  See [Agent state](#agent-state).
- **Agent list.** `prefix` + `A` opens a popup with every Claude agent across
  all sessions, most urgent first, with its branch, session id and task, and
  a preview of its screen. Enter jumps to it; `Ctrl-y` copies its
  `claude --resume` command. `prefix` + `N` jumps straight to the next agent
  that needs you.
- **Copy to the system clipboard** from vi copy mode (`y`) and from mouse
  selections. `clipboard-copy.sh` picks the tool: `clip.exe` on WSL, then
  `wl-copy`, `xclip` or `xsel` on plain Linux.
- **Mouse wheel scrolls pane history.** A scroll up in a shell pane enters
  copy mode, and scrolling back to the bottom leaves it. In a full-screen app
  that does not use the mouse, such as `less`, `man` or `glow -p`, the wheel
  sends arrow keys and scrolls the app instead. Other default mouse actions,
  such as right-click menus and border resizing, stay off.
- **Clickable status line.** A left click on a window name goes to that
  window, and one on the session name opens the session list.
- **Window list.** `prefix` + `w` opens a popup with every window across all
  sessions, with its agent mark, git branch and name, and a preview of its
  active pane. `◆` marks a window that a terminal is showing, and `◇` the
  other windows of an attached session. Type to filter; Enter jumps to the
  window; `Alt-x` kills it after a `y/n` prompt and keeps the popup open;
  `Alt-v` toggles the preview. Sessions are sorted by name, and names that
  start with a capital letter come first.
- **Session list.** `prefix` + `s` opens the same popup with one row per
  session: the most urgent agent mark of its windows, `◆` when it is
  attached, its number of windows, when it was last attached and its current
  window. `Alt-x` kills the session; when it is the one you are in, the
  terminal moves to the most recently attached other session first. The last
  session is never killed. `prefix` + `S` opens tmux's built-in list, which
  can also tag several sessions and kill them at once.
- **Session tree sorted by name.** `prefix` + `W` opens tmux's built-in tree,
  which can also tag several windows and kill them at once. Sessions, and the
  windows inside them, are sorted by name instead of creation order and window
  number.
- **Terminal tab title** set to `<session>: <current path>`.
- **Dims unfocused windows.** Each terminal window running tmux fades when
  another window or app has focus: grey text and status bar, lighter pane
  backgrounds and a faded active border. The window in use stays bright, so
  stray keys such as `Ctrl-a` are less likely to go to the wrong app.
- **Markdown viewer.** `mdv <file>` shows a markdown file in the terminal,
  with wrapped list lines aligned under the item's text. See
  [Markdown viewer](#markdown-viewer).
- **Secret scanning before each commit.** A pre-commit hook runs
  [Betterleaks](https://github.com/betterleaks/betterleaks) on the staged
  changes and blocks the commit when it finds a secret. See
  [Secret scanning](#secret-scanning).

## Files

| File | Purpose |
| --- | --- |
| `tmux.conf` | The configuration; `~/.tmux.conf` links here |
| `scripts/` | Scripts that `tmux.conf` and Claude Code hooks run; `~/.tmux/scripts` links here |
| `scripts/resurrect-fix-last.sh` | Repairs resurrect's `last` symlink |
| `scripts/clipboard-copy.sh` | Copies stdin to the system clipboard |
| `scripts/focus-dim.sh` | Dims or undims a session on focus changes |
| `scripts/agent-state.sh` | Records Claude Code agent state for the window list |
| `scripts/agent-list.sh` | Agent list popup and next-agent jump |
| `scripts/window-list.sh` | Window list and session list popups |
| `scripts/mdv.sh` | Markdown viewer; `~/.local/bin/mdv` links here |
| `.githooks/pre-commit` | Scans staged changes for secrets with Betterleaks |
| `docs/persist-sessions.md` | Guide to persisting sessions with resurrect and continuum |
| `docs/tmux-shortcuts.md` | Every active shortcut, marked as default or custom |

## Requirements

- **tmux 3.3 or newer.** Check with `tmux -V`. Older versions fail to load
  parts of the config:

  | Feature | Added in | Error on older tmux |
  | --- | --- | --- |
  | `client-focus-in` and `client-focus-out` hooks | 3.3 | `invalid option: client-focus-out` |
  | `copy-command` option | 3.2 | `invalid option: copy-command` |
  | Formats in style options, such as `pane-active-border-style` | 3.2 | `bad style: #{?@unfocused,...` |

  Ubuntu 22.04 ships tmux 3.2a, which is too old; Ubuntu 24.04 ships 3.4.
  After an upgrade, run `tmux kill-server`, because a server that is still
  running keeps the old version.
- **git**, to clone this repo and TPM.
- **jq** for the agent state hook, and **fzf** 0.41 or newer for the agent
  list, window list and session list popups (they use the `preview-border`
  color). Both are optional; without them the agent features do nothing, and
  `prefix` + `w` and `prefix` + `s` open the built-in lists instead.
- **Bun** for the `mdv` markdown viewer only; tested with 1.5.0. tmux itself
  does not need it.

## Install

1. Clone the repo and install TPM:

   ```bash
   git clone https://github.com/acfatah/tmux-conf.git ~/personal/tmux-conf
   git clone https://github.com/tmux-plugins/tpm ~/.tmux/plugins/tpm
   ```

2. Link the files into place. Back up any existing `~/.tmux.conf` first.

   ```bash
   mkdir -p ~/.tmux
   ln -s ~/personal/tmux-conf/tmux.conf ~/.tmux.conf
   ln -s ~/personal/tmux-conf/scripts ~/.tmux/scripts
   ```

3. Optionally, link the markdown viewer as a command. `~/.local/bin` must be
   on `PATH`.

   ```bash
   mkdir -p ~/.local/bin
   ln -s ~/personal/tmux-conf/scripts/mdv.sh ~/.local/bin/mdv
   ```

4. Start tmux, then press `prefix` + `I` (capital i) to install the plugins.

### Upgrading from one link per script

The scripts used to sit in the repo root, each with its own link in
`~/.tmux`. Those links break when you pull the version with `scripts/`, so
run this right after pulling:

1. Link the directory, keep the old `agent-state.sh` path working for Claude
   Code sessions that are already running, and reload:

   ```bash
   ln -sn ~/personal/tmux-conf/scripts ~/.tmux/scripts
   ln -sfn scripts/agent-state.sh ~/.tmux/agent-state.sh
   tmux source ~/.tmux.conf
   ```

2. In `~/.claude/settings.json`, change `~/.tmux/agent-state.sh` to
   `~/.tmux/scripts/agent-state.sh` in every hook.

3. Remove the other old links:

   ```bash
   rm ~/.tmux/{agent-list,clipboard-copy,focus-dim,resurrect-fix-last,window-list}.sh
   ```

4. Once every Claude Code session has restarted, remove
   `~/.tmux/agent-state.sh` too.

## Agent state

`agent-state.sh` needs `jq`. Register it in `~/.claude/settings.json` under
each of these hook events, with no matcher: `SessionStart`, `SessionEnd`,
`UserPromptSubmit`, `PreToolUse`, `PostToolUse`, `PostToolUseFailure`,
`PermissionRequest`, `Notification`, `Stop` and `StopFailure`. Each entry is:

```json
{ "hooks": [{ "type": "command", "command": "bash ~/.tmux/scripts/agent-state.sh", "timeout": 5 }] }
```

Claude Code sessions that were already running pick the hooks up only after
a restart.

### Agent list

| Key | Action |
| --- | --- |
| `prefix` + `A` | Popup listing every Claude pane: state mark, `session:window.pane`, git branch, session id (first 8 characters) and task title |
| `prefix` + `N` | Jump to the next agent that needs you or stopped on an error, wrapping around |

In the popup, type to filter, use the arrow keys to move, and watch the
preview of the pane's screen below the list. Enter jumps to the pane, even in
another session; `prefix` + `L` goes back. `Ctrl-y` copies
`claude --resume <session id>` to the clipboard. `Alt-v` toggles the preview.
Esc closes the popup.

The list shows `○` for an idle agent and `·` for one whose state is unknown,
because it started before the hooks were registered. The session id comes
from the hooks; for agents that have not restarted yet, it is read from
Claude Code's `~/.claude/sessions/<pid>.json`, which is not a documented
interface. `claude agents` panes have no session, so they show `-`.

## Markdown viewer

```bash
mdv README.md       # as wide as the terminal, up to 80 columns
mdv README.md 60    # wrap at 60 columns
```

`mdv` renders with Bun's built-in `Bun.markdown.ansi()` and opens the result
in `less`, so `/word` searches and `q` quits. It works outside tmux too.

Headings take their colors, prefixes and rules from
`~/.config/nvim/glow-style.json`, which belongs to
[nvim-config](https://github.com/acfatah/nvim-config). Without that file,
they keep Bun's own look.

## Secret scanning

Only needed in a clone you commit from. The hook runs
`betterleaks git --pre-commit --staged --redact`, so only the staged diff
is scanned and any secret it finds is masked in the output.

1. Install Betterleaks: download the archive for your platform from its
   [releases page](https://github.com/betterleaks/betterleaks/releases),
   check it against `checksums.txt`, and put the `betterleaks` binary on
   `PATH`, for example in `~/.local/bin`.

2. Point git at the tracked hooks, once per clone:

   ```bash
   git config core.hooksPath .githooks
   ```

3. Optionally, scan the whole history once, since the hook only sees new
   commits:

   ```bash
   betterleaks git --redact -v .
   ```

A false positive can be silenced with a `betterleaks:allow` comment on its
line, or by adding its fingerprint to `.betterleaksignore`.

## Automatic window names

A window renamed by hand keeps its name, because renaming turns
`automatic-rename` off for that window. To hand it back to automatic naming,
run this inside the window:

```bash
tmux set -w automatic-rename on
```

## Gotchas

- **The links depend on the repo path.** If you move the repo, re-create
  every symlink: `~/.tmux.conf`, `~/.tmux/scripts` and `~/.local/bin/mdv`.
- **Some tools replace symlinks.** `cp` onto `~/.tmux.conf`, or an editor
  that saves by writing a new file, turns the link into a regular file, and
  the repo stops seeing changes.
- **Clipboard tools:** on plain Linux, install `wl-copy` (package
  `wl-clipboard`) for Wayland, or `xclip` or `xsel` for X11. Without any of
  them, a copy still lands in tmux's paste buffer.
- **The prefix is `Ctrl-a` here**, while the guide in `docs/` uses the
  default, `Ctrl-b`.
- **The secret scan is off in a fresh clone** until you run
  `git config core.hooksPath .githooks`, because git never enables hooks
  from a cloned repo on its own.
- **A missing `betterleaks` binary blocks every commit**, so the scan can't
  be skipped by accident. `git commit --no-verify` skips it on purpose.
