require('vis')

-- Global options and per-window defaults. EditorConfig loads later and may
-- override indentation settings for individual files.
vis.options.autoindent = true
vis.options.shell = '@shell@'
local window_options = {
  'tabwidth 4',
  'numbers true',
  'relativenumbers true',
  'showspaces false',
  'showtabs false',
  'expandtab true',
  'cursorline true',
}
vis.events.subscribe(vis.events.WIN_OPEN, function()
  for _, option in ipairs(window_options) do vis:command('set ' .. option) end
end)

-- Use the Windows clipboard for plain yank and put operations. An explicitly
-- selected register (for example, "ay or "ap) still takes precedence.
local function clipboard_action(action)
  return function()
    if vis.register == '"' then vis.register = '+' end
    vis:feedkeys(action)
  end
end
local clipboard_actions = {
  y = '<vis-operator-yank>',
  p = '<vis-put-after>',
  P = '<vis-put-before>',
}
for key, action in pairs(clipboard_actions) do
  local mapping = clipboard_action(action)
  vis:map(vis.modes.NORMAL, key, mapping)
  vis:map(vis.modes.VISUAL, key, mapping)
end
vis:map(vis.modes.NORMAL, ' fm', function()
  vis:command('open .')
  vis:feedkeys('<C-w>k')
  vis:command('wq!')
end, '')

-- Command and search prompts are internal insert-mode windows. The patched
-- parent property identifies their owning file window without replacing native
-- prompt bindings.
function vis.prompt_kind(win)
  local prompt = vis.win
  if not prompt or prompt.parent ~= win or vis.mode ~= vis.modes.INSERT then
    return
  end
  local line = prompt.selection and prompt.selection.line
  local text = line and prompt.file.lines[line]
  local prefix = text and text:sub(1, 1)
  if prefix == ':' then return 'command' end
  if prefix == '/' or prefix == '?' then return 'search' end
end

function vis.command_prompt_active(win)
  return vis.prompt_kind(win) == 'command'
end

function vis.search_prompt_active(win)
  return vis.prompt_kind(win) == 'search'
end

require('plugins/vis-editorconfig-options')

local cursormode = require('plugins/vis-cursormode')
cursormode.styles = {
  normal = 'fore:#1a1b26,back:#7aa2f7',
  visual = 'fore:#1a1b26,back:#bb9af7,underlined',
  command = 'fore:#1a1b26,back:#ff9e64,underlined',
  search = 'fore:#1a1b26,back:#7dcfff,underlined',
  insert = 'fore:#1a1b26,back:#9ece6a,underlined',
  replace = 'fore:#1a1b26,back:#f7768e,underlined',
}

require('plugins/vis-modal')
require('plugins/vis-backspace')

local state_home = os.getenv('XDG_STATE_HOME')
if not state_home or state_home == '' then
  state_home = (os.getenv('HOME') or '.') .. '/.local/state'
end
local state_dir = state_home .. '/vis'
local function shell_quote(value)
  return "'" .. value:gsub("'", "'\"'\"'") .. "'"
end
os.execute('@stateInstall@ -d -m 0700 -- ' .. shell_quote(state_dir))

local cursors = require('plugins/vis-cursors')
cursors.path = state_dir .. '/cursors.csv'
cursors.ignore = {
  'COMMIT_EDITMSG$',
  'git%-rebase%-todo$',
  '^/nix/store/',
  '^/tmp/',
}

local format = require('plugins/vis-format')
format.formatters.nix = format.stdio_formatter('@nixfmt@ -')
format.formatters.bash = format.stdio_formatter('@shfmt@')
vis:map(vis.modes.NORMAL, ' f', format.apply, 'Format the current file')

local spellcheck = require('plugins/vis-spellcheck')
local aspell_personal = shell_quote(state_dir .. '/aspell.en.pws')
local aspell_replacements = shell_quote(state_dir .. '/aspell.en.prepl')
local aspell_files = ' --personal=' .. aspell_personal .. ' --repl=' .. aspell_replacements
spellcheck.cmd = '@aspell@ pipe -l %s' .. aspell_files
spellcheck.list_cmd = '@aspell@ list -l %s' .. aspell_files
spellcheck.default_lang = 'en_US'
spellcheck.spelling_autoenable = true
spellcheck.typo_style = 'fore:#f7768e,underlined'

require('plugins/vis-title')

vis.events.subscribe(vis.events.INIT, function()
  vis.options.changecolors = false
  vis:command('set theme tokyonight')
end)

local lspc = require('plugins/vis-lspc')
lspc.ls_map.nix = {
  name = 'nixd',
  cmd = '@nixd@',
  roots = { 'flake.nix', '.git' },
  settings = {
    nixd = {
      nixpkgs = { expr = 'import @nixpkgs@ { }' },
      formatting = { command = { '@nixfmt@' } },
    },
  },
}
lspc.ls_map.markdown = {
  name = 'marksman',
  cmd = '@marksman@ server',
  roots = { '.marksman.toml', '.git' },
}
lspc.ls_map.bash.cmd = '@bashLanguageServer@ start'
lspc.diagnostic_styles = {
  error = 'fore:#f7768e,underlined',
  warning = 'fore:#e0af68,underlined',
  information = 'fore:#7dcfff,underlined',
  hint = 'fore:#73daca,underlined',
}

-- Load last so LSP and mode plugins reserve their long-lived style IDs first.
local colorizer = require('plugins/vis-colorizer')
colorizer.three = false
colorizer.six = true
