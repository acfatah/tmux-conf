# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with
code in this repository.

## What this repo is

A personal tmux configuration for WSL, tuned for running Claude Code inside
tmux. There is no build or test suite. The live files are symlinks into this
repo:

- `~/.tmux.conf` -> `tmux.conf`
- `~/.tmux/scripts` -> `scripts/`
- `~/.local/bin/mdv` -> `scripts/mdv.sh`

So an edit to `tmux.conf` is live as soon as the config is reloaded, and an
edit to a script the next time it runs. Never `cp` over those paths; that
replaces the symlink and the repo stops seeing changes.

`~/.tmux/scripts` links the whole directory, so a new script in `scripts/`
needs no link of its own. Refer to it as `~/.tmux/scripts/<name>.sh` in
`tmux.conf`. `mdv.sh` has its own link because it is a command to type, not a
script that `tmux.conf` runs.

## Setting up a machine

When the user says "set up this machine", or asks to install this config,
read [SETUP.md](SETUP.md) and follow it step by step. When a setup
requirement changes, such as a new tool, link or hook event, update SETUP.md
in the same change.

## Commands

```bash
tmux source-file -n tmux.conf          # parse-only syntax check, applies nothing
tmux source ~/.tmux.conf               # reload the live config (inside tmux)
shellcheck scripts/*.sh                # lint every script
bash -n scripts/<name>.sh              # syntax check one script
./scripts/agent-list.sh list           # print the agent list without fzf
./scripts/window-list.sh list          # print the window list without fzf
./scripts/window-list.sh list sessions # print the session list without fzf
./scripts/mdv.sh README.md 60          # view markdown wrapped at 60 columns
shellcheck .githooks/pre-commit        # lint the secret scan hook
betterleaks git --redact .             # scan the full git history for secrets
tmux display -p '<format>'             # evaluate a format string in the current pane
```

Test a `#{...}` format with `tmux display -p` before putting it into
`automatic-rename-format` or `pane-border-format`.

## How `tmux.conf` fits together

Order in `tmux.conf` matters:

1. **Plugin declarations** (`@plugin`) and plugin options (`@continuum-*`,
   `@resurrect-*`) come first, because TPM reads them when it runs.
2. **`run-shell '~/.tmux/scripts/resurrect-fix-last.sh'`** runs before TPM, so
   the resurrect `last` symlink is repaired before continuum's auto-restore
   fires.
3. **The `C-a` prefix** must be set before TPM: tmux-sensible reads the prefix
   at load time and binds `prefix a` to last-window.
4. **Plain options** (pane styles, the clipboard binding, titles, auto naming,
   pane borders) come next. tmux-sensible does not touch any of them, and it
   mostly sets options only when they still hold tmux's default, so placing
   them before TPM costs nothing.
5. **`run '~/.tmux/plugins/tpm/tpm'`** stays the last line. tmux-continuum
   appends its autosave trigger to `status-right` when it loads, so a
   `status-right` or theme set after this line would silently stop autosaves.

### Session persistence

tmux-resurrect saves and restores layouts; tmux-continuum saves every 15
minutes and restores at server start. `resurrect-fix-last.sh` works around a
resurrect bug: two saves in the same second leave `last` as a dangling
symlink, and restore then silently does nothing. The script runs at config
load and from `@resurrect-hook-post-save-all`.

