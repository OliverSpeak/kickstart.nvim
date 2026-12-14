vim.g.mapleader = ' '
vim.g.maplocalleader = ' '
vim.g.have_nerd_font = true

vim.o.number = true
vim.o.relativenumber = true
vim.o.mouse = 'a'
vim.o.showmode = false
vim.o.breakindent = true
vim.o.undofile = true
vim.o.ignorecase = true
vim.o.smartcase = true
vim.o.signcolumn = 'yes'
vim.o.updatetime = 250
vim.o.timeoutlen = 300
vim.o.splitright = true
vim.o.splitbelow = true
vim.o.list = true
vim.opt.listchars = { tab = '» ', trail = '·', nbsp = '␣' }
vim.o.inccommand = 'split'
vim.o.cursorline = true
vim.o.scrolloff = 10
vim.o.sidescrolloff = 8
vim.o.confirm = true

-- Defer clipboard provider detection until after startup.
vim.schedule(function() vim.o.clipboard = 'unnamedplus' end)

-- nvim only knows git config by its usual paths (.gitconfig, .git/config, ~/.config/git/*).
-- Files included from those, like dotfiles' git/delta.gitconfig, would otherwise be
-- guessed as plain `conf` when opened, and get no syntax highlighting in neogit's diffs,
-- which pick the language from the file name alone
vim.filetype.add { extension = { gitconfig = 'gitconfig' } }

-- Ghostty's config, with the paths from the ftdetect file Ghostty ships for vim. That's
-- an autocmd, so vim.filetype.match (which neogit's diffs use) doesn't see it, and it's
-- only on the runtimepath inside Ghostty. Opened files still get Ghostty's own syntax
vim.filetype.add {
  extension = { ghostty = 'ghostty' },
  pattern = { ['.*/ghostty/config'] = 'ghostty', ['.*%.ghostty/config'] = 'ghostty', ['.*/ghostty/themes/.*'] = 'ghostty' },
}

vim.diagnostic.config {
  update_in_insert = false,
  severity_sort = true,
  float = { border = 'rounded', source = 'if_many' },
  underline = { severity = { min = vim.diagnostic.severity.WARN } },
  virtual_text = true, -- Text shows up at the end of the line
  virtual_lines = false, -- Text shows up underneath the line, with virtual lines

  -- Auto open the float, so you can easily read the errors when jumping with `[d` and `]d`
  jump = {
    on_jump = function(_, bufnr)
      vim.diagnostic.open_float {
        bufnr = bufnr,
        scope = 'cursor',
        focus = false,
      }
    end,
  },
}
