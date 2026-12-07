-- Settings+: namespace, compatibility wrappers, saved variables.
local ADDON, SP = ...
_G.SettingsPlus = SP

SP.name = ADDON
-- Dev build: shows test markers (what is not yet tested) in the details panel.
-- Tools\release.ps1 turns this off in the packed release.
SP.DEV = true
SP.Locales = {}        -- [locale] = strings, filled by Locales\*.lua

------------------------------------------------------------------------
-- Compatibility wrappers (modern C_ namespaces first, classic globals as fallback)
------------------------------------------------------------------------
local C_CVar, C_Console, C_AddOns = _G.C_CVar, _G.C_Console, _G.C_AddOns

local getMetadata = (C_AddOns and C_AddOns.GetAddOnMetadata) or _G.GetAddOnMetadata
SP.version = (getMetadata and getMetadata(ADDON, "Version")) or "dev"

function SP.GetCVar(name)
  local f = (C_CVar and C_CVar.GetCVar) or _G.GetCVar
  if f then return f(name) end
end

function SP.GetCVarDefault(name)
  local f = (C_CVar and C_CVar.GetCVarDefault) or _G.GetCVarDefault
  if f then return f(name) end
end

-- Returns value, default, storedAccount, storedCharacter, lockedFromUser, secure, readOnly
-- (as many of those as this client gives).
function SP.GetCVarInfo(name)
  local f = (C_CVar and C_CVar.GetCVarInfo) or _G.GetCVarInfo
  if f then return f(name) end
  return SP.GetCVar(name), SP.GetCVarDefault(name)
end

-- The list of every console command and CVar the client knows, with help text and category.
function SP.GetAllCommands()
  local f = (C_Console and C_Console.GetAllCommands) or _G.ConsoleGetAllCommands
  if f then return f() end
end

------------------------------------------------------------------------
-- Output
------------------------------------------------------------------------
local PREFIX = "|cff33ccffSettings+|r: "

function SP:Print(fmt, ...)
  local msg = select("#", ...) > 0 and fmt:format(...) or tostring(fmt)
  DEFAULT_CHAT_FRAME:AddMessage(PREFIX .. msg)
end

------------------------------------------------------------------------
-- Saved variables
------------------------------------------------------------------------
local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent", function(self, event, name)
  if event == "ADDON_LOADED" and name == ADDON then
    SettingsPlusDB = SettingsPlusDB or {}
    SP.db = SettingsPlusDB
    SP:ApplyLocale()
    self:UnregisterEvent("ADDON_LOADED")
  end
end)
