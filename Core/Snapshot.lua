-- The snapshot: every CVar Settings+ can change, as it was before the player started with
-- Settings+. It is taken on the welcome screen (the window does not open without it) and kept
-- until the player takes a new one there (minimap right-click, /splus snapshot), so the player
-- can always get back to how the game was.
--   SP.db.snapshot = { time = "2026-12-06 14:05", version = "0.14.0", cvars = { [name] = "value" } }
local _, SP = ...

local function setCVar(name, value)
  local f = (C_CVar and C_CVar.SetCVar) or _G.SetCVar
  return pcall(f, name, tostring(value))
end

-- Every CVar Settings+ can change: each setting and its raid twin.
function SP:AllCVarNames()
  local out = {}
  for _, s in ipairs(SP.Settings) do
    out[#out + 1] = s.cvar
    if s.raid then out[#out + 1] = s.raid end
  end
  return out
end
local function names() return SP:AllCVarNames() end

-- The value before Settings+ changed it: what SetValue remembered (SP.db.original), else the value now.
local function before(name)
  local orig = SP.db.original and SP.db.original[name]
  if orig ~= nil then return orig end
  return SP.GetCVar(name)
end

function SP.SameValue(a, b)
  local x, y = tonumber(a), tonumber(b)
  if x and y then return math.abs(x - y) < 1e-6 end
  return a == b
end

-- The value a CVar has in the snapshot, or nil.
function SP:SnapshotValue(name)
  local snap = self.db and self.db.snapshot
  return snap and snap.cvars and snap.cvars[name]
end

-- True when the CVar is no longer at its snapshot value.
function SP:ChangedFromSnapshot(name)
  local was = self:SnapshotValue(name)
  if was == nil then return false end
  local now = SP.GetCVar(name)
  return now ~= nil and not SP.SameValue(now, was)
end

-- How many CVars in the snapshot no longer have their snapshot value.
function SP:SnapshotChangedCount()
  local snap = self.db and self.db.snapshot
  local n = 0
  for name in pairs(snap and snap.cvars or {}) do
    if self:ChangedFromSnapshot(name) then n = n + 1 end
  end
  return n
end

function SP:HasSnapshot()
  return self.db ~= nil and self.db.snapshot ~= nil
end

-- Takes the snapshot. One already taken is only replaced when replace is set (the player
-- asked for a new one); a new one holds the values as they are now. Returns true if taken.
function SP:TakeSnapshot(replace)
  if self.db.snapshot and not replace then return false end
  local replacing = self.db.snapshot ~= nil
  local cvars, n = {}, 0
  for _, name in ipairs(names()) do
    local v
    if replacing then v = SP.GetCVar(name) else v = before(name) end
    if v ~= nil then
      cvars[name] = v
      n = n + 1
    end
  end
  self.db.snapshot = { time = date("%Y-%m-%d %H:%M"), version = self.version, cvars = cvars }
  self:Print(self.L.MSG_SNAPSHOT_TAKEN, n)
  return true
end

-- Settings added in a later version of Settings+ join the snapshot with the value they had
-- before Settings+ first changed them. Entries already in it are never touched.
function SP:FillSnapshot()
  local snap = self.db.snapshot
  if not snap then return end
  snap.cvars = snap.cvars or {}
  for _, name in ipairs(names()) do
    if snap.cvars[name] == nil then snap.cvars[name] = before(name) end
  end
end

-- Puts every CVar in the snapshot back. The snapshot itself stays as it is.
function SP:RestoreSnapshot()
  local snap = self.db.snapshot
  if not snap then
    self:Print(self.L.MSG_NO_SNAPSHOT)
    return
  end
  if InCombatLockdown() then
    self:Print(self.L.MSG_COMBAT)
    return
  end
  local n = 0
  for name, value in pairs(snap.cvars or {}) do
    if self:ChangedFromSnapshot(name) then
      setCVar(name, value)
      n = n + 1
    end
  end
  self:Print(self.L.MSG_SNAPSHOT_RESTORED, n)
  self:Fire("VALUE_CHANGED")
end
