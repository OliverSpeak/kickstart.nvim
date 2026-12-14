# Oliver’s Neovim configuration

My daily setup for Laravel, Blade, Vue, Svelte, TypeScript and Lua on macOS.
It started as a fork of [kickstart.nvim](https://github.com/nvim-lua/kickstart.nvim)
and uses Neovim’s built-in `vim.pack`. See the [MIT licence](LICENSE.md).

## Getting started

Tested with Neovim 0.13.0. Install Git, Make, a C compiler, curl, tar, unzip,
the Tree-sitter CLI (0.26.1 or newer), ripgrep, fd, Node.js and npm.
Select a Nerd Font Mono in the terminal for icons and statusline separators.

To try the configuration alongside an existing setup, use a separate app name.

```sh
git clone https://github.com/OliverSpeak/kickstart.nvim.git ~/.config/nvim-oliver
NVIM_APPNAME=nvim-oliver nvim
```

For a regular installation, use `~/.config/nvim` as the destination if it’s
available and start `nvim` normally. On first launch, approve plugin installation
and let Mason and Tree-sitter finish downloading tools and parsers. Run
`:checkhealth custom` to check prerequisites and `:Mason` to inspect installed tools.

Start `nvim` in a project directory for the dashboard, recent files and Git
summary. Use `nvim .` to open that directory in Oil.

## Everyday keys

Space is the leader. Press it and pause to see available commands.

| Keys | Action |
| --- | --- |
| `-` | Open the parent directory in Oil. Use `:w` to review filesystem edits. |
| `Space Space` | Switch buffers |
| `Space sf`, `Space sa` | Find files, or include ignored files while skipping dependency directories |
| `Space sg`, `Space sR` | Search the project, or open search and replace |
| `Space sn` | Find a file in this configuration |
| `s`, `S` | Jump with Flash, or select a syntax node |
| `gsa`, `gsd`, `gsr` | Add, delete or replace surrounding characters |
| `grd`, `grr`, `grn`, `gra` | Go to definition, find references, rename or run a code action |
| `Space q`, `Space th` | Open the diagnostic location list or toggle inlay hints in this buffer |
| `Space f` | Format the buffer or visual selection |
| `Space gg`, `Space gc` | Open Neogit status or commit |
| `Space gd`, `Space gm` | Review working tree changes or compare from the merge base with the default branch |
| `Space gh`, `Space gH` | Show file or selected-line history, or repository history |
| `Space gb`, `Space gs` | Inspect the commit behind a line or toggle a diff against the saved file |
| `[c`, `]c`, `Space hp` | Previous change, next change or hunk preview |
| `Space Ss`, `Space Sl`, `Space Sd` | Save, load or delete a session |

`Space gm` prefers `origin/HEAD`, then a sole remote default, then `main` or
`master` on origin or locally. Use `:CodeDiff develop...` to choose a different base.

Sessions use the working directory’s name and a short hash of its path.
The active session is saved on exit. Older sessions are still listed under their
original names.

## Language tools

Formatting is manual. Conform uses StyLua for Lua, Pint for PHP,
blade-formatter for Blade and Prettier for JS, TS, JSX, TSX, Vue, Svelte, CSS
and JSON. It falls back to LSP formatting when no configured formatter is available.
Use `:ConformInfo` to see which executable a buffer will use.

Install Pint and Oxlint in projects that use them. Prettier prefers the project’s
version and falls back to Mason’s. Vue uses both VTSLS and the Vue language server.
Tailwind looks for project configuration, installed packages or dependency
declarations. A Git repository alone won’t start it.

## Where to make changes

- [init.lua](init.lua) loads [options](lua/custom/options.lua), [keymaps](lua/custom/keymaps.lua),
  [autocommands](lua/custom/autocmds.lua) and [package build hooks](lua/custom/packages.lua).
- [Plugin order](lua/custom/plugins/init.lua) is explicit. Add a module here after its dependencies.
- [LSP and Mason](lua/custom/plugins/lsp.lua), [web servers](lua/custom/plugins/webdev.lua),
  [formatters](lua/custom/plugins/formatting.lua) and [parsers](lua/custom/plugins/treesitter.lua)
  control language support.
- [Palette](lua/custom/palette.lua) supplies Sonokai, Flash, Neogit and the statusline.
- [Git modules](lua/custom/plugins/git/init.lua) separate Gitsigns, CodeDiff, DiffOrig and Neogit.
  Check the [plugin patches](lua/custom/plugins/git/patches.lua) after updating Neogit
  or CodeDiff. They handle saved popup settings, repository refreshes and large diffs.

## Updates and checks

Run `:lua vim.pack.update()` and review the changes. Use `:write` to apply or
`:quit` to cancel. Restart Neovim and review [nvim-pack-lock.json](nvim-pack-lock.json)
before committing it. The lockfile covers plugins. Mason packages and Tree-sitter
parsers are installed separately.

Run these commands from the installed configuration directory. If using the
separate installation above, prefix the Neovim command with `NVIM_APPNAME=nvim-oliver`.

```sh
stylua --check .
nvim --headless -n -i NONE -c 'luafile tests/startup.lua' -c 'cquit 1'
```

The startup test checks the loaded configuration, keymaps, commands and language
settings. It exits before background tool installations finish. GitHub Actions
runs both checks on pull requests and pushes to `master`.
