-- Local adaptation of vis-modal retaining its MODES/STYLES interface and this
-- configuration's status modules.
require('vis')

local modal = {}
local ui = vis.ui
local COMMAND, SEARCH, UNFOCUSED = 'COMMAND', 'SEARCH', 'UNFOCUSED'
local states = {
  vis.modes.NORMAL,
  vis.modes.INSERT,
  vis.modes.VISUAL,
  vis.modes.REPLACE,
  vis.modes.VISUAL_LINE,
  vis.modes.OPERATOR_PENDING,
  COMMAND,
  SEARCH,
  UNFOCUSED,
}

local function pair(value)
  return { REGULAR = value, INVERTED = value }
end

local style_ids = {}
for _, state in ipairs(states) do
  style_ids[state] = {
    REGULAR = assert(ui:style_push()),
    INVERTED = assert(ui:style_push()),
  }
end

modal.MODES = {
  [vis.modes.NORMAL] = 'NORMAL',
  [vis.modes.INSERT] = 'INSERT',
  [vis.modes.VISUAL] = 'VISUAL',
  [vis.modes.REPLACE] = 'REPLACE',
  [vis.modes.VISUAL_LINE] = 'V-LINE',
  [vis.modes.OPERATOR_PENDING] = 'NORMAL',
  [COMMAND] = COMMAND,
  [SEARCH] = SEARCH,
}

modal.STYLES = {
  [vis.modes.NORMAL] = pair('fore:#1a1b26,back:#7aa2f7'),
  [vis.modes.INSERT] = pair('fore:#1a1b26,back:#9ece6a'),
  [vis.modes.VISUAL] = pair('fore:#1a1b26,back:#bb9af7'),
  [vis.modes.REPLACE] = pair('fore:#1a1b26,back:#f7768e'),
  [vis.modes.VISUAL_LINE] = pair('fore:#1a1b26,back:#bb9af7'),
  [vis.modes.OPERATOR_PENDING] = pair('fore:#1a1b26,back:#7aa2f7'),
  [COMMAND] = pair('fore:#1a1b26,back:#ff9e64'),
  [SEARCH] = pair('fore:#1a1b26,back:#7dcfff'),
  [UNFOCUSED] = pair('fore:#1a1b26,back:#e0af68'),
}

modal.separator_left = '  '
modal.separator_right = ' · '
modal.modules_left = { 'mode', 'file' }
modal.modules_right = { 'flags', 'syntax', 'percent', 'progress' }

local modules = {}

function modules.mode(context)
  local mode = modal.MODES[context.state]
  if context.focused and mode and mode ~= '' then
    table.insert(context.parts, ' ' .. mode .. ' ')
  end
end

function modules.file(context)
  local win = context.win
  local file = (win.file.name or '[No Name]'):gsub('^/home/%w+/', '~/')
    .. (win.file.modified and ' [+]' or '')
    .. (vis.recording and ' @' or '')
  context.file_part = file
  table.insert(context.parts, file)
end

function modules.syntax(context)
  local syntax = context.win.syntax
  if syntax and syntax ~= '' then table.insert(context.parts, syntax) end
end

function modules.flags(context)
  if vis.input_queue and vis.input_queue ~= '' then
    table.insert(context.parts, vis.input_queue)
  elseif vis.count then
    table.insert(context.parts, vis.count)
  end
end

function modules.percent(context)
  local file, selection = context.win.file, context.win.selection
  local position = selection and selection.pos or 0
  table.insert(context.parts, (file.size == 0 and 0 or math.ceil(position / file.size * 100)) .. '%')
end

function modules.progress(context)
  local selection = context.win.selection
  table.insert(context.parts, (selection and selection.line or 1) .. ', ' .. (selection and selection.col or 1))
end

local function current_state(win)
  if vis.command_prompt_active and vis.command_prompt_active(win) then return COMMAND, true end
  if vis.search_prompt_active and vis.search_prompt_active(win) then return SEARCH, true end
  return vis.mode, vis.win == win
end

local function build(win, names, state, focused)
  local context = { win = win, state = state, focused = focused, parts = {} }
  for _, name in ipairs(names) do
    local module = modules[name]
    if module then module(context) else vis:message('unknown modal module: ' .. name) end
  end
  return context
end

vis.events.subscribe(vis.events.WIN_STATUS, function(win)
  local state, focused = current_state(win)
  local left = build(win, modal.modules_left, state, focused)
  local right = build(win, modal.modules_right, state, focused)
  local status_left = table.concat(left.parts, modal.separator_left) .. ' '
  win:status(status_left, ' ' .. table.concat(right.parts, modal.separator_right) .. ' ')

  local style_state = focused and state or UNFOCUSED
  local styles, ids = assert(modal.STYLES[style_state]), assert(style_ids[style_state])
  ui:style_define(ids.REGULAR, styles.REGULAR)
  ui:style_define(ids.INVERTED, styles.INVERTED)
  for column = 0, win.width - 1 do
    win:style_pos(ids.REGULAR, column, win.height - 1)
  end

  local first = left.file_part and status_left:find(left.file_part, 1, true)
  if first then
    for column = first - 1, first + #left.file_part - 2 do
      win:style_pos(ids.INVERTED, column, win.height - 1)
    end
  end
end)

return modal
