-- Language servers for Laravel / PHP / TypeScript / Vue / Svelte / Tailwind
-- See `:help lspconfig-all` for each server's options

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

-- lspconfig falls back to .git for Tailwind v4, which starts a workspace watcher
-- even for a README in an unrelated repo. Check the package manifest for v4.
vim.lsp.config('tailwindcss', {
  root_dir = function(buf, on_dir)
    local util = require 'lspconfig.util'
    local file = vim.api.nvim_buf_get_name(buf)
    local markers = { 'node_modules/tailwindcss' }
    for _, ext in ipairs { 'js', 'cjs', 'mjs', 'ts', 'cts', 'mts' } do
      table.insert(markers, 'tailwind.config.' .. ext)
      table.insert(markers, 'postcss.config.' .. ext)
      table.insert(markers, 'theme/static_src/tailwind.config.' .. ext)
    end
    util.insert_package_json(markers, 'tailwindcss', file)
    util.root_markers_with_field(markers, { 'mix.lock', 'Gemfile.lock' }, 'tailwind', file)
    -- Stop at the repository boundary without accepting it as a project marker.
    table.insert(markers, '.git')
    local marker = vim.fs.find(markers, { path = vim.fs.dirname(file), upward = true })[1]
    if marker and vim.fs.basename(marker) ~= '.git' then
      local root = vim.fs.dirname(marker)
      if vim.fs.basename(root) == 'node_modules' then root = vim.fs.dirname(root) end
      on_dir(root)
    end
  end,
})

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
