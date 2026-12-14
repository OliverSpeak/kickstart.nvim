vim.pack.add { { src = 'https://github.com/nvim-treesitter/nvim-treesitter', version = 'main' } }

-- Embedded languages and Neogit diff fragments don't trigger their own FileType
-- events. Install their parsers up front and keep on-demand installs for other files.
require('nvim-treesitter').install {
  'bash',
  'blade',
  'c',
  'css',
  'diff',
  'git_config',
  'html',
  'ini',
  'javascript',
  'json',
  'lua',
  'luadoc',
  'markdown',
  'markdown_inline',
  'php',
  'php_only',
  'query',
  'svelte',
  'tsx',
  'typescript',
  'vim',
  'vimdoc',
  'vue',
}

---@param buf integer
---@param language string
local function treesitter_try_attach(buf, language)
  -- The file may have closed or changed language while the parser installed.
  if not vim.api.nvim_buf_is_loaded(buf) or vim.treesitter.language.get_lang(vim.bo[buf].filetype) ~= language then return end

  if not vim.treesitter.language.add(language) then return end
  vim.treesitter.start(buf, language)

  local has_indent_query = vim.treesitter.query.get(language, 'indents') ~= nil
  if has_indent_query then vim.bo[buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()" end
end

local available_parsers = require('nvim-treesitter').get_available()
vim.api.nvim_create_autocmd('FileType', {
  callback = function(args)
    local buf, filetype = args.buf, args.match

    local language = vim.treesitter.language.get_lang(filetype)
    if not language then return end

    local installed_parsers = require('nvim-treesitter').get_installed 'parsers'

    if vim.tbl_contains(installed_parsers, language) then
      -- Enable the parser if it is already installed
      treesitter_try_attach(buf, language)
    elseif vim.tbl_contains(available_parsers, language) then
      -- If a parser is available in `nvim-treesitter`, auto-install it and enable it after the installation is done
      require('nvim-treesitter').install(language):await(function() treesitter_try_attach(buf, language) end)
    else
      -- Try to enable treesitter features in case the parser exists but is not available from `nvim-treesitter`
      treesitter_try_attach(buf, language)
    end
  end,
})
