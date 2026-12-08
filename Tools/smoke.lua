-- Smoke test outside the game: loads the addon in TOC order against a rough imitation of the WoW
-- API, then opens the window and clicks through it. Catches runtime errors (nil calls, wrong
-- fields, bad format strings) before a test round in game. It does not check the look.
-- Usage: luajit Tools\smoke.lua <addon folder>
local root = (arg[1] or "."):gsub("[/\\]$", "")
local failures = 0

------------------------------------------------------------------------
-- Imitation of the WoW API
------------------------------------------------------------------------
local cvars = { farclip = "10000", groundEffectDensity = "256", shadowMode = "4", RAIDfarclip = "10000", screenshotFormat = "jpeg" }
local defaults = { farclip = "1000", groundEffectDensity = "16", shadowMode = "0", RAIDfarclip = "1000", screenshotFormat = "jpeg" }
local timers = {}

-- Any widget: methods are no-ops unless defined below; scripts are kept so we can fire them.
local Widget = {}
Widget.__index = function(t, k)
  local v = rawget(Widget, k)
  if v ~= nil then return v end
  -- Unknown methods (WoW style: capitalised) are no-ops; unknown fields are nil.
  if type(k) == "string" and k:find("^%u") then return function() return nil end end
  return nil
end
local function newWidget(kind)
  return setmetatable({ kind = kind, scripts = {}, shown = true, text = "", value = 0, min = 0, max = 1 }, Widget)
end
function Widget:SetScript(name, fn) self.scripts[name] = fn end
function Widget:GetScript(name) return self.scripts[name] end
function Widget:HookScript(name, fn)
  local old = self.scripts[name]
  self.scripts[name] = function(...) if old then old(...) end fn(...) end
end
function Widget:Fire(name, ...) local fn = self.scripts[name] if fn then return fn(self, ...) end end
function Widget:Show() local was = self.shown self.shown = true if not was then self:Fire("OnShow") end end
function Widget:Hide() self.shown = false end
function Widget:IsShown() return self.shown end
function Widget:IsVisible() return self.shown end
function Widget:SetShown(on) if on then self:Show() else self:Hide() end end
function Widget:SetText(t) self.text = t end
function Widget:GetText() return self.text end
function Widget:SetTexture(t) self.texture = t end
function Widget:GetTexture() return self.texture end
function Widget:SetFormattedText(f, ...) self.text = f:format(...) end
function Widget:GetStringWidth() return #(self.text or "") * 6 end
function Widget:GetStringHeight() return 12 end
function Widget:GetWidth() return 300 end
function Widget:GetHeight() return 400 end
function Widget:GetTop() return 500 end
function Widget:GetFrameLevel() return 1 end
function Widget:GetNumChildren() return 0 end
function Widget:GetChildren() return end
function Widget:IsEnabled() return true end
function Widget:GetChecked() return self.checked end
function Widget:SetChecked(on) self.checked = on end
function Widget:SetMinMaxValues(a, b) self.min, self.max = a, b end
function Widget:GetValue() return self.value end
function Widget:SetValue(v) self.value = v self:Fire("OnValueChanged", v) end
function Widget:GetValueStep() return self.step or 1 end
function Widget:SetValueStep(s) self.step = s end
function Widget:CreateTexture() return newWidget("Texture") end
function Widget:CreateMaskTexture() return newWidget("MaskTexture") end
function Widget:CreateFontString() return newWidget("FontString") end
function Widget:GetThumbTexture() return newWidget("Texture") end
function Widget:SetAtlas() return true end
function Widget:GetName() return self.name end
function Widget:RegisterEvent(e) self.events = self.events or {} self.events[e] = true end
function Widget:StartMoving() end
function Widget:StopMovingOrSizing() end

