-- Slash commands: /splus and /settingsplus
local _, SP = ...

local function usage()
  SP:Print("v%s commands:", SP.version)
  SP:Print("  /splus - open or close the Settings+ window")
  SP:Print("  /splus revert - put every setting back to your snapshot (same as /splus snapshot restore)")
  SP:Print("  /splus welcome - show the welcome screen (snapshot) again")
  SP:Print("  /splus snapshot - open the welcome screen to take a new snapshot (replaces the old one)")
  SP:Print("  /splus snapshot restore - put every setting back to your snapshot")
  SP:Print("  /splus minimap - show or hide the minimap button")
  if not SP.DEV then return end
  SP:Print("Developer tools:")
  SP:Print("  /splus dump - save every CVar (value, default, help) for analysis, then /reload")
  SP:Print("  /splus info <cvar> - show value, default and help for one CVar")
  SP:Print("  /splus find <text> - list CVars whose name or help contains the text")
  SP:Print("  /splus probe [cvar] - measure how far graphics CVars go (your values are put back)")
  SP:Print("  /splus verify - check that CVars found at their limit can be changed at all (one step down and back)")
  SP:Print("  /splus restore - put every probed CVar back to the value it had before the first probe")
  SP:Print("  /splus watch - start or stop logging which CVars the game's graphics menu changes")
  SP:Print("  /splus watch undo - put back what changed while watching")
  SP:Print("  /splus zoomtest - measure how fast the camera zooms (you zoom, it reads the distance)")
  SP:Print("  /splus texture - name the textures under the mouse (hover, then press Enter)")
end

-- Prints the textures under the mouse (atlas, file path or file id), to find the name of an
-- icon seen in another window. Only reads.
local function textureUnderMouse()
  local foci = (GetMouseFoci and GetMouseFoci()) or { GetMouseFocus and GetMouseFocus() }
  local seen, n = {}, 0
  local function look(frame)
    if not frame or seen[frame] or not frame.GetRegions then return end
    seen[frame] = true
    for _, r in ipairs({ frame:GetRegions() }) do
      if r.GetObjectType and r:GetObjectType() == "Texture" and r:IsShown() and (not r.IsMouseOver or r:IsMouseOver()) then
        local atlas = r.GetAtlas and r:GetAtlas()
        local path = r.GetTextureFilePath and r:GetTextureFilePath()
        local id = r.GetTexture and r:GetTexture()
        local what = atlas and ("atlas " .. atlas) or tostring(path or id)
        SP:Print(SP.L.MSG_TEXTURE, (frame.GetName and frame:GetName()) or "?", what)
        n = n + 1
      end
    end
  end
  for _, f in ipairs(foci) do
    look(f)
    look(f and f.GetParent and f:GetParent())
  end
  if n == 0 then SP:Print(SP.L.MSG_TEXTURE_NONE) end
end

-- Developer tools: only in a dev build (SP.DEV). Probe and verify set extreme values, so a
-- release keeps them, and the other tools for measuring the client, out of players' hands.
local DEV_ONLY = {
  dump = true, info = true, find = true, probe = true, verify = true, restore = true,
  watch = true, zoomtest = true, texture = true,
}

local function handler(msg)
  local cmd, rest = (msg or ""):match("^%s*(%S*)%s*(.-)%s*$")
  cmd = cmd:lower()
  if DEV_ONLY[cmd] and not SP.DEV then
    usage()
  elseif cmd == "" then
    SP:ToggleWindow()
  elseif cmd == "revert" then
    SP:ConfirmRestoreSnapshot()
  elseif cmd == "welcome" then
    SP:ShowWelcome()
  elseif cmd == "snapshot" and rest == "restore" then
    SP:ConfirmRestoreSnapshot()
  elseif cmd == "snapshot" then
    SP:ShowWelcome(true)
  elseif cmd == "dump" then
    SP:Dump()
  elseif cmd == "info" and rest ~= "" then
    SP:Info(rest)
  elseif cmd == "find" and rest ~= "" then
    SP:Find(rest)
  elseif cmd == "probe" then
    SP:Probe(rest ~= "" and rest or nil)
  elseif cmd == "verify" then
    SP:Verify()
  elseif cmd == "restore" then
    SP:Restore()
  elseif cmd == "minimap" then
    SP:ToggleMinimapButton()
  elseif cmd == "watch" then
    SP:Watch(rest)
  elseif cmd == "zoomtest" then
    SP:ZoomTest()
  elseif cmd == "texture" then
    textureUnderMouse()
  else
    usage()
  end
end

SLASH_SETTINGSPLUS1 = "/splus"
SLASH_SETTINGSPLUS2 = "/settingsplus"

-- Lua errors are hidden by default in this client: show them in chat instead.
SlashCmdList.SETTINGSPLUS = function(msg)
  local ok, err = pcall(handler, msg)
  if not ok then SP:Print("|cffff4040Error:|r %s", tostring(err)) end
end
