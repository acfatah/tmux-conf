#!/usr/bin/env bash
# View a markdown file in the terminal: mdv <file> [width]
# Headings take their look from the glow style; without it, from Bun.

set -euo pipefail
file=${1:?usage: mdv <file> [width]}
cols=${2:-$(tput cols)}
(( cols > 80 )) && cols=80

# shellcheck disable=SC2016  # the single quotes hold JavaScript, not shell
bun -e '
  const [file, cols, stylePath] = process.argv.slice(1)
  const text = await Bun.file(file).text()
  const out = Bun.markdown.ansi(text, { columns: +cols, colors: true })
  const styleFile = Bun.file(stylePath)
  const style = (await styleFile.exists()) ? await styleFile.json() : null

  // A glow color, "#rrggbb" or a 256-color number, as an SGR sequence.
  const sgr = (color, base) => {
    if (!color) return ""
    const rgb = /^#(..)(..)(..)$/.exec(color)
    const code = rgb ? `2;${rgb.slice(1).map(h => parseInt(h, 16)).join(";")}` : `5;${color}`
    return `\x1b[${base};${code}m`
  }

  // Bun opens a heading with bold and a color of its own per level, and
  // repeats that pair after inline styles. A bold link opens like an h5,
  // but with an underline right after.
  const LEVEL = { 35: 1, 36: 2, 33: 3, 32: 4, 34: 5, 37: 6 }
  const HEADING = /^((?:\x1b\[38;5;242m│ \x1b\[39m| )*)\x1b\[1m\x1b\[(3[2-7])m(?!\x1b\[4m)([^]*?)\x1b\[0m$(?:\n.*\x1b\[2m[═─]+\x1b\[0m$)?/gm

  const restyle = (match, indent, color, body) => {
    const level = LEVEL[color]
    const s = { ...style.heading, ...style[`h${level}`] }
    const open = (s.bold ? "\x1b[1m" : "") + sgr(s.color, 38) + sgr(s.background_color, 48)
    const prefix = s.prefix ?? ""
    // A suffix may hold a rule on its own line, as the h2 one does.
    const [suffix, rule] = (s.suffix ?? "").split("\n")
    const width = Math.max(1, +cols - Bun.stringWidth(indent))
    const room = Math.max(1, width - Bun.stringWidth(prefix + suffix))

    const again = new RegExp(`\\x1b\\[1m\\x1b\\[${color}m(?!\\x1b\\[4m)`, "g")
    const lines = Bun.wrapAnsi(body.replace(again, open), room)
      .split("\n")
      .map(line => `${indent}${open}${prefix}${line}${open}${suffix}\x1b[0m`)
    if (rule) lines.push(`${indent}${open}${rule.slice(0, width)}\x1b[0m`)
    return lines.join("\n")
  }

  console.log(style ? out.replace(HEADING, restyle) : out)
' "$file" "$cols" "$HOME/.config/nvim/glow-style.json" | less -R
