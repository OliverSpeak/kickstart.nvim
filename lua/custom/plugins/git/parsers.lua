-- Formats with no tree-sitter parser, highlighted in neogit's diffs with one that reads
-- them correctly. There's no generic parser to fall back on: one that doesn't fit colours
-- worse than none (bash reads keyd's `capslock = overload(hyper, esc)` as a function
-- call), so only formats checked against real files are here, and the rest stay plain
local lookalike_parsers = {
  ghostty = 'ini', -- `key = value` lines and # comments. Opened files use Ghostty's own vim syntax
  tmux = 'bash', -- commands with flags, quoted strings and # comments
}

-- The vue parser reads code only inside <template>, <script> and <style> tags, which a
-- hunk usually starts below, so a hunk from the middle of <script> gets almost nothing
-- coloured. Guess the section from the hunk's lines instead. With section tags, vue if
-- each section in the hunk opens and closes in it; but it reads nothing of a section with
-- only one of its tags in the hunk (<script setup> and imports, or imports and </script>),
-- so then use the parser for whichever section most of the hunk's lines are in. Without,
-- vue for template lines (tags, attributes, {{ }}), which it reads without <template>
-- around them; css if every line is a selector, declaration or }; otherwise script, as
-- typescript, which reads plain JS too. Checked against b2c's .vue hunks
local section_parsers = { template = 'vue', script = 'typescript', style = 'css' }
local function vue_section_parser(source)
  -- Section tags start at the first column (nested <template>s in a template are indented)
  local section, has_tags, one_sided, before_tags = nil, false, false, 0
  local section_lines = { template = 0, script = 0, style = 0 }
  local lines = {}
  for line in source:gmatch '[^\n]+' do
    local opens, closes = line:match '^<(%a+)[%s>]', line:match '^</(%a+)>'
    if section_parsers[opens] then
      has_tags, one_sided, section = true, one_sided or section ~= nil, opens
    elseif section_parsers[closes] then
      if not has_tags then -- the hunk starts inside this section
        section_lines[closes] = before_tags
        one_sided = true
      end
      has_tags, section = true, nil
    elseif vim.trim(line) ~= '' then
      if section then
        section_lines[section] = section_lines[section] + 1
      elseif not has_tags then
        before_tags = before_tags + 1
      end
    end
    local text = vim.trim(line)
    -- Skip blank lines and comments, which are the same in all three
    if text ~= '' and not text:match '^//' and not text:match '^/?%*' and not text:match '^<!%-%-' then table.insert(lines, text) end
  end
  if has_tags then
    if not one_sided and not section then return 'vue' end
    local most = 'template'
    for name, count in pairs(section_lines) do
      if count > section_lines[most] then most = name end
    end
    return section_parsers[most]
  end
  for _, text in ipairs(lines) do
    -- A tag, the end of one, an interpolation, or an attribute: label="...", :prop="...",
    -- @click="...", v-if="..."
    if text:match '^</?%a' or text:match '^/?>' or text:match '^{{' or text:match '^[:@#]?%a[%w%-:.]*="' then return 'vue' end
  end
  for _, text in ipairs(lines) do
    local selector = text:match '{$' and not text:match '[=(]' and not text:match '^%a+%s' and not text:match '^[%w_$]+%s*:%s*{$'
    local declaration = text:match '^%-?%-?%a[%w%-]*%s*:%s*[^,{]+;$'
    if not (selector or declaration or text == '}') then return 'typescript' end
  end
  return #lines > 0 and 'css' or 'typescript'
end

return function(lang, source)
  if lookalike_parsers[lang] then return lookalike_parsers[lang] end
  if lang == 'vue' then return vue_section_parser(source) end
  -- JSON hunks are mostly members of an object whose braces are outside the hunk,
  -- which json's highlights leave uncoloured. json_fragment is the json parser with
  -- queries/json_fragment/highlights.scm, which colours those too. Registered on first
  -- use, as nvim-treesitter may still be installing the json parser at startup
  if lang == 'json' then
    if vim.treesitter.language.add 'json_fragment' then return 'json_fragment' end
    local parser = vim.api.nvim_get_runtime_file('parser/json.so', false)[1]
    return parser and vim.treesitter.language.add('json_fragment', { path = parser, symbol_name = 'json' }) and 'json_fragment' or lang
  end
  -- git_config only reads settings under a [section] header, which hunks usually start
  -- below: it takes the value of `key = syntax "#37282c"` for a section name and a
  -- comment. ini reads `key = value` lines anywhere, so use it unless the hunk's first
  -- line that isn't blank or a comment is a header, keeping git_config's colours for
  -- whole sections ([remote "origin"], trailing comments, numbers)
  if lang == 'git_config' then
    for line in source:gmatch '[^\n]+' do
      local text = vim.trim(line)
      if text ~= '' and not text:match '^[#;]' then return text:match '^%[' and lang or 'ini' end
    end
    return lang
  end
  -- Hunks rarely include the file's opening <?php, and the php parser reads everything
  -- before it as HTML, so use php_only unless the hunk's first PHP tag opens PHP
  if lang == 'php' then
    local open, close = source:find('<?', 1, true), source:find('?>', 1, true)
    return (open and (not close or open < close)) and 'php' or 'php_only'
  end
  return lang
end
