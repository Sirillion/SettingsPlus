-- Reading and changing the settings in Data\Settings.lua. Every change goes through SP:SetValue,
-- which keeps the value inside the setting's min..max, refuses changes in combat and remembers the
-- value the player had before Settings+ first changed it (SP.db.original), so it can always go back.
local _, SP = ...

local function setCVar(name, value)
  local f = (C_CVar and C_CVar.SetCVar) or _G.SetCVar
  return pcall(f, name, tostring(value))
end

-- The CVar a setting writes to: its raid twin while editing the raid set.
function SP:CVarFor(s)
  -- The raid set only exists for graphics; camera and sound always use their one value.
  if self.editRaid and self:TabOf(s) == "graphics" then return s.raid end
  return s.cvar
end

-- A setting with s.choices keeps a word in its CVar ("jpeg", "png"); Settings+ works with its
-- position in the list (1, 2, ...), which s.values lists.
function SP:ToNumber(s, raw)
  if raw == nil then return nil end
  if s.choices then
    raw = tostring(raw):lower()
    for i, c in ipairs(s.choices) do if c == raw then return i end end
    return nil
  end
  return tonumber(raw)
end

function SP:GetValue(s)
  local name = self:CVarFor(s)
  return name and self:ToNumber(s, SP.GetCVar(name))
end

function SP:GetDefault(s)
  local name = self:CVarFor(s)
  return name and self:ToNumber(s, SP.GetCVarDefault(name))
end

-- Keeps v inside min..max. Unless exact, also rounds it to the slider's steps, counted from min
-- as the slider counts them. Exact is for known values (game default, recommended), which need
-- not sit on a step: rounding turned horizonStart's default 800 into 750.
-- A setting with a list of values (s.values) only takes those: the nearest one is used.
function SP:Clamp(s, v, exact)
  if s.values then return s.values[self:ValueIndex(s, v)] end
  if not exact then
    v = s.min + math.floor((v - s.min) / s.step + 0.5) * s.step
    v = tonumber(string.format("%.4f", v))
  end
  if v < s.min then v = s.min end
  if v > s.max then v = s.max end
  return v
end

-- Position of the value in s.values nearest to v.
-- Which way gives quality: "higher" (higher or on gives more quality, lower or off more
-- performance), "lower" (the other way round), "taste" (neither), "file" (only the saved
-- screenshots) or "unknown" (not known yet). See `effect` in Data\Settings.lua.
local GROUP_EFFECT = { camera = "taste", cameraCollision = "taste", soundDetails = "taste", screenshot = "file" }
function SP:EffectOf(s)
  local e = s.effect or GROUP_EFFECT[s.group]
  if e == "taste" or e == "file" or e == "unknown" then return e end
  if e == "reverse" then return s.lowerIsMore and "higher" or "lower" end
  return s.lowerIsMore and "lower" or "higher"
end

function SP:ValueIndex(s, v)
  local best, bestDiff = 1, math.huge
  for i, x in ipairs(s.values) do
    local diff = math.abs(x - v)
    if diff < bestDiff then best, bestDiff = i, diff end
  end
  return best
end

-- Sets the setting (in the current set: normal or raid). Returns true if the value changed.
-- exact: set v as it is (only kept inside min..max), see SP:Clamp.
-- name: the CVar to write (s.cvar or s.raid) instead of the one of the current set.
function SP:SetValue(s, v, exact, name)
  name = name or self:CVarFor(s)
  if not name then return false end
  if InCombatLockdown() then
    self:Print(self.L.MSG_COMBAT)
    return false
  end
  v = self:Clamp(s, v, exact)
  local old = SP.GetCVar(name)
  if self:ToNumber(s, old) == v then return false end
  self.db.original = self.db.original or {}
  if self.db.original[name] == nil then self.db.original[name] = old end
  setCVar(name, s.choices and s.choices[v] or v)
  self:Fire("VALUE_CHANGED", s)
  return true
end

-- Puts every CVar Settings+ changed back to the value it had before the first change.
function SP:RevertAll()
  if InCombatLockdown() then
    self:Print(self.L.MSG_COMBAT)
    return
  end
  local n = 0
  for name, value in pairs(self.db.original or {}) do
    if SP.GetCVar(name) ~= value then
      setCVar(name, value)
      n = n + 1
    end
  end
  wipe(self.db.original or {})
  self:Print(self.L.MSG_REVERTED, n)
  self:Fire("VALUE_CHANGED")
end

-- Puts every setting back to Console Default: all tabs, and both the normal and the raid set.
-- Goes through SetValue, so each value is kept inside the setting's min..max (as the Console
-- Default button does) and what it had before is remembered for Revert All.
function SP:DefaultAll()
  if InCombatLockdown() then
    self:Print(self.L.MSG_COMBAT)
    return
  end
  local n = 0
  for _, s in ipairs(self.Settings) do
    for _, name in ipairs({ s.cvar, s.raid }) do
      local def = self:ToNumber(s, SP.GetCVarDefault(name))
      if def and self:SetValue(s, def, true, name) then n = n + 1 end
    end
  end
  self:Print(self.L.MSG_DEFAULTED, n)
  self:Fire("VALUE_CHANGED")
end

-- Tiny callback list so the window can follow changes.
local listeners = {}
function SP:On(event, fn)
  listeners[event] = listeners[event] or {}
  table.insert(listeners[event], fn)
end
function SP:Fire(event, ...)
  for _, fn in ipairs(listeners[event] or {}) do pcall(fn, ...) end
end
