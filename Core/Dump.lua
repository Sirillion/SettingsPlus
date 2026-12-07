-- Read-only survey of the client's CVars: what exists, current and default values, help text,
-- category and flags. Written to SettingsPlusDB.dump (saved on /reload or logout) so we can
-- plan the settings list from what this client really has. Nothing is changed.
local _, SP = ...

local function categoryNames()
  local names = {}
  local enum = Enum and Enum.ConsoleCategory
  if enum then
    for k, v in pairs(enum) do names[v] = k end
  end
  return names
end

local function cvarType()
  local enum = Enum and Enum.ConsoleCommandType
  return (enum and enum.Cvar) or 0
end

-- Flags as a short string: A = stored per account on the server, C = per character,
-- L = locked from user, S = secure, R = read-only.
local function flagString(acct, char, locked, secure, readOnly)
  local s = (acct and "A" or "") .. (char and "C" or "") .. (locked and "L" or "")
    .. (secure and "S" or "") .. (readOnly and "R" or "")
  return s ~= "" and s or nil
end

function SP:Dump()
  local list = SP.GetAllCommands()
  if type(list) ~= "table" then
    self:Print("This client gives no list of console commands; dump not possible.")
    return
  end

  local cats = categoryNames()
  local wanted = cvarType()
  local cvars, perCat, other, failed = {}, {}, 0, 0

  for _, c in ipairs(list) do
    local name = c.command
    if name and c.commandType == wanted then
      local ok, value, default, acct, char, locked, secure, readOnly = pcall(SP.GetCVarInfo, name)
      if not ok then failed = failed + 1 end
      local cat = cats[c.category] or tostring(c.category)
      cvars[name] = {
        value = ok and value or nil,
        default = ok and default or nil,
        help = (c.help and c.help ~= "") and c.help or nil,
        cat = cat,
        -- Not "ok and flagString(...) or 'error'": a CVar without flags gives nil and would read as an error.
        flags = (not ok) and "error" or flagString(acct, char, locked, secure, readOnly),
      }
      perCat[cat] = (perCat[cat] or 0) + 1
    else
      other = other + 1
    end
  end

  local version, build = GetBuildInfo()
  self.db.dump = {
    when = date("%Y-%m-%d %H:%M"),
    client = tostring(version) .. "." .. tostring(build),
    locale = GetLocale(),
    addon = SP.version,
    cvars = cvars,
  }

  local total, parts = 0, {}
  for cat, n in pairs(perCat) do
    total = total + n
    parts[#parts + 1] = cat .. " " .. n
  end
  table.sort(parts)
  self:Print("Dumped %d CVars (%s). %d other commands skipped.", total, table.concat(parts, ", "), other)
  if failed > 0 then self:Print("%d CVars could not be read.", failed) end
  self:Print("Type /reload so the dump is saved to disk.")
end

-- Chat helpers for quick checks in game.
function SP:Info(name)
  local list = SP.GetAllCommands() or {}
  local help, cat
  local cats = categoryNames()
  for _, c in ipairs(list) do
    if c.command and c.command:lower() == name:lower() then
      name, help, cat = c.command, c.help, cats[c.category] or c.category
      break
    end
  end
  local ok, value, default, acct, char, locked, secure, readOnly = pcall(SP.GetCVarInfo, name)
  if not ok or value == nil then
    self:Print("No CVar named '%s'.", name)
    return
  end
  self:Print("%s = %s (default %s) [%s] %s", name, tostring(value), tostring(default),
    tostring(cat or "?"), flagString(acct, char, locked, secure, readOnly) or "")
  if help and help ~= "" then self:Print("  %s", help) end
end

function SP:Find(text)
  local list = SP.GetAllCommands() or {}
  local wanted, needle, hits = cvarType(), text:lower(), {}
  for _, c in ipairs(list) do
    local name = c.command
    if name and c.commandType == wanted and (name:lower():find(needle, 1, true)
        or (c.help and c.help:lower():find(needle, 1, true))) then
      hits[#hits + 1] = name
    end
  end
  table.sort(hits)
  local shown = math.min(#hits, 40)
  for i = 1, shown do
    local v = SP.GetCVar(hits[i])
    self:Print("  %s = %s", hits[i], tostring(v))
  end
  self:Print("%d match(es) for '%s'%s.", #hits, text, #hits > shown and " (first 40 shown)" or "")
end
