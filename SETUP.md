# Setup runbook

This is a runbook for Claude Code. Clone the repo, start `claude` inside it,
and say "set up this machine". You can also follow it by hand: every command
is inline.

**Goal:** when setup is done, all of this works:

- tmux loads `tmux.conf` without errors, its plugins are loaded, and autosave
  is armed.
- A Claude Code hook event puts an agent mark on its tmux window, and the
  window, session and agent list popups have what they need.
- `mdv` renders a markdown file.
- A commit in this clone is scanned for secrets first.

**Target machines:** WSL2 with Ubuntu 24.04 or newer, and plain Ubuntu 24.04
or newer. Other systems are not supported; see [Step 1](#step-1-survey).

**Not tested end to end.** This file has never been run from start to finish
on a fresh machine. Expect a surprise or two, and use
[When something fails](#when-something-fails) to work them out.

## Rules for Claude

- **Check first.** Each step starts with a check. When it passes, skip the
  step and record it as skipped. That makes the runbook safe to run again.
- **Ask before** installing software, using sudo, moving or overwriting
  files, editing shell startup files, or reloading a running tmux server. One
  question can cover several of these when it names each one.
- **The user runs sudo.** Give them the command to run in a separate
  terminal, wait, then run the check again. Never ask for the password.
- **No secrets in the chat.** Setup needs none. If something does ask for
  one, such as a git login, the user enters it in a separate terminal.
  `~/.claude/settings.json` can hold tokens, so never print the whole file.
- **Never run `tmux kill-server`,** and never kill a session you did not
  create. It ends the user's work, and you too when you run inside tmux.
- **Never `cp` over a linked file.** `~/.tmux.conf`, `~/.tmux/scripts` and
  `~/.local/bin/mdv` are symlinks into this repo.
- **Run commands from the repo root,** in bash. Shell variables do not
  survive between separate commands, so blocks that need the repo path set
  `REPO` again. Use the main clone, not a git worktree, because the links
  would break when the worktree is removed.
- **Keep a list** of what was done, skipped and left, for the
  [report](#step-9-report).

## What gets installed

| Tool | Needed | What it is for |
| --- | --- | --- |
| git | Required | Cloning this repo and the tmux plugins; branch names in tmux |
| tmux 3.3 or newer | Required | The program this repo configures |
| TPM and its plugins | Required | Session save and restore, sensible defaults |
| jq | Required | Agent state hook, and editing Claude's settings safely |
| fzf 0.41 or newer | Required | Window, session and agent list popups |
| curl, unzip | Required | Downloading Betterleaks; installing Bun |
| less | Required | Pager that `mdv` shows its output in |
| Bun | Required | Renders markdown for `mdv`; tested with 1.5.0 |
| Betterleaks 2.x | Required | Secret scan before each commit; 1.x does not work |
| Clipboard tool | Optional | Copying to the system clipboard on plain Linux; WSL has `clip.exe` |
| ShellCheck | Optional | Linting the scripts when you change them |
| glow style file | Optional | Heading colors in `mdv`, from [nvim-config](https://github.com/acfatah/nvim-config) |

"Required" means required for the goal above. tmux itself runs without jq,
fzf, Bun and Betterleaks; [README.md](README.md#requirements) says what each
one adds and explains the minimum versions.

## Step 1: Survey

This only reads. Run it, then show the user a short summary of what is
present, missing or in the way.

```bash
. /etc/os-release; echo "$PRETTY_NAME, $(uname -m)"
grep -qi microsoft /proc/version && echo "WSL" || echo "not WSL"
locale charmap
for t in git tmux jq fzf curl unzip less bun betterleaks shellcheck \
  clip.exe wl-copy xclip xsel; do
  printf '%-12s %s\n' "$t" "$(command -v "$t" || echo missing)"
done
tmux -V; fzf --version; betterleaks version
ls -ld ~/.tmux.conf ~/.tmux ~/.tmux/scripts ~/.local/bin/mdv \
  "${XDG_CONFIG_HOME:-$HOME/.config}/tmux/tmux.conf"
echo "inside tmux: ${TMUX:-no}"; tmux ls
git rev-parse --show-toplevel; git worktree list
```

"Missing", "No such file" and "no server running" are normal answers here.

- **Stop** when the system is not Ubuntu 24.04 or newer, and say why. On
  Ubuntu 22.04, tmux is 3.2a, which is too old. macOS lacks a clipboard tool
  that the scripts know and ships a bash too old for `agent-list.sh`.
- **Stop** when the current folder is a worktree, and ask the user to start
  again in the main clone.
- **Point out** anything in the way: an existing `~/.tmux.conf`, a second
  config in `~/.config/tmux/`, or a running tmux server.

## Step 2: System packages

Check. It prints one line per problem, and nothing when all is well:

```bash
for t in git tmux jq fzf curl unzip less; do
  command -v "$t" >/dev/null || echo "missing: $t"
done
at_least() { printf '%s\n' "$1" "$2" | sort -V -C; }
at_least 3.3 "$(tmux -V | grep -oE '[0-9]+\.[0-9]+')" || echo "tmux is too old"
at_least 0.41 "$(fzf --version | cut -d' ' -f1)" || echo "fzf is too old"
```

**User only.** Ask the user to run this in a separate terminal, with only the
missing packages:

```bash
sudo apt update
sudo apt install git tmux jq fzf curl unzip less
```

Offer these in the same question:

- **`shellcheck`** is optional.
- **A clipboard tool** is optional, and only for plain Linux:
  `wl-clipboard` on Wayland, `xclip` on X11. `echo "$XDG_SESSION_TYPE"`
  tells which. Skip it on WSL.

If tmux or fzf is still too old, `command -v` shows which copy runs; an older
one earlier on `PATH` is the likely cause. If Ubuntu's own package is too
old, stop and explain instead of building from source.

If tmux was upgraded while a server was running, the old version keeps
running until the user restarts it themselves.

## Step 3: Link the config

Check. Both lines must say `ok`:

```bash
REPO="$(git rev-parse --show-toplevel)"
[ ~/.tmux.conf -ef "$REPO/tmux.conf" ] && echo ok || echo "link ~/.tmux.conf"
[ ~/.tmux/scripts -ef "$REPO/scripts" ] && echo ok || echo "link ~/.tmux/scripts"
```

For each one that is not `ok`, see what is there now. A symlink to another
clone may be on purpose, so ask. Otherwise offer to move it aside, and run
only the lines that apply:

```bash
STAMP="$(date +%Y%m%d%H%M%S)"
mv ~/.tmux.conf ~/.tmux.conf.bak-"$STAMP"
mv ~/.tmux/scripts ~/.tmux/scripts.bak-"$STAMP"
```

Then create the missing links:

```bash
REPO="$(git rev-parse --show-toplevel)"
mkdir -p ~/.tmux
ln -sn "$REPO/tmux.conf" ~/.tmux.conf
ln -sn "$REPO/scripts" ~/.tmux/scripts
```

If `~/.config/tmux/tmux.conf` also exists, offer to move it aside too. tmux
loads it after `~/.tmux.conf`, and TPM then puts the plugins in
`~/.config/tmux/plugins` instead of `~/.tmux/plugins`.

## Step 4: tmux plugins

Needs step 3, because TPM reads the plugin list from `~/.tmux.conf`.

Check. It prints nothing when every plugin is there:

```bash
for f in tpm/tpm tmux-sensible/sensible.tmux \
  tmux-resurrect/resurrect.tmux tmux-continuum/continuum.tmux; do
  [ -f ~/.tmux/plugins/"$f" ] || echo "missing: $f"
done
```

If a tmux server is already running, ask before reloading its config, since
TPM's installer asks that server for the plugin folder:

```bash
tmux source-file ~/.tmux.conf
```

Ask, then install. This replaces pressing `prefix` + `I`:

```bash
[ -d ~/.tmux/plugins/tpm ] ||
  git clone https://github.com/tmux-plugins/tpm ~/.tmux/plugins/tpm
env -u TMUX_PLUGIN_MANAGER_PATH ~/.tmux/plugins/tpm/bin/install_plugins
```

Run the check again, and trust it over the installer's output: TPM can print
"Already installed" and exit 0 for plugins that are not in this folder.

## Step 5: Claude Code hooks

These hooks run [`agent-state.sh`](scripts/agent-state.sh), which puts the
agent marks in the window list.

Check. It prints the events that still need the hook, and nothing when all
ten are registered:

```bash
SRC=~/.claude/settings.json
{ [ -s "$SRC" ] && cat "$SRC" || echo '{}'; } | jq -r '
  . as $s
  | ("SessionStart SessionEnd UserPromptSubmit PreToolUse PostToolUse " +
     "PostToolUseFailure PermissionRequest Notification Stop StopFailure"
     | split(" ")[]) as $e
  | select(any($s.hooks[$e][]? | select((.matcher // "") | IN("", "*"))
      | .hooks[]?; (.command // "") | contains("/.tmux/scripts/agent-state.sh"))
      | not)
  | $e'
```

A jq parse error means the file is not valid JSON. Stop and tell the user; do
not overwrite it.

Build the new file next to the old one. This changes nothing yet, and prints
only the difference in the `hooks` part:

```bash
SRC=~/.claude/settings.json
NEW=~/.claude/settings.json.new
umask 077
mkdir -p ~/.claude
{ [ -s "$SRC" ] && cat "$SRC" || echo '{}'; } | jq '
  reduce ("SessionStart SessionEnd UserPromptSubmit PreToolUse PostToolUse " +
     "PostToolUseFailure PermissionRequest Notification Stop StopFailure"
     | split(" ")[]) as $e (.;
    if any(.hooks[$e][]? | select((.matcher // "") | IN("", "*"))
      | .hooks[]?; (.command // "") | contains("/.tmux/scripts/agent-state.sh"))
    then . else .hooks[$e] += [{hooks: [{type: "command",
      command: "bash ~/.tmux/scripts/agent-state.sh", timeout: 5}]}] end)
  ' >"$NEW" &&
  diff -u <({ [ -s "$SRC" ] && cat "$SRC" || echo '{}'; } | jq .hooks) \
    <(jq .hooks "$NEW")
```

Show the user that difference and ask. Existing hooks must all still be
there. Then back up and apply. Writing with `cat` keeps a symlinked settings
file a symlink:

```bash
SRC=~/.claude/settings.json
NEW=~/.claude/settings.json.new
if [ -s "$SRC" ]; then
  cp -pL "$SRC" "$SRC.bak-$(date +%Y%m%d%H%M%S)"
fi &&
  jq -e '.hooks | length >= 10' "$NEW" >/dev/null &&
  cat "$NEW" >"$SRC" && rm "$NEW"
```

If the user says no, remove `~/.claude/settings.json.new`.

**User only.** Claude Code sessions that were already running, this one
included, may not run the hooks until they are restarted.

## Step 6: Markdown viewer

Check:

```bash
REPO="$(git rev-parse --show-toplevel)"
command -v bun || echo "missing: bun"
[ ~/.local/bin/mdv -ef "$REPO/scripts/mdv.sh" ] && echo ok || echo "link mdv"
case ":$PATH:" in
*":$HOME/.local/bin:"*) echo "PATH ok" ;;
*) echo "~/.local/bin is not on PATH" ;;
esac
```

**Bun.** Ask before running the official installer, and let the user choose:

- **Leave startup files alone (suggested).** With `SHELL=/bin/sh`, the
  installer only prints its `PATH` advice. A link in `~/.local/bin` then
  makes `bun` available:

  ```bash
  curl -fsSL https://bun.sh/install | SHELL=/bin/sh bash
  mkdir -p ~/.local/bin
  ln -sn ~/.bun/bin/bun ~/.local/bin/bun
  ```

- **Let the installer edit the startup file,** such as `~/.bashrc`. New
  shells then find `bun`; until then it is at `~/.bun/bin/bun`:

  ```bash
  curl -fsSL https://bun.sh/install | bash
  ```

**The `mdv` command.** If something else is at `~/.local/bin/mdv`, ask before
moving it aside.

```bash
REPO="$(git rev-parse --show-toplevel)"
mkdir -p ~/.local/bin
ln -sn "$REPO/scripts/mdv.sh" ~/.local/bin/mdv
```

**PATH.** Ubuntu's `~/.profile` adds `~/.local/bin` at login, but only when
the folder already exists. If it was just created, the user opens a new login
shell (on WSL, a new terminal window). Edit a startup file only if that does
not help, and ask first.

## Step 7: Secret scan

Check. It needs version 2.x and `.githooks`:

```bash
betterleaks version
git config core.hooksPath
```

**Betterleaks.** Install 2.0.3, the release this [hook](.githooks/pre-commit)
was tested with. Skip the download if 2.x is already installed. If 1.x is
installed, ask before replacing it: version 2 removed the `--pre-commit`
flag, so hooks written for 1.x in other repos would block every commit.

Ask, then download and verify. Nothing is installed unless the checksum
matches:

```bash
V=2.0.3
case "$(uname -m)" in
x86_64) A=x64 ;;
aarch64) A=arm64 ;;
esac
F="betterleaks_${V}_linux_${A:?unsupported CPU}.tar.gz"
URL="https://github.com/betterleaks/betterleaks/releases/download/v$V"
D="$(mktemp -d)"
(
  set -e
  cd "$D"
  curl -fsSLO "$URL/$F"
  curl -fsSLO "$URL/checksums.txt"
  grep -F "  $F" checksums.txt | sha256sum -c -
  tar -xzf "$F" betterleaks
  mkdir -p ~/.local/bin
  install -m 755 betterleaks ~/.local/bin/betterleaks
)
echo "exit $?"
rm -r "$D"
```

**Turn the hook on** for this clone. If `core.hooksPath` already has another
value, ask first:

```bash
git config core.hooksPath .githooks
```

## Step 8: Final check

Run every part, even when all the steps were skipped. Each one proves a line
of the goal.

**1. The config loads.** If no tmux server is running, look for earlier saves
with `ls ~/.local/share/tmux/resurrect`. If there are any, ask the user to
start tmux in their own terminal, because starting it restores those
sessions. Otherwise continue.

Create a temporary session. It starts a server when there is none:

```bash
tmux new-session -d -s setup-check -c "$HOME"
sleep 2
```

On a server that was already running, ask before the reload in the first
line below:

```bash
tmux source-file ~/.tmux.conf; echo "exit $?"      # no errors, exit 0
tmux show -gv prefix                               # C-a
tmux list-keys -T prefix | grep -c tmux-resurrect  # 2
tmux show -gv status-right | grep -c continuum_save.sh  # 1: autosave armed
```

**2. Agent marks.** This sends a made-up hook event to the temporary session:

```bash
P="$(tmux list-panes -t '=setup-check:' -F '#{pane_id}' | head -n 1)"
echo '{"hook_event_name":"PermissionRequest","session_id":"setup-check"}' |
  TMUX_PANE="$P" bash ~/.tmux/scripts/agent-state.sh
tmux display -p -t "$P" '#{@agent_state} #{@agent_window_state}'  # needs needs
./scripts/agent-list.sh list | grep setup-check    # one row with a red mark
./scripts/window-list.sh list | grep setup-check   # one row with a red mark
```

Then run the check from [step 5](#step-5-claude-code-hooks) once more; it
must print nothing.

Remove the temporary session. If it was the only one, its server stops too,
which is fine:

```bash
tmux kill-session -t '=setup-check'
```

**3. Markdown viewer:**

```bash
mdv README.md 60 | head -n 5   # the README's heading, in color
```

**4. Secret scan.** With nothing staged, the hook scans nothing and exits 0.
A `this hook needs Betterleaks v2` error means 1.x is installed:

```bash
.githooks/pre-commit; echo "exit $?"
git config core.hooksPath      # .githooks
```

**5. User only.** These need a real terminal, so ask the user to try them:

1. Start `tmux`. The status bar is teal.
2. Press `Ctrl-a` then `w`. A popup lists the windows; `Esc` closes it.
3. Press `Ctrl-a` then `[`, move to some text, press `Space`, select, then
   `y`. Paste it in another app.
4. Start `claude` in a tmux window and send a prompt. Its window name gets an
   amber `◐`, then a green `✓`.
5. Optionally, test the restore when no work is open: press `Ctrl-a` then
   `Ctrl-s`, run `tmux kill-server`, and start `tmux` again. The sessions
   come back.

## Step 9: Report

End with a report in this shape. Report a failed check as failed, with its
error, and never as done:

- **Goal:** met, or which lines of it are not.
- **Done:** what was installed, linked or changed, with the path of every
  backup.
- **Skipped:** steps whose check already passed, and options the user
  declined.
- **Left for you:** the user-only steps that are still open.
- **Runbook problems:** anything here that was wrong or missing, with a
  suggested edit to this file. Do not commit it unless asked.

## When something fails

Work the problem out on the machine instead of stopping at the first error,
or repeating the same command.

1. **Read the whole error,** then rerun only the smallest command that shows
   it.
2. **Look at the real state** before guessing: `command -v`, `ls -ld`,
   `readlink -f`, `--version` and `tmux show -g`.
3. **Read the source.** Comments in [`tmux.conf`](tmux.conf) and
   [`scripts/`](scripts/) say why each part exists, and
   [CLAUDE.md](CLAUDE.md) explains how they fit together. For a tool from
   outside this repo, read its `--help` or current docs.
4. **Test one cause at a time,** and undo a change that did not help.
5. **Keep to the [rules](#rules-for-claude).** A fix that needs sudo, an
   install or an overwrite still needs a question first. Do not get past a
   failure by weakening a check, skipping the checksum, or using
   `--no-verify`.
6. **Ask the user** when two attempts have not helped. Say what you tried,
   what you saw, and what you think is wrong.

Known causes:

| Symptom | Likely cause and what to do |
| --- | --- |
| `invalid option` or `bad style` on load | tmux is older than 3.3, or an old server is still running. Compare `tmux -V` with `tmux display -p '#{version}'`. |
| `Tmux Plugin Manager not configured` | The running server has not loaded this config. Reload it, then rerun the installer. |
| "Already installed", but a plugin folder is missing | TPM looks in another folder. See `tmux show-environment -g TMUX_PLUGIN_MANAGER_PATH` and look for `~/.config/tmux/tmux.conf`. |
| Plugin download fails | Run `git ls-remote https://github.com/tmux-plugins/tpm` to see the network error. Offer to move a half-cloned folder aside. |
| No `continuum_save.sh` in `status-right` | The plugin is missing, or a second tmux server is running, which makes continuum hold back. Look for one with `pgrep -ax tmux`. |
| No agent mark | Check `jq`, then that `$TMUX_PANE` is set in that Claude session, then restart it. |
| `prefix` keys do nothing | The prefix is `Ctrl-a`, not `Ctrl-b`. |
| `_` or `?` instead of marks and borders | The locale is not UTF-8. `locale charmap` should print `UTF-8`. |
| `mdv` or `betterleaks` not found | `~/.local/bin` is not on `PATH` in this shell. Try `bash -lc 'command -v mdv'`. |
| `this hook needs Betterleaks v2` | Betterleaks 1.x comes first on `PATH`. Repeat step 7, then check `command -v betterleaks`. |
| Copy does not reach Windows | Run `~/.tmux/scripts/clipboard-copy.sh <<<test`. If it fails, check that WSL interop can start `clip.exe`. |