`@resurrect-processes` matches against the saved command line. A bare name
matches only a prefix of it; a leading `~` matches anywhere, which is needed
for programs saved with an absolute path (such as snap's `glow`). Check
`~/.local/share/tmux/resurrect/last` to see how a program is recorded.

### Window and pane names

`automatic-rename-format` and `pane-border-format` share one rule: if the
pane runs `claude`, show the pane title (Claude Code's task summary) with its
leading glyph stripped by `s/^[^ ]+ //`; otherwise show the basename of the
current directory. The pane border also appends the git branch via
`#(git -C ...)`, which refreshes every `status-interval`. Keep the two
formats in step when changing either one.

### Agent state

`agent-state.sh` runs from Claude Code hooks in `~/.claude/settings.json`
(outside this repo) and sets the pane option `@agent_state` and the window
option `@agent_window_state` (the most urgent pane state in the window).
`@agent_mark` in `tmux.conf` turns that into the mark that
`window-status-format` and `window-status-current-format` both append. Test
the script by piping hook JSON into it with `TMUX_PANE` set to a pane id.
It also stores the Claude session id in the pane option `@agent_session`.

`agent-list.sh` reads those options for the `prefix` + `A` popup and the
`prefix` + `N` jump. The bindings pass `#{client_name}` through `run-shell`,
which expands formats, so the jump moves the terminal that pressed the key.
In fzf, Enter and `Ctrl-y` use `become` and `execute-silent` with `{1}` and
`{2}` (the hidden pane and session ids), not fzf's printed output: fzf 0.44
with `--no-sort` can print only the `--with-nth` text. `tmux list-panes -F`
fields are tab-separated, so an empty field would collapse into the next;
formats print `none` for an unset option instead. Control characters such as
`\x1f` do not work as separators there, because tmux prints them as `\037`.

### Window and session lists

`window-list.sh` draws the `prefix` + `w` popup in the same style as
`agent-list.sh`, one row per window; tmux's built-in tree is on `prefix` +
`W`. Keep its marks in step with `agent-list.sh` and `@agent_mark`. Its hidden
field is `session_id:window_index`. A session id looks like `$3`, so the
binding passes it in single quotes to keep the shell from expanding it.

The same script draws the `prefix` + `s` popup, one row per session, when its
last argument is `sessions`; tmux's built-in list is on `prefix` + `S`. The
hidden field is then `session_id:`, whose trailing colon targets the session's
current window.

`Alt-x` in either popup runs the `kill` subcommand. Three rules keep it safe:

- **Kill by id.** It resolves the row to a `@window_id` or `$session_id`
  before asking and kills that id, because a window index can point to another
  window by the time `y` is pressed.
- **Switch before kill.** tmux detaches a terminal whose session ends, so the
  client moves to the most recently attached surviving session first. When no
  session would survive, it refuses, since the tmux server would exit.
- **`load` is unbound after its first run.** fzf fires `load` again after each
  reload, which would move the cursor back to the starting row.

Never test a kill against the live server. If `TMUX_TMPDIR` points to a
missing directory, tmux silently uses the default socket instead; use a
separate mount namespace with an empty `/tmp`.

### Markdown viewer

`mdv.sh` is standalone: nothing in `tmux.conf` calls it. It renders with
`Bun.markdown.ansi()`, then restyles the headings by matching the exact escape
codes Bun prints for each level, so recheck the headings after a Bun upgrade.
The heading style comes from `~/.config/nvim/glow-style.json` in the
nvim-config repo; without that file, Bun's own headings show.

## Platform assumptions

- **Clipboard:** `copy-command` runs `clipboard-copy.sh`, which tries
  `clip.exe` (through `iconv` to UTF-16LE) for WSL first, then `wl-copy`,
  `xclip` and `xsel` for plain Linux. tmux runs it under `sh -c`, so shell
  aliases are not available there.
- **Prefix is `Ctrl-a`** in this config, while `docs/persist-sessions.md`
  is written for the default `Ctrl-b`.
- **Secret scanning:** `.githooks/pre-commit` pipes the staged diff into
  Betterleaks (v2 CLI: `betterleaks stdin --git-diff --redact`) and fails
  closed when the binary is missing or is v1. It runs only after
  `git config core.hooksPath .githooks`. Never add `-v` to a scan: in v2 it
  sends found secrets to their provider's API. Never bypass the hook with
  `--no-verify`; fix the finding, or allow-list a false positive in
  `.betterleaksignore` with a reason.

## Writing style

Comments in `tmux.conf` explain *why* a setting exists and how it works,
often in several lines. Follow that style for new settings. Markdown in this
repo is hard-wrapped at 80 columns.