local frames = {}
_G.CreateFrame = function(kind, name, parent, template)
  local f = newWidget(kind)
  f.name, f.parent, f.template = name, parent, template
  if template == "PortraitFrameTemplate" then
    f.TitleContainer = { TitleText = newWidget("FontString") }
    f.PortraitContainer = { portrait = newWidget("Texture") }
    f.CloseButton = newWidget("Button")
  end
  if template == "SearchBoxTemplate" then f.Instructions = newWidget("FontString") end
  if template == "WowStyle1FilterDropdownTemplate" then
    function f:SetupMenu(fn) self.menu = fn end
  end
  if template == "MinimalSliderWithSteppersTemplate" then
    f.Slider = newWidget("Slider")
    function f:Init(value, min, max, steps) self.inited = { value, min, max, steps } end
    function f:RegisterCallback(_, fn, owner) self.cb = function(v) fn(owner, v) end end
  end
  if template == "WowScrollBoxList" then
    function f:SetDataProvider(dp)
      self.items = dp.items
      self.made = {}
      for _, d in ipairs(dp.items) do
        local kindOf
        self.view.factory(function(k, init) kindOf = k init(newWidget(k), d) end, d)
        self.made[#self.made + 1] = { kind = kindOf, data = d }
      end
    end
    function f:ForEachFrame(fn) for _, m in ipairs(self.made or {}) do fn(newWidget(m.kind), m.data) end end
  end
  if name then _G[name] = f end
  frames[#frames + 1] = f
  return f
end

_G.UIParent = newWidget("Frame")
_G.GameTooltip = newWidget("GameTooltip")
_G.DEFAULT_CHAT_FRAME = { AddMessage = function(_, msg) print("[chat] " .. tostring(msg)) end }
_G.UISpecialFrames = {}
_G.StaticPopupDialogs = {}
_G.StaticPopup_Show = function(which) local d = StaticPopupDialogs[which] if d and d.OnAccept then d.OnAccept() end end
_G.SlashCmdList = {}
_G.YES, _G.NO = "Yes", "No"
_G.NORMAL_FONT_COLOR = { r = 1, g = 0.82, b = 0 }
_G.SOUNDKIT = {}
_G.PlaySound = function() end
_G.BackdropTemplateMixin = {}
_G.Mixin = function(o) return o end
_G.hooksecurefunc = function() end
_G.tinsert = table.insert
_G.wipe = function(t) for k in pairs(t) do t[k] = nil end return t end
_G.date = os.date
_G.GetLocale = function() return "enUS" end
_G.GetBuildInfo = function() return "1.60.1", "71309" end
_G.InCombatLockdown = function() return false end
_G.Enum = { ConsoleCommandType = { Cvar = 0 }, ConsoleCategory = { Graphics = 1 } }
_G.C_Timer = {
  After = function(_, fn) timers[#timers + 1] = fn end,
  NewTicker = function(_, fn) local t = { Cancel = function(self) self.cancelled = true end } timers[#timers + 1] = function() fn() end return t end,
}
_G.C_Texture = { GetAtlasInfo = function() return nil end }
_G.C_AddOns = { GetAddOnMetadata = function() return "test" end }
_G.C_CVar = {
  GetCVar = function(n) return cvars[n] end,
  GetCVarDefault = function(n) return defaults[n] end,
  GetCVarInfo = function(n) return cvars[n], defaults[n] end,
  SetCVar = function(n, v) if cvars[n] then cvars[n] = tostring(v) end return true end,
}
_G.C_Console = { GetAllCommands = function()
  local list = {}
  for n in pairs(cvars) do list[#list + 1] = { command = n, commandType = 0, category = 1, help = "" } end
  return list
end }
_G.MinimalSliderWithSteppersMixin = { Event = { OnValueChanged = 1 } }
_G.CreateScrollBoxListLinearView = function()
  local v = {}
  function v:SetElementFactory(fn) self.factory = fn end
  function v:SetElementExtentCalculator() end
  return v
end
_G.ScrollUtil = { InitScrollBoxListWithScrollBar = function(box, _, view) box.view = view end }
_G.CreateDataProvider = function(items) return { items = items } end
_G.ScrollBoxConstants = {}

local function runTimers()
  for _ = 1, 20 do
    if #timers == 0 then return end
    local now = timers
    timers = {}
    for _, fn in ipairs(now) do fn() end
  end
end

------------------------------------------------------------------------
-- Load the addon in TOC order
------------------------------------------------------------------------
local ns = {}
local tocPath = root .. "/SettingsPlus.toc"
local toc = assert(io.open(tocPath, "r"), "no TOC at " .. tocPath)
for line in toc:lines() do
  line = line:gsub("\r", "")
  if line ~= "" and not line:find("^##") and not line:find("^#") then
    local path = root .. "/" .. line:gsub("\\", "/")
    local chunk, err = loadfile(path)
    if not chunk then error(err) end
    local ok, e = pcall(chunk, "SettingsPlus", ns)
    if not ok then print("LOAD ERROR " .. line .. ": " .. tostring(e)) failures = failures + 1 end
  end
end
toc:close()

local SP = ns
local function step(label, fn)
  local ok, err = pcall(fn)
  runTimers()
  if ok then print("ok   " .. label) else print("FAIL " .. label .. ": " .. tostring(err)) failures = failures + 1 end
end

------------------------------------------------------------------------
-- Scenario
------------------------------------------------------------------------
step("ADDON_LOADED", function()
  for _, f in ipairs(frames) do
    if f.events and f.events.ADDON_LOADED then f:Fire("OnEvent", "ADDON_LOADED", "SettingsPlus") end
  end
  assert(SP.L and SP.L.ADDON_NAME == "Settings+", "locale not applied")
end)
step("/splus without a snapshot shows the welcome screen, not the window", function()
  SlashCmdList.SETTINGSPLUS("")
  assert(SettingsPlusWelcome and SettingsPlusWelcome:IsShown(), "welcome not shown")
  assert(not SettingsPlusFrame or not SettingsPlusFrame:IsShown(), "window opened without snapshot")
  SettingsPlusWelcome:Hide()
  SlashCmdList.SETTINGSPLUS("")
  assert(not SettingsPlusFrame or not SettingsPlusFrame:IsShown(), "window opened without snapshot")
end)
step("restore without a snapshot only says so", function() SlashCmdList.SETTINGSPLUS("snapshot restore") end)
step("Take Snapshot saves the values and opens the window", function()
  SP.db.original = { farclip = "3000" } -- changed by Settings+ before: the snapshot keeps the value from before
  SettingsPlusWelcome.snap.button:Fire("OnClick")
  local snap = SP.db.snapshot
  assert(snap and snap.cvars.farclip == "3000", "farclip in snapshot " .. tostring(snap and snap.cvars.farclip))
  assert(snap.cvars.shadowMode == "4")
  assert(not SettingsPlusWelcome:IsShown())
  SP.db.original = nil
end)
step("the snapshot is never overwritten", function()
  local before = SP.db.snapshot
  assert(SP:TakeSnapshot() == false)
  assert(SP.db.snapshot == before and SP.db.snapshot.cvars.farclip == "3000")
end)
step("window shown", function() assert(SettingsPlusFrame and SettingsPlusFrame:IsShown(), "window not shown") end)
step("search", function() SP:RefreshWindow() end)
step("select farclip", function()
  local list = SettingsPlusFrame.list
  list:Select("farclip")
  assert(SettingsPlusFrame.details.setting.cvar == "farclip")
end)
step("every setting's data holds together", function()
  local seen = {}
  for _, s in ipairs(SP.Settings) do
    local c = s.cvar
    assert(not seen[c:lower()], c .. ": twice") seen[c:lower()] = true
    if s.raid then assert(not seen[s.raid:lower()], s.raid .. ": twice") seen[s.raid:lower()] = true end
    assert(SP.GroupTab[s.group], c .. ": unknown group")
    assert(s.min and s.max and s.min <= s.max and s.step and s.step > 0, c .. ": range")
    assert(s.rec and s.rec >= s.min and s.rec <= s.max, c .. ": recommended outside the range")
    if s.kind == "toggle" then assert(s.min == 0 and s.max == 1 and s.maxBy == "game", c .. ": toggle") end
    if s.values then
      assert(s.values[1] == s.min and s.values[#s.values] == s.max, c .. ": values and range")
      local found for _, v in ipairs(s.values) do if v == s.rec then found = true end end
      assert(found, c .. ": recommended not one of the values")
    end
    if s.maxBy == "addon" then assert(s.tested and s.tested >= s.min and s.tested <= s.max, c .. ": tested") end
    assert(type(SP.L["D_" .. c]) == "string" and SP.L["D_" .. c] ~= "D_" .. c, c .. ": no description")
  end
  assert(SP.L.G_AO ~= "G_AO" and SP.L.GN_ao ~= "GN_ao", "Ambient Occlusion Tuning texts")
end)
step("a setting added later joins the snapshot, and Revert puts it back", function()
  cvars.specular, cvars.assaoRadius = "1", "1.85"
  SP.db.snapshot.cvars.specular, SP.db.snapshot.cvars.assaoRadius = nil, nil
  SP:FillSnapshot()
  assert(SP.db.snapshot.cvars.specular == "1" and SP.db.snapshot.cvars.assaoRadius == "1.85", "filled from the value now")
  SP:SetValue(SP.SettingByCVar.specular, 0.5, true)
  SP:SetValue(SP.SettingByCVar.assaoRadius, 3, true)
  assert(tonumber(cvars.specular) == 0.5 and tonumber(cvars.assaoRadius) == 3, "changed")
  SP:FillSnapshot()
  assert(SP.db.snapshot.cvars.specular == "1", "a later fill never touches it")
  SP:RestoreSnapshot()
  assert(cvars.specular == "1" and cvars.assaoRadius == "1.85", "reverted")
end)
step("quality or performance tooltip", function()
  local expect = {
    farclip = "higher", lodObjectCullSize = "lower", lodObjectMinSize = "lower", dynamicLod = "lower",
    cameraZoomSpeed = "taste", FootstepSounds = "taste", Sound_ListenerAtCharacter = "taste",
    screenshotQuality = "file", Sound_EnableReverb = "higher",
  }
  for cvar, e in pairs(expect) do
    assert(SP:EffectOf(SP.SettingByCVar[cvar]) == e, cvar .. " is " .. tostring(SP:EffectOf(SP.SettingByCVar[cvar])))
  end
  local d, list = SettingsPlusFrame.details, SettingsPlusFrame.list
  for _, s in ipairs(SP.Settings) do
    d:SetSetting(s)
    assert(d.quality:IsShown() and type(d.quality.text) == "string" and not d.quality.text:find("^QP_"), s.cvar .. ": tooltip")
  end
  d:SetSetting(SP.SettingByCVar["dynamicLod"])
  assert(d.quality.text == SP.L.QP_OFF, "toggle wording")
  list:Select("farclip")
  assert(d.quality.text == SP.L.QP_HIGHER)
end)
step("marks under the slider: console default and snapshot", function()
  local d = SettingsPlusFrame.details
  runTimers()
  assert(d.markDefault:IsShown(), "default mark")
  assert(d.markSnap:IsShown() == (SP:SnapshotValue("farclip") ~= nil), "snapshot mark only with a snapshot")
  assert(d.markRec:IsShown(), "recommended mark")
  -- With the atlas known, the marks are text: up as the atlas, down as its file turned over.
  local getInfo = C_Texture.GetAtlasInfo
  C_Texture.GetAtlasInfo = function() return { file = 1234, width = 10, height = 12,
    leftTexCoord = 0.5, rightTexCoord = 0.75, topTexCoord = 0.25, bottomTexCoord = 0.5 } end
  d:PlaceMarks()
  assert(d.markDefault.text:GetText() == "|T1234:12:10:0:0:40:48:20:30:24:12|t", d.markDefault.text:GetText())
  assert(d.markRec.text:GetText():find("^|T1234:"), "recommended points down")
  assert(SP:SnapshotValue("farclip") == nil or d.markSnap.text:GetText() == "|T1234:12:10:0:0:40:48:20:30:12:24|t", "snapshot points up")
  -- The arrows before the values are the same markup, at the same size.
  d:Refresh()
  assert(d.valuesRight:GetText():find("|T1234:12:10:0:0:40:48:20:30:12:24|t ", 1, true), "default arrow in the text")
  assert(d.values:GetText():find("|T1234:12:10:0:-4:", 1, true), "snapshot and recommended arrows in the text")
  assert(d.values:GetText():find(SP.L.TIP_REC_VALUE:format("10000"), 1, true), "Recommended Value line")
  C_Texture.GetAtlasInfo = getInfo
  d:PlaceMarks()
  -- Along the track: the lowest value at the left end, the highest at the right.
  local track = d.slider.track
  local thumbW = 20
  track.GetThumbTexture = function() return { GetWidth = function() return thumbW end } end
  local s = d.setting
  local lo, hi, mid = d.slider:OffsetOf(s.min), d.slider:OffsetOf(s.max), d.slider:OffsetOf((s.min + s.max) / 2)
  assert(lo == thumbW / 2 and hi == track:GetWidth() - thumbW / 2, "ends")
  assert(math.abs(mid - track:GetWidth() / 2) < 0.01, "middle")
  assert(d.slider:OffsetOf(s.min - 1000) == lo, "kept on the track")
end)
step("slider moves farclip up", function()
  local d = SettingsPlusFrame.details
  local f = d.slider.frame
  if f.cb then f.cb(10500) else f:Fire("OnValueChanged", 10500) end
  runTimers()
  assert(cvars.farclip == "10500", "farclip is " .. tostring(cvars.farclip))
end)
step("Recommended button", function() SettingsPlusFrame.details.btnRec:Fire("OnClick") assert(cvars.farclip == "10000") end)
step("Game default button", function() SettingsPlusFrame.details.btnDefault:Fire("OnClick") assert(cvars.farclip == "1000") end)
step("raid set", function() SettingsPlusFrame.bar.set:Fire("OnClick") assert(SP.editRaid) end)
step("select a setting without raid twin", function() SettingsPlusFrame.list:Select("maxLightDist") end)
step("back to normal set", function() SettingsPlusFrame.bar.set:Fire("OnClick") assert(not SP.editRaid) end)
step("filter menu", function()
  local menu = { CreateCheckbox = function(_, _, get, set) get() set() set() end, CreateTitle = function() end, CreateDivider = function() end }
  for _, f in ipairs(frames) do if f.menu then f.menu(nil, menu) end end
end)
step("All to Console Default (normal and raid set)", function()
  cvars.farclip, cvars.RAIDfarclip = "12000", "12000"
  SettingsPlusFrame.bar.defaults:Fire("OnClick")
  assert(cvars.farclip == "1000" and cvars.RAIDfarclip == "1000", cvars.farclip .. " " .. cvars.RAIDfarclip)
  cvars.farclip = "10000"
end)
step("past the game's options: orange warning; dev marker", function()
  local d = SettingsPlusFrame.details
  cvars.farclip = "12000" SettingsPlusFrame.list:Select("farclip") runTimers()
  assert(d.warning:IsShown(), "no warning above Game Max")
  cvars.farclip = "8000" SettingsPlusFrame.list:Select("farclip") runTimers()
  assert(not d.warning:IsShown(), "warning inside the game's range")
  -- Any setting still marked unconfirmed (none left is fine).
  for _, s in ipairs(SP.Settings) do
    if s.unconfirmed then
      SettingsPlusFrame.list:Select(s.cvar) runTimers()
      assert(d.dev:IsShown(), "no dev marker on an unconfirmed setting: " .. s.cvar)
      break
    end
  end
  SettingsPlusFrame.list:Select("shadowMode") runTimers()
  assert(not d.dev:IsShown(), "dev marker on a tested setting")
  cvars.farclip = "10000"
end)
step("Revert to Snapshot; the count follows the snapshot", function()
  cvars.farclip = "10000"
  assert(SP:SnapshotChangedCount() >= 1)
  SettingsPlusFrame.bar.revert:Fire("OnClick")
  assert(cvars.farclip == "3000", "farclip " .. cvars.farclip)
  assert(SP:SnapshotChangedCount() == 0, "count " .. SP:SnapshotChangedCount())
  cvars.farclip = "10000"
end)
step("sound tab", function()
  local tabs = SettingsPlusFrame.tabs
  tabs[3]:Fire("OnClick")
  runTimers()
  assert(SP.db.tab == "sound", "tab " .. tostring(SP.db.tab))
  for _, m in ipairs(SettingsPlusFrame.list.box.made or {}) do
    if m.data.kind == "entry" then assert(SP:TabOf(m.data.setting) == "sound", m.data.setting.cvar) end
  end
  assert(SettingsPlusFrame.details.setting and SP:TabOf(SettingsPlusFrame.details.setting) == "sound")
end)
step("sound memory in MB on a value list", function()
  cvars.Sound_MaxCacheSizeInBytes, defaults.Sound_MaxCacheSizeInBytes = "134217728", "134217728"
  SettingsPlusFrame.list:Select("Sound_MaxCacheSizeInBytes")
  local f = SettingsPlusFrame.details.slider.frame
  if f.cb then f.cb(3) else f:Fire("OnValueChanged", 3) end
  runTimers()
  assert(cvars.Sound_MaxCacheSizeInBytes == "268435456", "cache " .. tostring(cvars.Sound_MaxCacheSizeInBytes))
end)
step("raid set leaves sound alone", function()
  SP.editRaid = true
  assert(SP:CVarFor(SP.SettingByCVar.Sound_NumChannels) == "Sound_NumChannels")
  SP.editRaid = nil
end)
step("camera tab, then back to graphics; an unknown saved tab falls back", function()
  SettingsPlusFrame.tabs[2]:Fire("OnClick") runTimers()
  assert(SP.db.tab == "camera")
  assert(SP:TabOf(SP.SettingByCVar.cameraIndirectOffset) == "camera")
  assert(SettingsPlusFrame.details.setting and SP:TabOf(SettingsPlusFrame.details.setting) == "camera")
  assert(not SettingsPlusFrame.bar.set:IsShown())
  SettingsPlusFrame.tabs[1]:Fire("OnClick") runTimers()
  assert(SP.db.tab == "graphics")
  SP.db.tab = "nothing" SP:RefreshWindow() runTimers()
  assert(SettingsPlusFrame.tabs[1].sel:IsShown())
  SP.db.tab = "graphics"
end)
step("a missing icon file falls back to the next one", function()
  _G.GetFileIDFromPath = function(path) if not path:find("selfiecamera") then return 1 end end
  SettingsPlusFrame.list:Select("screenshotQuality") runTimers()
  local tex = SettingsPlusFrame.details.icon:GetTexture()
  assert(tex and tex:find("EagleEye"), tostring(tex))
  _G.GetFileIDFromPath = nil
end)
step("zoom test starts and stops", function()
  _G.GetCameraZoom = function() return 10 end
  SlashCmdList.SETTINGSPLUS("zoomtest")
  SlashCmdList.SETTINGSPLUS("zoomtest")
  _G.GetCameraZoom = nil
end)
step("restore snapshot", function()
  cvars.farclip = "9000"
  SlashCmdList.SETTINGSPLUS("snapshot restore")
  assert(cvars.farclip == "3000", "farclip " .. cvars.farclip)
  SlashCmdList.SETTINGSPLUS("welcome")
  assert(SettingsPlusWelcome:IsShown())
  SettingsPlusWelcome:Hide()
end)
step("a new snapshot replaces the old one (slash, then minimap right-click)", function()
  cvars.farclip = "7000"
  SlashCmdList.SETTINGSPLUS("snapshot")
  assert(SettingsPlusWelcome:IsShown() and SettingsPlusWelcome.retake)
  SettingsPlusWelcome.snap.button:Fire("OnClick") -- confirm popup accepts at once here
  assert(SP.db.snapshot.cvars.farclip == "7000", "farclip " .. tostring(SP.db.snapshot.cvars.farclip))
  assert(not SettingsPlusWelcome:IsShown() and SettingsPlusFrame:IsShown())
  SlashCmdList.SETTINGSPLUS("welcome")
  assert(not SettingsPlusWelcome.retake, "plain welcome offers restore")
  SettingsPlusWelcome:Hide()
  cvars.farclip = "10000"
end)
step("the window always opens on the first tab", function()
  SettingsPlusFrame.tabs[3]:Fire("OnClick") runTimers()
  assert(SP.db.tab == "sound")
  SlashCmdList.SETTINGSPLUS("") assert(not SettingsPlusFrame:IsShown())
  SlashCmdList.SETTINGSPLUS("") runTimers()
  assert(SettingsPlusFrame:IsShown() and SP.db.tab == "graphics", tostring(SP.db.tab))
end)
step("level arrows", function()
  -- Only outside the game's range (Game Min 3000 .. Game Max 10000), up to max 20000 / min 500.
  local farclip = SP.SettingByCVar.farclip
  assert(SP.LevelOf(farclip, 3000, 1000) == nil and SP.LevelOf(farclip, 10000, 1000) == nil, "inside")
  local l, up = SP.LevelOf(farclip, 11000, 1000) assert(l == 1 and up, tostring(l))
  l, up = SP.LevelOf(farclip, 15000, 1000) assert(l == 2 and up, tostring(l))
  l, up = SP.LevelOf(farclip, 18000, 1000) assert(l == 3 and up, tostring(l))
  l, up = SP.LevelOf(farclip, 20000, 1000) assert(l == 3 and up, "top")
  l, up = SP.LevelOf(farclip, 2500, 1000) assert(l == 1 and not up, tostring(l))
  l, up = SP.LevelOf(farclip, 500, 1000) assert(l == 3 and not up)
  -- Game Max 128 MB; 256 MB is one of two steps past it.
  local mem = SP.SettingByCVar.Sound_MaxCacheSizeInBytes
  l = SP.LevelOf(mem, 268435456, 134217728) assert(l == 2, tostring(l))
  l = SP.LevelOf(mem, 536870912, 134217728) assert(l == 3, tostring(l))
  assert(SP.LevelOf(SP.SettingByCVar.dynamicLod, 0, 1) == nil, "toggle")
  -- No game option: the range is Console Default.
  local doodad = SP.SettingByCVar.wmoDoodadDist
  assert(SP.LevelOf(doodad, 2000, 2000) == nil)
  assert(SP.LevelOf(doodad, 2250, 2000) == 1)
end)
step("menu filters", function()
  local f = SettingsPlusFrame
  assert(f and f:IsShown(), "window open")
  local ok = SP.GameRange(SP.SettingByCVar.farclip) assert(ok == 3000)
  local lo, hi = SP.GameRange(SP.SettingByCVar.lodObjectCullSize, 10)
  assert(lo and hi and lo <= hi, "lowerIsMore range ordered")
end)
step("screenshot format: a word in the CVar, a position in Settings+", function()
  local s = SP.SettingByCVar.screenshotFormat
  assert(SP:GetValue(s) == 1 and SP:GetDefault(s) == 1, "jpeg is 1")
  assert(SP:SetValue(s, 2), "set png")
  assert(C_CVar.GetCVar("screenshotFormat") == "png", C_CVar.GetCVar("screenshotFormat"))
  assert(SP:SetValue(s, 3) and C_CVar.GetCVar("screenshotFormat") == "tga")
  assert(SP.LevelOf(s, 3, 1) == nil, "no arrows")
  SP:DefaultAll()
  assert(C_CVar.GetCVar("screenshotFormat") == "jpeg", "back to default")
end)
step("profiles: save, use, rename, overwrite, delete", function()
  local f = SettingsPlusFrame
  -- Popups get their data, as in game.
  local show = StaticPopup_Show
  _G.StaticPopup_Show = function(which, _, _, data)
    local d = StaticPopupDialogs[which]
    if d and d.OnAccept and not d.hasEditBox then d.OnAccept({ data = data }) end
  end
  SP.db.tab = "profiles"
  SP:RefreshWindow() runTimers()
  local p = f.profiles
  assert(p:IsShown() and not f.list:IsShown() and not f.details:IsShown(), "profiles panel shown")
  assert(p.empty:IsShown(), "empty text")
  C_CVar.SetCVar("farclip", "12000")
  p:SaveNew("  Screenshots  ")
  assert(SP:GetProfile("Screenshots") and p.selected == "Screenshots", "saved, trimmed, selected")
  assert(SP:ProfileDiffCount("Screenshots") == 0)
  assert(SP:GetProfile("Screenshots").cvars.RAIDfarclip, "raid set saved too")
  C_CVar.SetCVar("farclip", "5000")
  SP:RefreshWindow() runTimers()
  assert(SP:ProfileDiffCount("Screenshots") == 1)
  assert(p.details.use:IsShown(), "use button")
  p.details.use:Fire("OnClick")
  assert(C_CVar.GetCVar("farclip") == "12000", "profile applied")
  -- Same name again asks to write over it.
  C_CVar.SetCVar("farclip", "8000")
  p:SaveNew("Screenshots")
  assert(SP:GetProfile("Screenshots").cvars.farclip == "8000", "overwritten after asking")
  p:Rename("Screenshots", "Shots")
  assert(SP:GetProfile("Shots") and not SP:GetProfile("Screenshots") and p.selected == "Shots", "renamed")
  assert(SP:ProfileInUse() == "Shots", "rename keeps the profile in use")
  p:SaveNew("Raid")
  -- Two profiles with the same values: only the one last saved or used is in use.
  assert(SP:ProfileDiffCount("Shots") == 0 and SP:ProfileInUse() == "Raid", "only the last saved is in use")
  SP:ApplyProfile("Shots")
  assert(SP:ProfileInUse() == "Shots", "using a profile makes it the one in use")
  SP:ApplyProfile("Raid")
  p:Rename("Raid", "Shots")
  assert(SP:GetProfile("Raid"), "rename onto an existing name refused")
  assert(#SP:ProfileNames() == 2 and SP:ProfileNames()[1] == "Raid", "sorted")
  p.selected = "Raid"
  p.details.delete:Fire("OnClick")
  assert(not SP:GetProfile("Raid") and p.selected == "Shots", "deleted, next selected")
  assert(SP:ProfileInUse() == nil, "deleting the profile in use leaves none in use")
  for i = 1, SP.MAX_PROFILES + 2 do SP:SaveProfile("P" .. i) end
  assert(#SP:ProfileNames() == SP.MAX_PROFILES, "capped")
  for _, n in ipairs(SP:ProfileNames()) do SP:DeleteProfile(n) end
  _G.StaticPopup_Show = show
  SlashCmdList.SETTINGSPLUS("texture")
  SP.db.tab = "graphics"
  SP:RefreshWindow() runTimers()
  assert(f.list:IsShown() and not p:IsShown(), "back to graphics")
end)
step("minimap button", function()
  _G.Minimap = newWidget("Frame")
  _G.GetCursorPosition = function() return 0, 0 end
  SP:UpdateMinimapButton()
  assert(SettingsPlusMinimapButton and SettingsPlusMinimapButton:IsShown())
  SlashCmdList.SETTINGSPLUS("minimap")
  assert(not SettingsPlusMinimapButton:IsShown())
  SlashCmdList.SETTINGSPLUS("minimap")
  SettingsPlusMinimapButton:Fire("OnClick")
  SettingsPlusMinimapButton:Fire("OnClick")
  SettingsPlusMinimapButton:Fire("OnClick", "RightButton")
  assert(SettingsPlusWelcome:IsShown() and SettingsPlusWelcome.retake, "right-click")
  SettingsPlusWelcome:Hide()
end)
step("every setting shows in details", function()
  for _, s in ipairs(SP.Settings) do SettingsPlusFrame.list:Select(s.cvar) end
end)
step("every locale has the names", function()
  for code in pairs(SP.Locales) do
    SP.db.locale = code
    SP:ApplyLocale()
    for _, s in ipairs(SP.Settings) do assert(type(SP.L["N_" .. s.cvar]) == "string") end
    assert(SP.L.CHANGED_COUNT:format(3))
    assert(SP.L.MSG_REVERTED:format(2))
    assert(SP.L.LEVEL:format(2))
  end
  SP.db.locale = nil
  SP:ApplyLocale()
end)
step("close", function() SlashCmdList.SETTINGSPLUS("") assert(not SettingsPlusFrame:IsShown()) end)
step("help", function() SlashCmdList.SETTINGSPLUS("help") end)
step("release build: developer tools are refused", function()
  local SP = _G.SettingsPlus
  local probe, ran = SP.Probe, false
  SP.Probe = function() ran = true end
  SP.DEV = false
  SlashCmdList.SETTINGSPLUS("probe")
  SlashCmdList.SETTINGSPLUS("help")
  SP.DEV = true
  assert(not ran, "probe ran in a release build")
  SlashCmdList.SETTINGSPLUS("probe farclip")
  SP.Probe = probe
  assert(ran, "probe did not run in a dev build")
end)

print(failures == 0 and "SMOKE OK" or ("SMOKE FAILED: " .. failures))
os.exit(failures == 0 and 0 or 1)
