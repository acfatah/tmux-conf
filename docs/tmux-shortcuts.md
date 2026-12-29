# Tmux shortcuts

Every active shortcut in this tmux setup (tmux 3.4), taken from the running
server on 2026-12-22.

- **default**: the binding is the same as in tmux without a config.
- **custom**: the binding is added or changed by `tmux.conf` or a plugin. The
  action names the plugin when one adds it.

A shortcut that `tmux.conf` sets to exactly tmux's own default counts as
default.

## Prefix shortcuts

Press `Ctrl-a` first, release it, then press the shortcut. The prefix itself is
custom; tmux's default is `Ctrl-b`. After a repeatable shortcut, you can press
it again right away without the prefix.

### Sessions and clients

| Shortcut | Action | Type |
| --- | --- | --- |
| `s` | Choose a session from a popup list with a preview (tmux's default is the list on `S`) | custom |
| `S` | Choose a session from tmux's built-in list | custom |
| `$` | Rename the current session | default |
| `(` | Switch to the previous session | default |
| `)` | Switch to the next session | default |
| `L` | Switch to the last session | default |
| `d` | Detach the current client | default |
| `D` | Choose a client to detach from a list | default |
| `Ctrl-z` | Suspend the current client | default |
| `Ctrl-s` | Save all sessions (tmux-resurrect) | custom |
| `Ctrl-r` | Restore the saved sessions (tmux-resurrect) | custom |

### Windows

| Shortcut | Action | Type |
| --- | --- | --- |
| `c` | Create a new window | default |
| `w` | Choose a window from a popup list with a preview (tmux's default is the tree on `W`) | custom |
| `W` | Choose a window from tmux's built-in tree, sorted by name | custom |
| `0` to `9` | Select the window with that number | default |
| `'` | Prompt for a window number to select | default |
| `n` | Go to the next window | default |
| `p` | Go to the previous window | default |
| `Ctrl-n` | Go to the next window (tmux-sensible) | custom |
| `Ctrl-p` | Go to the previous window (tmux-sensible) | custom |
| `l` | Go to the last used window | default |
| `a` | Go to the last used window (tmux-sensible) | custom |
| `Alt-n` | Go to the next window with an alert | default |
| `Alt-p` | Go to the previous window with an alert | default |
| `,` | Rename the current window | default |
| `.` | Move the window to another number | default |
| `f` | Search for a pane by its text, title or window name | default |
| `i` | Show information about the window | default |
| `<` | Open the window menu | default |
| `&` | Kill the window, after confirmation | default |

### Panes

| Shortcut | Action | Type |
| --- | --- | --- |
| `%` | Split into left and right panes | default |
| `"` | Split into top and bottom panes | default |
| `Up`, `Down`, `Left`, `Right` | Focus the pane in that direction (repeatable) | default |
| `o` | Focus the next pane | default |
| `;` | Focus the previously active pane | default |
| `q` | Show pane numbers; press a number to focus that pane | default |
| `z` | Zoom the pane, or undo the zoom | default |
| `!` | Move the pane into a new window | default |
| `{` | Swap with the previous pane | default |
| `}` | Swap with the next pane | default |
| `Ctrl-o` | Rotate the panes | default |
| `Alt-o` | Rotate the panes in reverse | default |
| `m` | Mark the pane, or remove its mark | default |
| `M` | Clear the marked pane | default |
| `>` | Open the pane menu | default |
| `t` | Show a clock in the pane | default |
| `x` | Kill the pane, after confirmation | default |

### Resizing and layouts

| Shortcut | Action | Type |
| --- | --- | --- |
| `Ctrl-Up`, `Ctrl-Down`, `Ctrl-Left`, `Ctrl-Right` | Resize the pane by 1 cell (repeatable) | default |
| `Alt-Up`, `Alt-Down`, `Alt-Left`, `Alt-Right` | Resize the pane by 5 cells (repeatable) | default |
| `Space` | Switch to the next layout | default |
| `E` | Spread the panes out evenly | default |
| `Alt-1` | Use the even-horizontal layout | default |
| `Alt-2` | Use the even-vertical layout | default |
| `Alt-3` | Use the main-horizontal layout | default |
| `Alt-4` | Use the main-vertical layout | default |
| `Alt-5` | Use the tiled layout | default |
| `Shift-Up`, `Shift-Down`, `Shift-Left`, `Shift-Right` | Move the view by 10 cells, when the window is larger than the terminal (repeatable) | default |
| `Delete` | Make the view follow the cursor again (repeatable) | default |

### Copy and paste

| Shortcut | Action | Type |
| --- | --- | --- |
| `[` | Enter copy mode | default |
| `PageUp` | Enter copy mode and scroll up one page | default |
| `]` | Paste the most recent buffer | default |
| `=` | Choose a buffer to paste from a list | default |
| `#` | List all paste buffers | default |
| `-` | Delete the most recent buffer | default |

### Claude Code agents

| Shortcut | Action | Type |
| --- | --- | --- |
| `A` | Open the Claude Code agent list | custom |
| `N` | Jump to the next agent that needs you or hit an error | custom |

### General and plugins

| Shortcut | Action | Type |
| --- | --- | --- |
| `?` | List the key bindings | default |
| `/` | Describe one key binding | default |
| `:` | Open the command prompt | default |
| `C` | Browse and change options | default |
| `~` | Show tmux messages | default |
| `r` | Redraw the client | default |
| `b` | Hide or show the status line | custom |
| `R` | Reload `~/.tmux.conf` (tmux-sensible) | custom |
| `Ctrl-a` | Send a literal `Ctrl-a` to the app | custom |
| `I` | Install plugins (TPM) | custom |
| `U` | Update plugins (TPM) | custom |
| `Alt-u` | Remove plugins no longer in the config (TPM) | custom |

## Copy mode shortcuts

These work without the prefix, once you are in copy mode (`Ctrl-a` then `[`).
They are the vi keys, because `mode-keys` is `vi`.

### Movement

| Shortcut | Action | Type |
| --- | --- | --- |
| `h`, `Left`, `Ctrl-h`, `Backspace` | Move left | default |
| `j`, `Down` | Move down | default |
| `k`, `Up` | Move up | default |
| `l`, `Right` | Move right | default |
| `w` | Go to the next word | default |
| `b` | Go to the previous word | default |
| `e` | Go to the end of the word | default |
| `W` | Go to the next space-separated word | default |
| `B` | Go to the previous space-separated word | default |
| `E` | Go to the end of the space-separated word | default |
| `0`, `Home` | Go to the start of the line | default |
| `^` | Go to the first non-blank character | default |
| `$`, `End` | Go to the end of the line | default |
| `H` | Go to the top line of the screen | default |
| `M` | Go to the middle line of the screen | default |
| `L` | Go to the bottom line of the screen | default |
| `{` | Go to the previous paragraph | default |
| `}` | Go to the next paragraph | default |
| `%` | Go to the matching bracket | default |
| `g` | Go to the top of the history | default |
| `G` | Go to the bottom of the history | default |
| `:` | Go to a line number | default |
| `X` | Set a mark | default |
| `Alt-x` | Jump to the mark | default |
| `1` to `9` | Repeat the next command that many times | default |

### Scrolling

| Shortcut | Action | Type |
| --- | --- | --- |
| `Ctrl-u` | Scroll up half a page | default |
| `Ctrl-d` | Scroll down half a page | default |
| `Ctrl-b`, `PageUp` | Scroll up one page | default |
| `Ctrl-f`, `PageDown` | Scroll down one page | default |
| `K`, `Ctrl-y`, `Ctrl-Up` | Scroll up one line | default |
| `J`, `Ctrl-e`, `Ctrl-Down` | Scroll down one line | default |
| `z` | Scroll so the cursor line is in the middle | default |

### Search and jump

| Shortcut | Action | Type |
| --- | --- | --- |
| `/` | Search down | default |
| `?` | Search up | default |
| `n` | Repeat the search | default |
| `N` | Repeat the search in the other direction | default |
| `*` | Search down for the word under the cursor | default |
| `#` | Search up for the word under the cursor | default |
| `f` | Jump forward to a character | default |
| `F` | Jump backward to a character | default |
| `t` | Jump forward to just before a character | default |
| `T` | Jump backward to just after a character | default |
| `;` | Repeat the last jump | default |
| `,` | Repeat the last jump in the other direction | default |

### Selection, copying and leaving

| Shortcut | Action | Type |
| --- | --- | --- |
| `Space` | Start a selection | default |
| `V` | Select the line | default |
| `v`, `Ctrl-v` | Turn rectangle selection on or off | default |
| `o` | Go to the other end of the selection | default |
| `Escape` | Clear the selection | default |
| `y` | Copy the selection to the system clipboard and leave | custom |
| `Enter`, `Ctrl-j` | Copy the selection to the system clipboard and leave | default |
| `D` | Copy to the end of the line and leave | default |
| `A` | Append the selection to the last buffer and leave | default |
| `r` | Refresh the content from the pane | default |
| `P` | Show or hide the position indicator | default |
| `q`, `Ctrl-c` | Leave copy mode | default |

## Mouse

These need no prefix. An app that asks for the mouse, such as Claude Code,
receives drags, double-clicks and wheel events itself.

### In a normal pane

| Shortcut | Action | Type |
| --- | --- | --- |
| Left click | Focus the pane and pass the click to the app | default |
| Left drag | Select text, which enters copy mode | default |
| Double-click | Select and copy the word | default |
| Triple-click | Select and copy the line | default |
| Wheel up | Scroll up: history in a shell, or the app itself when it is full-screen | custom |
| Wheel down | Scroll down in a full-screen app; does nothing in a shell | custom |

### On the status line

| Shortcut | Action | Type |
| --- | --- | --- |
| Left click on a window name | Go to that window | default |
| Left click on the session name | Open the session list popup, like `Ctrl-a` then `s` | custom |

### In copy mode

| Shortcut | Action | Type |
| --- | --- | --- |
| Left click | Focus the pane | default |
| Left drag | Select text | default |
| Release after a drag | Copy the selection and leave | default |
| Double-click | Copy the word and leave | default |
| Triple-click | Copy the line and leave | default |
| Wheel up | Scroll up 5 lines | default |
| Wheel down | Scroll down 5 lines | default |

## Agent list popup

These work inside the popup that `Ctrl-a` then `A` opens. They come from
`scripts/agent-list.sh`, not from tmux.

| Shortcut | Action | Type |
| --- | --- | --- |
| Any text | Filter the list | custom |
| `Enter` | Go to the selected agent | custom |
| `Ctrl-y` | Copy the agent's resume command | custom |
| `Alt-v` | Toggle the preview | custom |
| `Escape` | Close the popup | custom |

## Removed defaults

`tmux.conf` turns these tmux defaults off, so they do nothing here.

| Shortcut | What it did |
| --- | --- |
| `Ctrl-b` | Acted as the prefix |
| `Ctrl-b` after the prefix | Sent a literal `Ctrl-b` to the app |
| Wheel on the status line | Went to the previous or next window |
| Middle click on a pane | Pasted the most recent buffer |
| Right click on a pane, with or without `Alt` | Opened the pane menu |
| Right click on a window name, with or without `Alt` | Opened the window menu |
| Right click on the session name, with or without `Alt` | Opened the session menu |
| Drag on a pane border | Resized the pane |

## Not listed

- **Emacs copy mode keys**: tmux defines them, but they are inactive while
  `mode-keys` is `vi`.
- **Keys inside tmux's own lists**, such as the window tree: they are built into
  tmux and do not appear in `tmux list-keys`.

## Window and session list popups

These work inside the popups that `Ctrl-a` then `w` or `s` opens. They come
from `scripts/window-list.sh`, not from tmux.

| Shortcut | Action | Type |
| --- | --- | --- |
| Any text | Filter the list | custom |
| `Enter` | Go to the selected window or session | custom |
| `Alt-x` | Kill the selected window or session, after a `y/n` prompt | custom |
| `Alt-v` | Toggle the preview | custom |
| `Escape` | Close the popup | custom |
