# normie.nvim

normie.nvim lets you use Neovim with the mouse the way you would use a desktop editor. Files stay in insert mode, so typing always types. You click to place the cursor and drag to select, and typing replaces the selection. Every common action sits behind a button or a right-click.

When you want Vim back, press F2 or click the mode label. The label then shows the exact Vim mode (NORMAL, INSERT, VISUAL and so on) until you switch back to Normie mode.

## What it adds

- A bar at the bottom, holding the mode label and buttons for a command menu, the file tree, search, code actions, formatting, undo and redo. Buttons that cannot act right now are dimmed, and buttons whose supporting plugin is missing are left out.
- Open files shown as tabs at the top. Click one to switch to it, click its cross or middle-click it to close it, and click the plus after the last tab for an empty file. A file with unsaved changes stays open in its tab while you look at another one.
- Drag a tab, or a file from nvim-tree, over a window to open it there. Dropping it near an edge of the window opens it in a split on that side, and a pink overlay shows where it will land.
- A right-click menu that changes with what is under the mouse. On a selection it offers Cut, Copy, Paste, Delete and Select all. With a language server attached it adds Go to definition, Find references, Rename symbol and Fix or refactor, plus Show problem on a line with a diagnostic and Open link on a URL.
- Choices from `vim.ui.select`, such as code actions, open as a menu at the mouse.
- A scrollbar you can press anywhere to jump and drag to scroll. Dragging never selects text, even when the pointer drifts off the bar.
- Ctrl+C, Ctrl+X, Ctrl+V, Ctrl+Z, Ctrl+Y, Ctrl+A and Ctrl+S do what they do everywhere else, and Ctrl+click goes to a definition.

## Requirements

You need Neovim 0.12 (the plugin has not been tried on older versions) and a terminal with mouse support. The icons come from a [Nerd Font](https://www.nerdfonts.com).

## Install

With Neovim's built-in package manager:

```lua
vim.pack.add({ "https://github.com/inayayousfi/normie.nvim" })
require("normie").setup()
```

With [lazy.nvim](https://github.com/folke/lazy.nvim):

```lua
{ "inayayousfi/normie.nvim", lazy = false, opts = {} }
```

Call `setup` after the plugins it works with have been set up, so it can find them.

## Plugins it works with

normie.nvim works on its own, and it uses these plugins when they are installed:

| Plugin | What it does here | Without it |
| --- | --- | --- |
| [satellite.nvim](https://github.com/lewis6991/satellite.nvim) | draws the scrollbar, with marks for diagnostics, Git changes and search matches | normie.nvim draws a plain scrollbar |
| [nvim-tree.lua](https://github.com/nvim-tree/nvim-tree.lua) | the Files button, and a single click opens a file | Neovim's built-in explorer (`:Lexplore`), or no button |
| [fff.nvim](https://github.com/dmtrKovalenko/fff.nvim), telescope.nvim, fzf-lua or snacks.nvim | the Search button | no Search button |
| [conform.nvim](https://github.com/stevearc/conform.nvim) | the Format button | the language server formats |
| [blink.cmp](https://github.com/Saghen/blink.cmp) | Escape closes its menu | |
| [auto-save.nvim](https://github.com/Pocco81/auto-save.nvim) | the Menu button turns automatic saving on and off | |
| [mason.nvim](https://github.com/mason-org/mason.nvim) | the Menu button opens Mason | |

## Options

These are the defaults:

```lua
require("normie").setup({
  start_in_normie = true,   -- start in Normie mode rather than Vim mode
  toggle_key = "<F2>",      -- switches Normie and Vim mode; false for none
  shortcuts = true,         -- Ctrl+C, X, V, Z, Y, A and S
  tabs = true,              -- open files as tabs at the top
  drag = true,              -- drag tabs and tree files into windows and splits
  bar = true,               -- the bottom bar
  context_menu = true,      -- the right-click menu
  ui_select = true,         -- vim.ui.select as a menu at the mouse
  scrollbar = true,         -- the scrollbar you can drag
  format_on_leave = false,  -- format and save a file when leaving it
  integrations = { nvim_tree = true, fff = true },
})
```

`setup` turns on the mouse and sets `mousemodel`, `selectmode` and `keymodel` so that dragging selects like it does in other editors. It also gives menus a rounded border through `pumborder` when that option is empty. The bar replaces `statusline` and sets `laststatus` to 3, and the tabs replace `tabline` and turn on `hidden`.

The colors are highlight groups whose names start with `Normie`, such as `NormieBar`, `NormieModeNormie` or `NormieScrollThumb`, and a color scheme or your own `nvim_set_hl` call can override any of them. `:help normie` lists them all.

`:Normie` switches between Normie mode and Vim mode.

## License

MIT
