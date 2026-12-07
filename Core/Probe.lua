-- Measures how far the client lets each graphics CVar go: set an extreme value, read back what the
-- client kept, and always put the player's value back. One CVar per step, spread over frames so the
-- game does not freeze. Refuses to run in combat and stops if combat starts.
--
-- What we learn is what the CVar system accepts. The renderer may still cap a value internally
-- without telling us; that we can only see in game.
local _, SP = ...

-- Graphics CVars measured by "/splus probe". Left out on purpose: shadowTextureSize and RenderScale
-- (a huge value allocates huge buffers), the graphics* menu presets (setting one rewrites many other
-- CVars) and the *Mip / componentTextureLevel settings (higher only means lower texture detail).
SP.ProbeList = {
  -- View distance and level of detail
  "farclip", "horizonStart", "horizonClip", "terrainLodDist", "TerrainLodDiv", "wmoLodDist",
  "wmoLodDistScale", "wmoDoodadDist", "doodadLodScale", "entityLodDist", "entityLodOffset",
  "lodObjectFadeScale", "lodObjectCullSize", "lodObjectCullDist", "lodObjectMinSize",
  -- Ground clutter
  "groundEffectDensity", "groundEffectDist", "groundEffectFade",
  -- Shadows and light
  "shadowMode", "shadowNumCascades", "shadowSoft", "shadowBlendCascades", "entityShadowFadeScale",
  "maxLightDist", "SSAO", "sunShafts", "giQuality",
  -- Water, weather, sky
  "waterDetail", "pbrLiquidDetail", "rippleDetail", "reflectionMode", "refraction",
  "weatherDensity", "volumeFogLevel", "SkyCloudLOD",
  -- Effects and textures
  "particleDensity", "particleMTDensity", "spellClutter", "projectedTextures", "textureFilteringMode",
  "bodyQuota",
}

-- Only the upper limit is measured. Probing downwards crashed the client (0.2.0): with
-- textureFilteringMode = -1000000 the engine read out of bounds (ACCESS_VIOLATION). The client checks
-- the upper limit of such settings but not the lower one, so never set values below what a setting
-- normally takes.
local HIGH = 1000000

local function setCVar(name, value)
  local f = (C_CVar and C_CVar.SetCVar) or _G.SetCVar
  return pcall(f, name, tostring(value))
end

local function readNumber(name)
  return tonumber(SP.GetCVar(name))
end

local function close(a, b, eps)
  return a and b and math.abs(a - b) <= eps
end

-- Finds how far the CVar goes towards `target` (HIGH), starting from the player's value.
-- Returns limit, how: "open" (target accepted as is: no limit seen up to it), "clamp" (the client
-- replaced the value with its own limit) or "reject" (the client refused; limit found by bisection).
local function findLimit(name, oldText, old, target, eps)
  setCVar(name, target)
  local back = readNumber(name)
  setCVar(name, oldText)
  if close(back, target, eps) then return target, "open" end
  if back and not close(back, old, eps) then return back, "clamp" end

  local good, bad = old, target
  for _ = 1, 48 do
    if math.abs(bad - good) <= eps then break end
    local mid = (good + bad) / 2
    mid = math.floor(mid / eps + 0.5) * eps
    if close(mid, good, eps / 2) or close(mid, bad, eps / 2) then break end
    setCVar(name, mid)
    back = readNumber(name)
    setCVar(name, oldText)
    if close(back, mid, eps / 2) then
      good = mid
    elseif back and not close(back, old, eps / 2) then
      return back, "clamp"
    else
      bad = mid
    end
  end
  return good, "reject"
end

-- Only local CVars are probed. Account and character CVars are stored on Blizzard's servers, so
-- changing them many times would send that traffic; locked, secure and read-only CVars are not ours
-- to touch. Returns the reason to skip, or nil.
local function notLocal(name)
  local ok, _, _, acct, char, locked, secure, readOnly = pcall(SP.GetCVarInfo, name)
  if not ok then return "unreadable" end
  if acct or char then return "stored on the server" end
  if locked or secure or readOnly then return "locked or protected" end
end

local function probeOne(name)
  local oldText = SP.GetCVar(name)
  local old = tonumber(oldText)
  if oldText == nil then return { missing = true } end
  if not old then return { old = oldText, skipped = "not a number" } end
  local why = notLocal(name)
  if why then return { old = oldText, skipped = why } end

  -- First value we ever saw for this CVar, kept so /splus restore can always go back to it.
  SP.db.backup = SP.db.backup or {}
  if SP.db.backup[name] == nil then SP.db.backup[name] = oldText end

  local eps = (oldText:find("%.") and 0.01) or 1
  local max, maxHow = findLimit(name, oldText, old, HIGH, eps)

  setCVar(name, oldText)
  local restored = close(readNumber(name), old, eps / 2)
  return { old = oldText, default = SP.GetCVarDefault(name), max = max, maxHow = maxHow,
    restored = restored or nil }
