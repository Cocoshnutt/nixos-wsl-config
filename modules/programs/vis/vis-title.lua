require('vis')

local function clean(title)
  title = (title or '[No Name]'):gsub('%c', '?')
  return title:match('([^/]+)$') or title
end

local function set(title)
  io.stderr:write('\27]2;vis ' .. clean(title) .. '\7')
  io.stderr:flush()
end

vis.events.subscribe(vis.events.INIT, function() print('\27[22;2t') end)
vis.events.subscribe(vis.events.WIN_OPEN, function(win) set(win.file.name) end)
vis.events.subscribe(vis.events.FILE_SAVE_POST, function(file) set(file.name) end)
vis.events.subscribe(vis.events.QUIT, function() print('\27[23;2t') end)
