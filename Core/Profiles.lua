-- Profiles: named sets of every CVar Settings+ can change, both the normal and the raid set,
-- kept for the whole account. The player saves the settings as they are now under a name and
-- puts them back with one click. The snapshot is not a profile and is never touched here.
--   SP.db.profiles = { [name] = { time = "2026-12-06 14:05", version = "0.15.0", cvars = { [cvar] = "value" } } }
local _, SP = ...

SP.MAX_PROFILES = 16
SP.MAX_PROFILE_NAME = 32

local function setCVar(name, value)
  local f = (C_CVar and C_CVar.SetCVar) or _G.SetCVar
  return pcall(f, name, tostring(value))
end

local function list()
  SP.db.profiles = SP.db.profiles or {}
  return SP.db.profiles
end

-- The name as it will be kept: spaces trimmed, at most MAX_PROFILE_NAME letters. nil if empty.
function SP:CleanProfileName(name)
  name = tostring(name or ""):gsub("^%s+", ""):gsub("%s+$", "")
  if name == "" then return nil end
  if #name > self.MAX_PROFILE_NAME then name = name:sub(1, self.MAX_PROFILE_NAME) end
  return name
end

-- Profile names, sorted (case ignored).
function SP:ProfileNames()
  local out = {}
  for name in pairs(list()) do out[#out + 1] = name end
  table.sort(out, function(a, b) return a:lower() < b:lower() end)
  return out
end

function SP:GetProfile(name)
  return name and list()[name]
end

-- How many CVars in the profile differ from the values now (0: the profile is in use).
function SP:ProfileDiffCount(name)
  local p = self:GetProfile(name)
  local n = 0
  for cvar, value in pairs(p and p.cvars or {}) do
    local now = SP.GetCVar(cvar)
    if now ~= nil and not SP.SameValue(now, value) then n = n + 1 end
  end
  return n
end

-- Saves the settings as they are now. A new name needs room (MAX_PROFILES); an existing one is
-- only written over when overwrite is set. Returns the name kept, or nil and the reason.
function SP:SaveProfile(name, overwrite)
  name = self:CleanProfileName(name)
  if not name then return nil, "empty" end
  local profiles = list()
  if profiles[name] and not overwrite then return nil, "exists" end
  if not profiles[name] and #self:ProfileNames() >= self.MAX_PROFILES then return nil, "full" end
  local cvars, n = {}, 0
  for _, cvar in ipairs(self:AllCVarNames()) do
    local v = SP.GetCVar(cvar)
    if v ~= nil then
      cvars[cvar] = v
      n = n + 1
    end
  end
  profiles[name] = { time = date("%Y-%m-%d %H:%M"), version = self.version, cvars = cvars }
  self:Print(self.L.MSG_PROFILE_SAVED, name, n)
  self:Fire("PROFILES_CHANGED")
  return name
end

-- Puts every CVar in the profile into the game. Returns how many changed, or nil.
function SP:ApplyProfile(name)
  local p = self:GetProfile(name)
  if not p then return nil end
  if InCombatLockdown() then
    self:Print(self.L.MSG_COMBAT)
    return nil
  end
  local n = 0
  for cvar, value in pairs(p.cvars or {}) do
    local now = SP.GetCVar(cvar)
    if now ~= nil and not SP.SameValue(now, value) then
      setCVar(cvar, value)
      n = n + 1
    end
  end
  self:Print(self.L.MSG_PROFILE_APPLIED, name, n)
  self:Fire("VALUE_CHANGED")
  return n
end

-- Returns the new name, or nil and the reason.
function SP:RenameProfile(old, new)
  local profiles = list()
  if not profiles[old] then return nil, "missing" end
  new = self:CleanProfileName(new)
  if not new then return nil, "empty" end
  if new == old then return new end
  if profiles[new] then return nil, "exists" end
  profiles[new], profiles[old] = profiles[old], nil
  self:Fire("PROFILES_CHANGED")
  return new
end

function SP:DeleteProfile(name)
  local profiles = list()
  if not profiles[name] then return false end
  profiles[name] = nil
  self:Print(self.L.MSG_PROFILE_DELETED, name)
  self:Fire("PROFILES_CHANGED")
  return true
end