end

local function describe(name, r)
  if r.missing then return name .. ": not in this client" end
  if r.skipped then return name .. ": skipped (" .. r.skipped .. ")" end
  local function side(v, how)
    if how == "open" then return (v > 0 and ">=" or "<=") .. v .. " (no limit seen)" end
    return tostring(v) .. " (" .. how .. ")"
  end
  return ("%s: now %s, default %s, max %s%s"):format(name, r.old, tostring(r.default),
    side(r.max, r.maxHow), r.restored and "" or "  |cffff4040NOT RESTORED|r")
end

local running

-- Runs `step(name)` for one CVar per tick, out of combat, and stores what it returns in
-- `self.db[key].results[name]`. `report(name, r)` returns a chat line or nil.
local function runSteps(self, key, label, list, step, report)
  if running then self:Print("A probe is already running.") return end
  if InCombatLockdown() then self:Print("Not in combat.") return end

  local version, build = GetBuildInfo()
  local store = self.db[key] or {}
  self.db[key] = store
  store.client = tostring(version) .. "." .. tostring(build)
  store.when = date("%Y-%m-%d %H:%M")
  store.results = store.results or {}

  self:Print("%s %d CVar(s). Expect short stutters; your values are put back after each one.", label, #list)
  running = true
  local i = 0
  local ticker
  ticker = C_Timer.NewTicker(0.15, function()
    if InCombatLockdown() then
      ticker:Cancel()
      running = nil
      self:Print("Combat started: stopped after %d of %d.", i, #list)
      return
    end
    i = i + 1
    local name = list[i]
    if not name then
      ticker:Cancel()
      running = nil
      self:Print("%s done. Type /reload so the results are saved to disk.", label)
      return
    end
    local ok, r = pcall(step, name)
    if not ok then
      r = { error = tostring(r) }
      self:Print("|cffff4040%s failed:|r %s", name, r.error)
      local back = self.db.backup and self.db.backup[name]
      if back then setCVar(name, back) end
    else
      local line = report(name, r)
      if line then self:Print(line) end
    end
    store.results[name] = r
  end)
end

function SP:Probe(only)
  local list = only and { only } or SP.ProbeList
  runSteps(self, "probe", "Probing", list, probeOne, function(name, r)
    if only or not r.restored or r.missing then return describe(name, r) end
  end)
end

-- Check for CVars the probe found already at their limit: can the addon change them at all?
-- Sets the value one step lower (never below 0, so inside the range the setting normally takes),
-- reads it back and puts the old value back.
local function verifyOne(name)
  local oldText = SP.GetCVar(name)
  local old = tonumber(oldText)
  if not old then return { skipped = "not a number" } end
  if old - 1 < 0 then return { old = oldText, skipped = "already at 0" } end
  local why = notLocal(name)
  if why then return { old = oldText, skipped = why } end

  SP.db.backup = SP.db.backup or {}
  if SP.db.backup[name] == nil then SP.db.backup[name] = oldText end

  local ok, err = setCVar(name, old - 1)
  local back = readNumber(name)
  setCVar(name, oldText)
  local restored = close(readNumber(name), old, 0.5)
  local result
  if close(back, old - 1, 0.5) then
    result = "changeable"
  elseif close(back, old, 0.5) then
    result = "locked"
  else
    result = "other"
  end
  return { old = oldText, tried = old - 1, back = back, result = result,
    setError = (not ok) and tostring(err) or nil, restored = restored or nil }
end

function SP:Verify()
  local results = self.db.probe and self.db.probe.results
  if not results then self:Print("Run /splus probe first.") return end
  local list = {}
  for name, r in pairs(results) do
    if r.maxHow == "reject" and r.max and tonumber(r.old) == r.max then list[#list + 1] = name end
  end
  table.sort(list)
  if #list == 0 then self:Print("Nothing to verify.") return end
  runSteps(self, "verify", "Verifying", list, verifyOne, function(name, r)
    if r.skipped then return ("%s: skipped (%s)"):format(name, r.skipped) end
    return ("%s: %s -> %s, read back %s: %s%s"):format(name, r.old, tostring(r.tried), tostring(r.back),
      r.result, r.restored and "" or "  |cffff4040NOT RESTORED|r")
  end)
end

-- Puts every CVar the probe touched back to the first value we saw for it.
function SP:Restore()
  if InCombatLockdown() then self:Print("Not in combat.") return end
  local n = 0
  for name, value in pairs(self.db.backup or {}) do
    if SP.GetCVar(name) ~= value then
      setCVar(name, value)
      n = n + 1
    end
  end
  self:Print("Restored %d CVar(s) to the values saved before the first probe.", n)
end
