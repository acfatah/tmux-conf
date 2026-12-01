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
- **Copy to the system clipboard** from vi copy mode (`y`) and from mouse
  selections. `clipboard-copy.sh` picks the tool: `clip.exe` on WSL, then
  `wl-copy`, `xclip` or `xsel` on plain Linux.
- **Mouse wheel scrolls pane history.** A scroll up in a shell pane enters
  copy mode, and scrolling back to the bottom leaves it. Other default mouse
  actions, such as right-click menus and border resizing, stay off.
- **Session tree sorted by name.** `prefix` + `w` lists sessions by name
  instead of creation order. The sort is case-sensitive, so names that
  start with a capital letter come first.
- **Terminal tab title** set to `<session>: <current path>`.
- **Dims unfocused windows.** Each terminal window running tmux fades when
  another window or app has focus: grey text and status bar, lighter pane
  backgrounds and a faded active border. The window in use stays bright, so
  stray keys such as `Ctrl-a` are less likely to go to the wrong app.

## Files

| File | Purpose |
| --- | --- |
| `tmux.conf` | The configuration; `~/.tmux.conf` links here |
| `resurrect-fix-last.sh` | Repairs resurrect's `last` symlink; `~/.tmux/resurrect-fix-last.sh` links here |
| `clipboard-copy.sh` | Copies stdin to the system clipboard; `~/.tmux/clipboard-copy.sh` links here |
| `focus-dim.sh` | Dims or undims a session on focus changes; `~/.tmux/focus-dim.sh` links here |
| `docs/persist-sessions.md` | Guide to persisting sessions with resurrect and continuum |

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
   ln -s ~/personal/tmux-conf/resurrect-fix-last.sh ~/.tmux/resurrect-fix-last.sh
   ln -s ~/personal/tmux-conf/clipboard-copy.sh ~/.tmux/clipboard-copy.sh
   ln -s ~/personal/tmux-conf/focus-dim.sh ~/.tmux/focus-dim.sh
   ```

3. Start tmux, then press `prefix` + `I` (capital i) to install the plugins.

## Automatic window names

A window renamed by hand keeps its name, because renaming turns
`automatic-rename` off for that window. To hand it back to automatic naming,
run this inside the window:

```bash
tmux set -w automatic-rename on
```

## Gotchas

- **The links depend on the repo path.** If you move the repo, re-create all
  four symlinks.
- **Some tools replace symlinks.** `cp` onto `~/.tmux.conf`, or an editor
  that saves by writing a new file, turns the link into a regular file, and
  the repo stops seeing changes.
- **Clipboard tools:** on plain Linux, install `wl-copy` (package
  `wl-clipboard`) for Wayland, or `xclip` or `xsel` for X11. Without any of
  them, a copy still lands in tmux's paste buffer.
- **The prefix is `Ctrl-a` here**, while the guide in `docs/` uses the
  default, `Ctrl-b`.
