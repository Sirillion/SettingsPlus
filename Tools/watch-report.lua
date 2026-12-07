-- Prints what /splus watch recorded: for each moment something changed, the game menu's own CVars
-- first, then the detailed CVars it set, and which of those Settings+ shows.
-- Usage: luajit Tools\watch-report.lua <SavedVariables\SettingsPlus.lua> <addon folder>
local svPath, addon = arg[1], arg[2]
assert(svPath and addon, "usage: luajit watch-report.lua <SettingsPlus.lua> <addon folder>")

local env = {}
local chunk = assert(loadfile(svPath))
setfenv(chunk, env)
chunk()
local w = env.SettingsPlusDB and env.SettingsPlusDB.watch
if not (w and w.batches) then
  print("No watch recorded. Run /splus watch in game, then /reload.")
  return
end

local SP = {}
local data = assert(loadfile(addon .. "/Data/Settings.lua"))
data(nil, SP)
local ours = {}
for _, s in ipairs(SP.Settings) do
  ours[s.cvar:lower()] = s.cvar
  if s.raid then ours[s.raid:lower()] = s.cvar .. " (raid)" end
end

local function isMenu(name)
  local n = name:lower()
  return n:find("^graphics") or n:find("^raidgraphics")
end

print(("Watch %s, client %s, addon %s: %d group(s)"):format(tostring(w.when), tostring(w.client),
  tostring(w.addon), #w.batches))
for i, b in ipairs(w.batches) do
  print(("\n#%d at %.1fs"):format(i, b.t or 0))
  for _, c in ipairs(b.changes or {}) do
    local mark = isMenu(c.cvar) and "MENU " or (ours[c.cvar:lower()] and "  S+ " or "     ")
    print(("%s%-34s %s -> %s"):format(mark, c.cvar, tostring(c.from), tostring(c.to)))
  end
end
