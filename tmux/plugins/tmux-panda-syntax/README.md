# panda-vivid-tmux

A standalone tmux status-bar plugin: Panda Theme palette, rounded
powerline-style pill segments, Nerd Font glyphs.

## Layout

- **Row 1 (top):** centered window/tab list — filled pill segments,
  vivid green solid block on the active tab
- **Row 2 (directly under row 1):** hostname pinned **left**;
  prefix-highlight indicator, clock-icon date/time, and a session-name
  chip, all **right**-aligned

> **Layout caveat:** tmux cannot pin one status row to the top and
> another to the physical bottom of the terminal in the same session —
> rows must be contiguous. Confirmed directly with the tmux maintainers:
> https://github.com/orgs/tmux/discussions/3921. Both rows here are
> anchored at the top; row 2 sits immediately beneath row 1.

## What changed from the "Panda Vivid" theme draft

- Added a clock glyph () before the date/time, and switched the
  format to `%a %m/%d %H:%M` → e.g. `Sun 07/05 02:44`
- Added a tab glyph before the window name:  on inactive tabs,
   on the active tab
- Every pill segment is now properly wrapped with powerline connectors:
  `` (U+E0B2) as the opening edge, `` (U+E0B0) as the closing edge —
  each glyph's foreground matches the color of the pill it's
  connecting *to*, and its background matches the color behind it
  (the row background), so the transition reads as one continuous
  shape rather than a hard color cut
- Hostname moved to the **left** side of row 2, capped with a soft
  connector (`` U+E0CC) whose foreground matches the hostname pill's
  own background color

## Requirements

- tmux **3.2+** (`status 2`, `status-format[]`, `#[align=]`)
- `default-terminal` set to a 256-color/truecolor term — e.g.
  `set -g default-terminal "tmux-256color"` (you already have this)
- A Nerd Font patched font — you're using Operator Mono +
  operator-mono-lig + Nerd Fonts, so all glyphs above will render

## Installing as a TPM plugin

1. Copy this folder into your tmux plugins directory as its own plugin:

   ```bash
   cp -r panda-vivid-tmux ~/.tmux/plugins/panda-vivid-tmux
   ```

2. In `~/.tmux.conf`, replace the old `kyau-tmux` plugin lines:

   ```tmux
   # remove these two lines:
   #   set -g @plugin 'kyau-tmux'
   #   set -g @kyau_tmux_no_patched_font "1"
   # add this instead:
   set -g @plugin 'panda-vivid-tmux'
   ```

   TPM loads any directory under `~/.tmux/plugins/` that has a matching
   `set -g @plugin` entry and an executable `*.tmux` file at its root —
   both are already in place here.

3. Reload TPM: `prefix + I` (capital I), or just reload your config
   directly since this plugin has no external dependencies to fetch:

   ```bash
   tmux source-file ~/.tmux.conf
   ```

## Installing without TPM (direct source)

If you'd rather not register it as a TPM plugin, just source the
`.conf` file directly from `~/.tmux.conf`:

```tmux
source-file ~/.tmux/plugins/panda-vivid-tmux/panda-vivid.conf
```

## Files

- `panda-vivid.tmux` — plugin entrypoint (what TPM runs on load)
- `panda-vivid.conf` — all status-bar styling, colors, and formats

## Customizing

All colors and glyphs are declared as local shell variables at the top
of `panda-vivid.conf` — edit those in one place rather than hunting
through the format strings:

```bash
panda_bg="#292a2b"
panda_green="#19f9d8"
# ...
nf_pill_open=""
nf_tab_active=""
nf_clock=""
```
