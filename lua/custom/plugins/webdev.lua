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
