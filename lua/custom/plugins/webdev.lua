-- Language servers for Laravel / PHP / TypeScript / Vue / Svelte / Tailwind
-- See `:help lspconfig-all` for each server's options

-- Install the servers and formatters with Mason if they're missing
local mason_packages = {
  'intelephense',
  'vtsls',
  'vue-language-server',
  'svelte-language-server',
  'tailwindcss-language-server',
  'eslint-lsp',
  'prettier', -- fallback for files outside a project that has its own
  'blade-formatter',
}
local registry = require 'mason-registry'
registry.refresh(function()
  for _, name in ipairs(mason_packages) do
    local package = registry.get_package(name)
    if not package:is_installed() then package:install() end
  end
end)

-- vtsls handles TypeScript inside .vue files via the Vue TypeScript plugin,
-- while vue_ls handles the template and style sections ("hybrid mode")
-- See https://github.com/vuejs/language-tools/wiki/Neovim
local vue_plugin = {
  name = '@vue/typescript-plugin',
  location = vim.fn.expand '$MASON/packages' .. '/vue-language-server/node_modules/@vue/language-server',
  languages = { 'vue' },
  configNamespace = 'typescript',
  enableForWorkspaceTypeScriptVersions = true, -- also load the plugin when using the project's own TypeScript
}

-- Likewise, so TypeScript and JavaScript files can import .svelte files; without it,
-- each import is an error ("Cannot find module"). The svelte server handles the .svelte
-- files themselves. It comes with that server
local svelte_plugin = {
  name = 'typescript-svelte-plugin',
  location = vim.fn.expand '$MASON/packages' .. '/svelte-language-server/node_modules/typescript-svelte-plugin',
  enableForWorkspaceTypeScriptVersions = true,
}

vim.lsp.config('vtsls', {
  settings = {
    vtsls = {
      tsserver = {
        globalPlugins = { vue_plugin, svelte_plugin },
      },
    },
  },
  filetypes = { 'typescript', 'javascript', 'javascriptreact', 'typescriptreact', 'vue' },
})

-- Formatters for `<leader>f`. pint and prettier prefer the project's own copy
-- (vendor/bin/pint, node_modules/.bin/prettier), so they follow its pint.json and
-- .prettierrc; prettier falls back to Mason's copy elsewhere. Blade templates
-- (*.blade.php) are their own filetype, so pint never sees them; blade-formatter reads
-- a project's .bladeformatterrc
-- Extends the table directly as calling conform's setup() again would clear kickstart's format-on-save
local formatters_by_ft = require('conform').formatters_by_ft
formatters_by_ft.php = { 'pint' }
formatters_by_ft.blade = { 'blade-formatter' }
for _, filetype in ipairs { 'vue', 'svelte', 'javascript', 'typescript', 'javascriptreact', 'typescriptreact', 'css', 'json' } do
  formatters_by_ft[filetype] = { 'prettier' }
end

-- intelephense's rename and code actions need a licence (https://intelephense.com);
-- swap for 'phpactor' for a free alternative
vim.lsp.enable { 'intelephense', 'vtsls', 'vue_ls', 'svelte', 'tailwindcss' }

-- Linters. Each only starts in projects set up for it: eslint needs an ESLint config
-- file, oxlint an .oxlintrc.json / oxlint.config.ts or `oxlint` in package.json. A
-- project with both gets both. oxlint runs the project's own node_modules/.bin/oxlint,
-- so only eslint's server comes from Mason. `:LspEslintFixAll` / `:LspOxlintFixAll`
-- apply all automatic fixes
vim.lsp.enable { 'eslint', 'oxlint' }

-- Without this, lspconfig's oxlint tries to start (and errors) in every JS/TS project
vim.lsp.config('oxlint', { workspace_required = true })

-- Treesitter only auto-installs a file's own parser, not the languages embedded in it,
-- so install CSS up front for Vue and Svelte <style> blocks
require('nvim-treesitter').install { 'svelte', 'css' }
