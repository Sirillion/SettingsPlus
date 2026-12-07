-- /splus watch: finds out which CVars each option in the game's own graphics menu writes.
--
-- While watching, every CVar is read a few times a second and every change is written down,
-- grouped by the moment it happened. Move one slider in the game's menu, and the group it makes
-- shows the menu's own CVar (graphicsViewDistance and so on) together with the CVars it set.
-- Watching only reads. /splus watch undo afterwards puts back what the menu changed; it never
-- touches CVars stored on the server or locked, and sets only values the CVars had before.
local _, SP = ...

local PERIOD = 0.2
local ticker, names, last, store, started

local function cvarType()
  local enum = Enum and Enum.ConsoleCommandType
  return (enum and enum.Cvar) or 0
end

local function read(name)
  local ok, v = pcall(SP.GetCVar, name)
  if ok then return v end
end

local function snapshot()
  local t = {}
  for _, name in ipairs(names) do t[name] = read(name) end
  return t
end

local function isMenuCVar(name)
  local n = name:lower()
  return n:find("^graphics") or n:find("^raidgraphics")
end

local function tick()
  local changes
  for _, name in ipairs(names) do
    local v = read(name)
    if v ~= last[name] then
      changes = changes or {}
      changes[#changes + 1] = { cvar = name, from = last[name], to = v }
      last[name] = v
    end
  end
  if not changes then return end
  table.sort(changes, function(a, b)
    local ma, mb = isMenuCVar(a.cvar) and 0 or 1, isMenuCVar(b.cvar) and 0 or 1
    if ma ~= mb then return ma < mb end
    return a.cvar:lower() < b.cvar:lower()
  end)
  local batch = { t = math.floor((GetTime() - started) * 10 + 0.5) / 10, changes = changes }
  table.insert(store.batches, batch)

  local menu = {}
  for _, c in ipairs(changes) do
    if isMenuCVar(c.cvar) then menu[#menu + 1] = ("%s %s>%s"):format(c.cvar, tostring(c.from), tostring(c.to)) end
  end
  SP:Print("%d change(s)%s", #changes, #menu > 0 and (": " .. table.concat(menu, ", ")) or "")
end

function SP:WatchStart()
  if ticker then
    self:Print("Already watching. /splus watch stop to end.")
    return
  end
  local list = SP.GetAllCommands()
  if type(list) ~= "table" then
    self:Print("This client gives no list of console commands; watch not possible.")
    return
  end
  names = {}
  local wanted = cvarType()
  for _, c in ipairs(list) do
    if c.command and c.commandType == wanted and read(c.command) ~= nil then names[#names + 1] = c.command end
  end
  last = snapshot()
  started = GetTime()
  local version, build = GetBuildInfo()
  store = {
    when = date("%Y-%m-%d %H:%M"),
    client = tostring(version) .. "." .. tostring(build),
    addon = SP.version,
    batches = {},
  }
  self.db.watch = store
  -- Copy, so the ticker's running values do not change what "before" holds.
  local before = {}
  for k, v in pairs(last) do before[k] = v end
  store.before = before
  ticker = C_Timer.NewTicker(PERIOD, tick)
  self:Print("Watching %d CVars. Move ONE slider in the game's graphics menu one step, wait a second, then the next.", #names)
  self:Print("Then /splus watch stop, /splus watch undo and /reload.")
end

function SP:WatchStop()
  if not ticker then
    self:Print("Not watching.")
    return
  end
  tick()
  ticker:Cancel()
  ticker = nil
  local changed = 0
  for name, v in pairs(store.before) do
    if read(name) ~= v then changed = changed + 1 end
  end
  store.changedAtStop = changed
  self:Print("Stopped: %d group(s) of changes, %d CVar(s) differ from when watching began.", #store.batches, changed)
  if changed > 0 then self:Print("/splus watch undo puts them back.") end
end

local function setCVar(name, value)
  local f = (C_CVar and C_CVar.SetCVar) or _G.SetCVar
  return pcall(f, name, tostring(value))
end

local function notLocal(name)
  local ok, _, _, acct, char, locked, secure, readOnly = pcall(SP.GetCVarInfo, name)
  if not ok then return true end
  return acct or char or locked or secure or readOnly
end

-- The menu's own CVars first: setting one of them makes the game write its whole level again,
-- so the detailed CVars are put back a moment later, on top of that.
function SP:WatchUndo()
  if ticker then
    self:Print("Stop watching first: /splus watch stop.")
    return
  end
  local w = self.db.watch
  if not (w and w.before) then
    self:Print("Nothing to undo.")
    return
  end
  if InCombatLockdown() then
    self:Print(self.L.MSG_COMBAT)
    return
  end
  local menu, rest, skipped = {}, {}, {}
  for name, v in pairs(w.before) do
    if read(name) ~= v then
      if notLocal(name) then skipped[#skipped + 1] = name
      elseif isMenuCVar(name) then menu[#menu + 1] = name
      else rest[#rest + 1] = name end
    end
  end
  for _, name in ipairs(menu) do setCVar(name, w.before[name]) end
  C_Timer.After(0.5, function()
    for _, name in ipairs(rest) do setCVar(name, w.before[name]) end
    -- A menu CVar set above may have changed more again: one more pass for the detailed ones.
    C_Timer.After(0.5, function()
      local left = 0
      for name, v in pairs(w.before) do
        if read(name) ~= v and not notLocal(name) and not isMenuCVar(name) then
          setCVar(name, v)
          left = left + 1
        end
      end
      SP:Print("Put back %d menu and %d other CVar(s)%s.", #menu, #rest,
        left > 0 and (" (" .. left .. " needed a second pass)") or "")
      if #skipped > 0 then
        table.sort(skipped)
        SP:Print("Not touched (stored on the server or locked): %s", table.concat(skipped, ", "))
      end
      SP:Fire("VALUE_CHANGED")
    end)
  end)
end

function SP:Watch(arg)
  arg = (arg or ""):lower()
  if arg == "stop" then
    self:WatchStop()
  elseif arg == "undo" then
    self:WatchUndo()
  elseif ticker then
    self:WatchStop()
  else
    self:WatchStart()
  end
end
