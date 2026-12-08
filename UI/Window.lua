-- The Settings+ window, laid out like Profession Journal's journal page, which copies the game's
-- Professions window (measured there with /pj dump):
--   window      673x674 portrait frame (Professions: 673x594); background art Profession-Background-Template2 from (3,21)
--   content     from (5,72) to 2 px from the right and 5 px from the bottom
--   header box  framed box (summary list background + common-insideframe), 100 high, 5 px in from the right
--   list        304 wide under the header: search 189x20 at (13,8), Filter at (206,9), scroll box from
--               (8,35); group headers 25 high, settings 20 high (indented 10), spacer 10, divider 1
--   details     the rest, 5 px from the right: card art + common-insideframe, icon at (28,28),
--               name at (89,27), description at (27,87) 305 wide, then value, values and buttons
local _, SP = ...
local S = SP.Style

local ICON = "Interface\\Icons\\inv_tinkermodule_yellow"
-- 80 px taller than the Professions window, so the details panel has room for its text.
local WIDTH, HEIGHT = 673, 674
local HEADER_H, ROW_H, DIVIDER_H, SPACER_H = 25, 20, 1, 10
local INDENT = 10
local PAST_COLOR = { 1, 0.5, 0.1 }
-- Icons by file name in Interface\Icons. A list means: the first one this client has.
local CAMERA_ICONS = { "inv_misc_-selfiecamera_02", "inv_misc_selfiecamera_02", "Ability_Hunter_EagleEye" }
local GROUP_ICON = {
  view = "INV_Misc_Spyglass_03",
  ground = "INV_Misc_Herb_10",
  shadow = "Spell_Shadow_Twilight",
  water = "Spell_Frost_SummonWaterElemental",
  effects = "Spell_Holy_MagicalSentry",
  ao = { "Spell_Shadow_SealOfKings", "Spell_Shadow_Twilight" },
  camera = { "inv_jewelcrafting_815_focusinglens", "Ability_Hunter_EagleEye" },
  cameraCollision = CAMERA_ICONS,
  screenshot = CAMERA_ICONS,
}

-- The icon's path, or nil when the client has no such file (a missing file shows as an empty
-- frame, not as the usual question mark). Without GetFileIDFromPath every name is taken as is.
local function iconPath(names)
  if not names then return nil end
  if type(names) == "string" then names = { names } end
  for _, name in ipairs(names) do
    -- A name with a folder in it is a full path.
    local path = name:find("\\", 1, true) and name or ("Interface\\Icons\\" .. name)
    if not GetFileIDFromPath or GetFileIDFromPath(path) then return path end
  end
end

local frame
local state = { search = "", onlyChanged = false, onlyPast = false, noMenu = false, pastMenu = false, selected = nil }

local function tabOf(key)
  for _, t in ipairs(SP.Tabs) do if t.key == key then return t end end
end
local function tabIcon(key)
  local t = tabOf(key)
  return t and iconPath(t.icon)
end
-- The tab shown: graphics or sound (kept between sessions; a tab that no longer exists,
-- like the old camera tab, falls back to graphics).
local function currentTab()
  local tab = SP.db and SP.db.tab
  if tab and tabOf(tab) then return tab end
  return "graphics"
end

local function setAtlasOr(tex, atlas, useSize, r, g, b, a)
  if S.HasAtlas(atlas) then tex:SetAtlas(atlas, useSize) return true end
  if r then tex:SetColorTexture(r, g, b, a) end
  return false
end

------------------------------------------------------------------------
-- Values
------------------------------------------------------------------------
local function fmt(v)
  if not v then return "?" end
  if v == math.floor(v) then return tostring(math.floor(v)) end
  return ("%.2f"):format(v)
end

-- The value as the player reads it: Off/On or the number.
local function valueText(s, v)
  if not v then return "-" end
  if s.kind == "toggle" then return v >= 1 and SP.L.ON or SP.L.OFF end
  if s.choices then return s.choiceNames and s.choiceNames[v] or tostring(s.choices[v] or v) end
  if s.unit == "MB" then return fmt(v / 1048576) .. " MB" end
  if s.unit == "KB" then return math.floor(v / 1024 + 0.5) .. " KB" end
  return fmt(v)
end

-- The game menu option that overwrites the setting: under Graphics Quality (where the Base Game
-- Quality slider sets them all), under Advanced, under Controls or under Audio (not graphics at all).
local ADVANCED_MENU = { TEXFILTER = true, SHARPNESS = true }
local CONTROLS_MENU = { CAMERA = true, WATERCOLL = true }
local AUDIO_MENU = { CHANNELS = true, CACHE = true, REVERB = true, LOWPASS = true, LOOPMUSIC = true,
  EMOTE = true, PET = true, ERRORSPEECH = true }
local function menuText(s)
  local L = SP.L
  if s.menuUnchecked then return L.TIP_MENU_UNCHECKED end
  if not s.menu then return L.TIP_MENU_NONE end
  local option = L["MENU_" .. s.menu]
  local where = (ADVANCED_MENU[s.menu] and L.TIP_MENU_ADVANCED)
    or (CONTROLS_MENU[s.menu] and L.TIP_MENU_CONTROLS) or (AUDIO_MENU[s.menu] and L.TIP_MENU_AUDIO)
    or L.TIP_MENU_QUALITY
  return L.TIP_MENU:format(where:format(option))
end

local function isUntested(s, v)
  return v and s.maxBy == "addon" and not s.lowerIsMore and v > s.tested
end

-- Past what the game's own options set: above Game Max (below it for lowerIsMore settings), or
-- past Console Default when no game option sets the setting. Settings kept to the game's own
-- range (maxBy "game") and toggles never are. Shown in orange, with the own-risk warning.
local function isPastGame(s, v)
  if not v or s.kind == "toggle" or s.maxBy == "game" then return false end
  local edge = s.gameMax or SP:GetDefault(s)
  if not edge then return false end
  if s.lowerIsMore then return v < edge - 1e-6 end
  return v > edge + 1e-6
end

-- Dev mode only (SP.DEV): what is not yet tested about a setting, as lines for the marker's
-- tooltip; nil when everything is.
local function devNotes(s)
  if not SP.DEV then return nil end
  local L, notes = SP.L, {}
  -- Settings kept to the game's own range (maxBy "game") need no test of how far they go.
  if s.kind ~= "toggle" and s.maxBy ~= "game" and s.tested then
    if s.lowerIsMore and s.tested > s.min then
      notes[#notes + 1] = L.DEV_TESTED_DOWN_TO:format(valueText(s, s.tested))
    elseif not s.lowerIsMore and s.tested < s.max then
      notes[#notes + 1] = L.DEV_TESTED_UP_TO:format(valueText(s, s.tested))
    end
  end
  if s.unconfirmed then notes[#notes + 1] = L.DEV_UNCONFIRMED end
  return #notes > 0 and notes or nil
end

-- Changed: no longer at its snapshot value (in the set being changed).
local function isChanged(s)
  local name = SP:CVarFor(s)
  return name ~= nil and SP:ChangedFromSnapshot(name)
end

------------------------------------------------------------------------
-- Tooltip (list rows)
------------------------------------------------------------------------
local function showTip(owner, s)
  local L = SP.L
  GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
  GameTooltip:AddLine(L["N_" .. s.cvar], 1, 0.82, 0)
  GameTooltip:AddLine(L.TIP_CVAR:format(SP:CVarFor(s) or s.cvar), 0.5, 0.5, 0.5)
  GameTooltip:AddLine(" ")
  GameTooltip:AddLine(L["D_" .. s.cvar], 1, 1, 1, true)
  local v = SP:GetValue(s)
  GameTooltip:AddLine(" ")
  if SP:CVarFor(s) then
    GameTooltip:AddLine(L.TIP_NOW:format(valueText(s, v)), 0.9, 0.9, 0.9)
    GameTooltip:AddLine(L.TIP_DEFAULT:format(valueText(s, SP:GetDefault(s))), 0.9, 0.9, 0.9)
    GameTooltip:AddLine(L.TIP_RECOMMENDED:format(valueText(s, s.rec)), 0.9, 0.9, 0.9)
  else
    GameTooltip:AddLine(L.NO_RAID_TWIN, 1, 0.5, 0.1, true)
  end
  GameTooltip:AddLine(" ")
  GameTooltip:AddLine(menuText(s), 0.6, 0.8, 1, true)
  GameTooltip:Show()
end

------------------------------------------------------------------------
-- List rows (as Profession Journal's recipe list)
------------------------------------------------------------------------
local function buildHeader(f)
  if f.spBuilt then return end
  f.spBuilt = true
  f.bg = f:CreateTexture(nil, "ARTWORK")
  f.bg:SetAllPoints()
  setAtlasOr(f.bg, "common-button-list-collapseExpand", false, 0.25, 0.12, 0.05, 0.9)
  f.hl = f:CreateTexture(nil, "HIGHLIGHT")
  f.hl:SetAllPoints()
  setAtlasOr(f.hl, "common-button-list-collapseExpand", false, 1, 0.8, 0.3, 0.1)
  f.hl:SetBlendMode("ADD")
  f.hl:SetAlpha(0.5)
  -- Text and +/- sit on a child frame so the highlight never covers them.
  f.textLayer = CreateFrame("Frame", nil, f)
  f.textLayer:SetAllPoints()
  f.textLayer:SetFrameLevel(f:GetFrameLevel() + 2)
  f.label = f.textLayer:CreateFontString(nil, "OVERLAY", "Game15Font_Shadow")
  f.label:SetPoint("TOPLEFT", 8, -5)
  f.label:SetSize(233, 15)
  f.label:SetJustifyH("LEFT")
  f.label:SetWordWrap(false)
  local function gold()
    local c = NORMAL_FONT_COLOR
    f.label:SetTextColor(c and c.r or 1, c and c.g or 0.82, c and c.b or 0)
  end
  gold()
  f:HookScript("OnEnter", function() f.label:SetTextColor(1, 1, 1) end)
  f:HookScript("OnLeave", gold)
  f:HookScript("OnHide", gold)
  f.iconBox = CreateFrame("Frame", nil, f.textLayer)
  f.iconBox:SetSize(20, 20)
  f.iconBox:SetPoint("TOPLEFT", 245, -2.5)
  f.icon = f.iconBox:CreateTexture(nil, "ARTWORK")
  f.icon:SetPoint("CENTER")
end

local function setCollapsed(f, collapsed)
  if collapsed then
    if not setAtlasOr(f.icon, "common-button-list-plus", true) then
      f.icon:SetTexture("Interface\\Buttons\\UI-PlusButton-Up")
      f.icon:SetSize(14, 14)
    end
  elseif setAtlasOr(f.icon, "common-button-list-minus") then
    f.icon:SetSize(13, 4)
  else
    f.icon:SetTexture("Interface\\Buttons\\UI-MinusButton-Up")
    f.icon:SetSize(14, 14)
  end
end

-- The game's normal range: what its own options set at their lowest and highest (Game Min and
-- Game Max). A side not measured, or a setting no option sets, falls back to def (Console
-- Default). Returns lo, hi, or nil.
function SP.GameRange(s, def)
  local lo, hi = s.gameMin or def, s.gameMax or def
  if not lo or not hi then return nil end
  if lo > hi then lo, hi = hi, lo end
  return lo, hi
end

-- How far v is outside the game's normal range: nil (inside it), 1, 2 or 3 (a third of the way
-- from the game's edge to the end of Settings+' range each; 3 also above what has been tested),
-- and whether it is above (true) or below it. Toggles and settings kept to the game's own range
-- (maxBy "game") never are. Positions in a value list count as steps.
function SP.LevelOf(s, v, def)
  if not v or s.kind == "toggle" or s.maxBy == "game" then return nil end
  local lo, hi = SP.GameRange(s, def)
  if not lo then return nil end
  local up
  if v > hi + 1e-6 then up = true elseif v < lo - 1e-6 then up = false else return nil end
  if isUntested(s, v) then return 3, up end
  -- Upwards the range ends at the tested value when the rest is untried (maxBy "addon").
  local top = s.max
  if s.maxBy == "addon" and not s.lowerIsMore and s.tested and s.tested < top then top = s.tested end
  local pos, from, edge = v, up and hi or lo, up and top or s.min
  if s.values then
    pos, from, edge = SP:ValueIndex(s, pos), SP:ValueIndex(s, from), SP:ValueIndex(s, edge)
  end
  local span = edge - from
  if span == 0 or (up and pos >= edge) or (not up and pos <= edge) then return 3, up end
  return math.max(1, math.min(3, math.ceil((pos - from) / span * 3 - 1e-6))), up
end

-- Settings+ can take it past the game's own options: no option sets it at all, or Settings+'
-- range goes further than the option does.
local function notInMenus(s) return not s.menu end
local function pastMenus(s)
  if not s.menu or s.kind == "toggle" or s.maxBy == "game" then return false end
  local lo, hi = SP.GameRange(s, SP:GetDefault(s))
  return lo ~= nil and (s.max > hi + 1e-6 or s.min < lo - 1e-6)
end

-- The Professions window's skill-up arrow for the level: green (1), yellow (2) or orange (3);
-- the yellow and orange icons themselves look double and triple. Up or down.
local LEVEL_ATLAS = { "Professions-Icon-Skill-Low", "Professions-Icon-Skill-Medium", "Professions-Icon-Skill-High" }
local LEVEL_COLOR = { { 0.25, 1, 0.25 }, { 1, 0.9, 0.1 }, { 1, 0.5, 0.15 } }
local function showLevel(tex, level, up)
  if not level then tex:Hide() return end
  if S.HasAtlas(LEVEL_ATLAS[level]) then
    tex:SetAtlas(LEVEL_ATLAS[level])
    tex:SetVertexColor(1, 1, 1)
  else
    tex:SetTexture("Interface\\Buttons\\Arrow-Up-Up")
    tex:SetVertexColor(unpack(LEVEL_COLOR[level]))
  end
  -- Pointing down for values below the game's range.
  if tex.SetRotation then tex:SetRotation(up and 0 or math.pi) end
  tex:Show()
end
-- The level arrows as text: the same markup for the marks at the slider and the arrows before
-- the values, so they all come out alike. Drawn from the atlas's own file (|T), at its own
-- shape, MARK_H high; pointing down with the file's top and bottom swapped. Where the client
-- gives no file for the atlas: |A (up only), and nil for down.
local MARK_H = 12
local function atlasParts(level)
  local atlas = LEVEL_ATLAS[level]
  if not S.HasAtlas(atlas) then return nil end
  local info = C_Texture.GetAtlasInfo(atlas)
  local file = info.file or info.filename
  local l, r, t, b = info.leftTexCoord, info.rightTexCoord, info.topTexCoord, info.bottomTexCoord
  if not (file and l and r and t and b and info.width and info.height) or r <= l or b <= t or info.height <= 0 then
    return atlas
  end
  return atlas, file, info, l, r, t, b
end
local function px(v) return math.floor(v + 0.5) end
-- The width of an arrow MARK_H high.
local function markWidth()
  local _, file, info = atlasParts(1)
  if not (file and info) then return 10 end
  return math.max(1, px(MARK_H * info.width / info.height))
end
local function levelMarkup(level, down, yOff)
  local atlas, file, info, l, r, t, b = atlasParts(level)
  if not atlas then return nil end
  local w = markWidth()
  if not (file and info and l and r and t and b) then
    if down then return nil end
    return ("|A:%s:%d:%d:0:%d|a"):format(atlas, MARK_H, w, yOff or 0)
  end
  local fw, fh = info.width / (r - l), info.height / (b - t)
  local top, bottom = px(t * fh), px(b * fh)
  if down then top, bottom = bottom, top end
  return ("|T%s:%d:%d:0:%d:%d:%d:%d:%d:%d:%d|t"):format(tostring(file), MARK_H, w, yOff or 0, px(fw), px(fh),
    px(l * fw), px(r * fw), top, bottom)
end
-- The arrow before a value in the text, or nothing. yOff moves it down to sit level with the letters.
local function levelIcon(level, yOff)
  local m = levelMarkup(level, false, yOff)
  return m and (m .. " ") or ""
end
-- Empty room as wide as levelIcon, so a line under an arrowed line starts where its text does.
local function levelIndent()
  if not S.HasAtlas(LEVEL_ATLAS[1]) then return "" end
  return ("|TInterface\\Common\\spacer:%d:%d|t "):format(MARK_H, markWidth())
end

local function buildEntry(f)
  if f.spBuilt then return end
  f.spBuilt = true
  local x = INDENT
  f.sel = f:CreateTexture(nil, "OVERLAY")
  f.sel:SetSize(267, 19)
  f.sel:SetPoint("TOPLEFT", x - 3, -1.5)
  setAtlasOr(f.sel, "Professions_Recipe_Active", false, 1, 0.82, 0, 0.18)
  f.hl = f:CreateTexture(nil, "HIGHLIGHT")
  f.hl:SetSize(309, 21)
  f.hl:SetPoint("TOPLEFT", x - 24, -0.5)
  setAtlasOr(f.hl, "Professions_Recipe_Hover", false, 1, 1, 1, 0.08)
  -- How far the value is outside the game's range: up to three skill-up arrows, side by side.
  f.level = f:CreateTexture(nil, "OVERLAY")
  f.level:SetSize(13, 15)
  f.level:SetPoint("LEFT", x + 2, 0)
  f.level:Hide()
  f.label = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight_NoShadow")
  f.label:SetPoint("TOPLEFT", x + 22, -4)
  f.label:SetPoint("RIGHT", -64, 0)
  f.label:SetHeight(12)
  f.label:SetJustifyH("LEFT")
  f.label:SetWordWrap(false)
  f.value = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight_NoShadow")
  f.value:SetPoint("RIGHT", -8, 0)
  f.value:SetWidth(56)
  f.value:SetJustifyH("RIGHT")
end

------------------------------------------------------------------------
-- List
------------------------------------------------------------------------
local function matches(s)
  local text = state.search:lower()
  if text ~= "" then
    local name = (SP.L["N_" .. s.cvar] or ""):lower()
    if not (name:find(text, 1, true) or s.cvar:lower():find(text, 1, true)) then return false end
  end
  if state.onlyChanged and not isChanged(s) then return false end
  if state.onlyPast and not isPastGame(s, SP:GetValue(s)) then return false end
  -- The two kinds of setting are either-or: with both checked, a setting of either kind shows.
  if state.noMenu or state.pastMenu then
    if not ((state.noMenu and notInMenus(s)) or (state.pastMenu and pastMenus(s))) then return false end
  end
  return true
end

local function createList(parent)
  local L = SP.L
  local b = CreateFrame("Frame", nil, parent)

  b.bgFallback = b:CreateTexture(nil, "BACKGROUND", nil, -1)
  b.bgFallback:SetAllPoints()
  b.bgFallback:SetColorTexture(0.05, 0.04, 0.03, 0.9)
  b.bg = S.NineSliceArt(b, "BACKGROUND", 60)
  if b.bg:SetAtlas("Professions-background-summarylist") then b.bgFallback:Hide() end

  local search = CreateFrame("EditBox", nil, b, "SearchBoxTemplate")
  search:SetSize(189, 20)
  search:SetPoint("TOPLEFT", 13, -8)
  search:SetAutoFocus(false)
  if search.Instructions then search.Instructions:SetText(L.SEARCH) end
  search:HookScript("OnTextChanged", function(self)
    state.search = self:GetText() or ""
    SP:RefreshWindow()
  end)

  local function isCleared() return not (state.onlyChanged or state.onlyPast or state.noMenu or state.pastMenu) end
  local function clearFilters()
    state.onlyChanged, state.onlyPast, state.noMenu, state.pastMenu = false, false, false, false
    SP:RefreshWindow()
  end
  local function buildMenu(_, root)
    root:CreateCheckbox(L.FILTER_CHANGED, function() return state.onlyChanged end, function()
      state.onlyChanged = not state.onlyChanged
      SP:RefreshWindow()
    end)
    root:CreateCheckbox(L.FILTER_PAST, function() return state.onlyPast end, function()
      state.onlyPast = not state.onlyPast
      SP:RefreshWindow()
    end)
    if root.CreateDivider then root:CreateDivider() end
    root:CreateCheckbox(L.FILTER_NO_MENU, function() return state.noMenu end, function()
      state.noMenu = not state.noMenu
      SP:RefreshWindow()
    end)
    root:CreateCheckbox(L.FILTER_PAST_MENU, function() return state.pastMenu end, function()
      state.pastMenu = not state.pastMenu
      SP:RefreshWindow()
    end)
  end

  local ok, filter = pcall(CreateFrame, "DropdownButton", nil, b, "WowStyle1FilterDropdownTemplate")
  if ok and filter and filter.SetupMenu then
    filter:SetupMenu(buildMenu)
    if filter.SetIsDefaultCallback then pcall(filter.SetIsDefaultCallback, filter, isCleared) end
    if filter.SetDefaultCallback then pcall(filter.SetDefaultCallback, filter, clearFilters) end
  else
    filter = S.Button(b, L.FILTER, 90, function(self)
      if MenuUtil and MenuUtil.CreateContextMenu then MenuUtil.CreateContextMenu(self, buildMenu) end
    end)
    filter:SetHeight(20)
  end
  filter:SetPoint("TOPLEFT", 206, -9)

  -- Clear button: the red X on the Filter button's top-right corner, as in the game.
  local reset = type(filter.ResetButton) == "table" and filter.ResetButton or nil
  if not reset then
    reset = CreateFrame("Button", nil, filter)
    reset:SetSize(20, 20)
    reset:SetPoint("CENTER", filter, "TOPRIGHT", -3, 0)
    local t = reset:CreateTexture(nil, "ARTWORK")
    t:SetAllPoints()
    if not setAtlasOr(t, "auctionhouse-ui-filter-redx") then t:SetTexture("Interface\\Buttons\\UI-StopButton") end
    local hl = reset:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    if setAtlasOr(hl, "auctionhouse-ui-filter-redx") then hl:SetBlendMode("ADD") hl:SetAlpha(0.4) end
  end
  reset:SetFrameLevel(filter:GetFrameLevel() + 5)
  reset:SetScript("OnClick", function()
    clearFilters()
    PlaySound((SOUNDKIT and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON) or 856)
  end)
  reset:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(L.CLEAR_FILTERS)
    GameTooltip:Show()
  end)
  reset:SetScript("OnLeave", function() GameTooltip:Hide() end)
  b.reset = reset
  b.isCleared = isCleared

  b.empty = S.Text(b, "GameFontDisable", "")
  b.empty:SetPoint("TOP", 0, -60)
  b.empty:SetWidth(260)

  if not (CreateScrollBoxListLinearView and ScrollUtil and CreateDataProvider) then
    b.empty:SetText("This client has no ScrollBox; the list cannot be shown.")
    function b:SetData() end
    return b
  end

  local box = CreateFrame("Frame", nil, b, "WowScrollBoxList")
  box:SetPoint("TOPLEFT", 8, -35)
  box:SetPoint("BOTTOMRIGHT", -20, 5)
  local bar = CreateFrame("EventFrame", nil, b, "MinimalScrollBar")
  bar:SetPoint("TOPLEFT", box, "TOPRIGHT", 0, 0)
  bar:SetPoint("BOTTOMLEFT", box, "BOTTOMRIGHT", 0, 0)
  local view = CreateScrollBoxListLinearView(5, 5, 0, 5, 1)
  b.box = box

  local function initHeader(f, d)
    buildHeader(f)
    f.label:SetText(SP.L[d.group.label])
    setCollapsed(f, d.collapsed)
    f:SetScript("OnClick", function(self)
      if self.SetChecked then self:SetChecked(false) end
      SP.db.collapsed = SP.db.collapsed or {}
      SP.db.collapsed[d.group.key] = not SP.db.collapsed[d.group.key] or nil
      PlaySound((SOUNDKIT and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON) or 856)
      SP:RefreshWindow()
    end)
  end

  local function initEntry(f, d)
    buildEntry(f)
    local s = d.setting
    f.sel:SetShown(state.selected == s.cvar)
    f.label:SetText(SP.L["N_" .. s.cvar])
    local v = SP:GetValue(s)
    if SP:CVarFor(s) then
      f.label:SetTextColor(1, 1, 1)
      f.value:SetText(valueText(s, v))
      if isPastGame(s, v) then f.value:SetTextColor(unpack(PAST_COLOR)) else f.value:SetTextColor(1, 1, 1) end
      showLevel(f.level, SP.LevelOf(s, v, SP:GetDefault(s)))
    else
      f.label:SetTextColor(0.45, 0.42, 0.36)
      f.value:SetText("")
      showLevel(f.level, nil)
    end
    f:SetScript("OnClick", function() b:Select(s.cvar) end)
    f:SetScript("OnEnter", function(self) showTip(self, s) end)
    f:SetScript("OnLeave", function() GameTooltip:Hide() end)
  end

  view:SetElementFactory(function(factory, d)
    if d.kind == "header" then
      factory("CheckButton", initHeader)
    elseif d.kind == "entry" then
      factory("Button", initEntry)
    else
      factory("Frame", function() end)
    end
  end)
  if view.SetElementExtentCalculator then
    view:SetElementExtentCalculator(function(_, d)
      if d.kind == "header" then return HEADER_H end
      if d.kind == "entry" then return ROW_H end
      if d.kind == "divider" then return DIVIDER_H end
      return SPACER_H
    end)
  end
  ScrollUtil.InitScrollBoxListWithScrollBar(box, bar, view)

  -- Rebuilds the list from SP.Groups / SP.Settings with the current search and filters.
  -- Returns the setting to show in the details panel.
  function b:SetData()
    local items, first, selectedStill = {}, nil, nil
    local searching = state.search ~= "" or not isCleared()
    for _, g in ipairs(SP.Groups) do
      local entries = {}
      for _, s in ipairs(SP.Settings) do
        if s.group == g.key and g.tab == currentTab() and matches(s) then entries[#entries + 1] = s end
      end
      -- Alphabetical by the name shown, in the player's language.
      table.sort(entries, function(x, y)
        local a, c = SP.L["N_" .. x.cvar] or x.cvar, SP.L["N_" .. y.cvar] or y.cvar
        if strcmputf8i then return strcmputf8i(a, c) < 0 end
        return a:lower() < c:lower()
      end)
      if #entries > 0 then
        if #items > 0 then items[#items + 1] = { kind = "spacer" } end
        local collapsed = not searching and SP.db.collapsed and SP.db.collapsed[g.key] or false
        items[#items + 1] = { kind = "header", group = g, collapsed = collapsed }
        if not collapsed then
          items[#items + 1] = { kind = "divider" }
          for _, s in ipairs(entries) do items[#items + 1] = { kind = "entry", setting = s } end
        end
        for _, s in ipairs(entries) do
          first = first or s
          if s.cvar == state.selected then selectedStill = s end
        end
      end
    end
    self.empty:SetText(#items == 0 and SP.L.EMPTY or "")
    self.reset:SetShown(not isCleared())
    local retain = ScrollBoxConstants and ScrollBoxConstants.RetainScrollPosition
    box:SetDataProvider(CreateDataProvider(items), retain)
    local s = selectedStill or first
    state.selected = s and s.cvar or nil
    return s
  end

  function b:Select(cvar)
    state.selected = cvar
    box:ForEachFrame(function(f, d)
      d = d or (f.GetElementData and f:GetElementData())
      if d and d.kind == "entry" and f.sel then f.sel:SetShown(d.setting.cvar == cvar) end
    end)
    frame.details:SetSetting(SP.SettingByCVar[cvar])
  end

  return b
end

------------------------------------------------------------------------
-- Details panel (as Profession Journal's recipe panel)
------------------------------------------------------------------------
local function createDetails(parent)
  local L = SP.L
  local d = CreateFrame("Frame", nil, parent)
  d.bgFallback = d:CreateTexture(nil, "BACKGROUND", nil, -1)
  d.bgFallback:SetAllPoints()
  d.bgFallback:SetColorTexture(0.06, 0.05, 0.04, 0.95)
  d.bg = S.CroppedArt(d, "BACKGROUND", 120)
  local okArt = d.bg:SetAtlas("Profession-background-card-Engineering")
    or d.bg:SetAtlas("Profession-background-card-Tailoring")
  d.bgFallback:SetShown(not okArt)
  d.frame = S.NineSliceArt(d, "BORDER", 60)
  d.frame:SetAtlas("common-insideframe")

  -- Group icon in the round frame of the recipe panel's output icon.
  d.iconFrame = CreateFrame("Frame", nil, d)
  d.iconFrame:SetSize(47, 47)
  d.iconFrame:SetPoint("TOPLEFT", 28, -28)
  d.icon = d.iconFrame:CreateTexture(nil, "BORDER")
  d.icon:SetSize(53, 53)
  d.icon:SetPoint("CENTER")
  local mask = d.iconFrame:CreateMaskTexture()
  mask:SetSize(49, 49)
  mask:SetPoint("CENTER")
  mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
  d.icon:AddMaskTexture(mask)
  d.ring = d.iconFrame:CreateTexture(nil, "OVERLAY")
  d.ring:SetSize(68, 68)
  d.ring:SetPoint("CENTER")
  if not setAtlasOr(d.ring, "auctionhouse-itemicon-border-white") then
    d.ring:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
  end

  d.name = d:CreateFontString(nil, "ARTWORK", "GameFontHighlightMed2")
  d.name:SetPoint("TOPLEFT", 89, -27)
  d.name:SetWidth(225)
  d.name:SetJustifyH("LEFT")
  d.sub = d:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
  d.sub:SetPoint("TOPLEFT", d.name, "BOTTOMLEFT", 0, -3)
  d.sub:SetWidth(225)
  d.sub:SetJustifyH("LEFT")
  -- The console variable, under the group (or under the name when the group line is empty).
  d.cvarLine = d:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
  d.cvarLine:SetWidth(225)
  d.cvarLine:SetJustifyH("LEFT")

  d.desc = d:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall2")
  d.desc:SetPoint("TOPLEFT", 27, -87)
  d.desc:SetWidth(305)
  d.desc:SetJustifyH("LEFT")

  -- Which option in the game's own menu overwrites the setting, a blank line under the description.
  d.menuLine = d:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall2")
  d.menuLine:SetPoint("TOPLEFT", d.desc, "BOTTOMLEFT", 0, -13)
  d.menuLine:SetWidth(305)
  d.menuLine:SetJustifyH("LEFT")
  d.menuLine:SetTextColor(0.6, 0.8, 1)

  d.valueTitle = d:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
  d.valueTitle:SetText(L.VALUE_TITLE)

  d.valueText = d:CreateFontString(nil, "ARTWORK", "GameFontHighlightMed2")
  d.valueText:SetWidth(60)
  d.valueText:SetJustifyH("LEFT")

  -- Applies a value a moment after the slider stops moving, so a drag does not change the CVar
  -- (and make the game rebuild shadows or terrain) on every step.
  local token
  -- The slider and "Values:" stay in the same place for every setting. What comes and goes sits
  -- under the values: the own-risk warning (while the slider is past the game's own options), then
  -- the extra information (X_<cvar>).
  local function placeValues()
    d.warning:ClearAllPoints()
    d.warning:SetPoint("TOPLEFT", d.values, "BOTTOMLEFT", 0, -12)
    d.extra:ClearAllPoints()
    d.extra:SetPoint("TOPLEFT", d.warning:IsShown() and d.warning or d.values, "BOTTOMLEFT", 0, -12)
    d:FitValues()
  end
  local function showValue(s, v)
    d.valueText:SetText(valueText(s, v))
    local past = isPastGame(s, v)
    if past then d.valueText:SetTextColor(unpack(PAST_COLOR)) else d.valueText:SetTextColor(1, 1, 1) end
    d.warning:SetShown(past)
    placeValues()
  end
  d.slider = S.StepSlider(d, 255, function(v)
    local s = d.setting
    if not s then return end
    -- A setting with a list of values moves its slider over the positions in the list.
    if s.values then v = s.values[math.floor(v + 0.5)] or s.values[#s.values] end
    v = SP:Clamp(s, v)
    showValue(s, v)
    local mine = {}
    token = mine
    C_Timer.After(0.25, function()
      if token ~= mine or d.setting ~= s then return end
      SP:SetValue(s, v)
    end)
  end)
  d.valueText:SetPoint("LEFT", d.slider.frame, "RIGHT", 6, 0)

  -- Marks at the slider's track, drawn as the arrows before the values (text, so they look the
  -- same): above it, pointing down, green at the console default and orange at the recommended
  -- value, the default in front where they meet; under it, yellow at the snapshot value.
  local function newMark()
    local m = CreateFrame("Frame", nil, d.slider.frame)
    m:SetSize(markWidth(), MARK_H)
    m.text = m:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall2")
    m.text:SetPoint("CENTER")
    m.tex = m:CreateTexture(nil, "OVERLAY") -- only when the arrow cannot be drawn as text
    m.tex:SetAllPoints()
    m:Hide()
    return m
  end
  -- How much lower the single green arrow is drawn where it meets the orange one: the green
  -- atlas has more empty room under its arrow.
  local DEFAULT_DROP = 3
  d.markDefault, d.markRec, d.markSnap = newMark(), newMark(), newMark()
  d.markDefault:SetFrameLevel(d.markRec:GetFrameLevel() + 2)
  function d:PlaceMarks()
    local s = self.setting
    local name = s and SP:CVarFor(s)
    local function x(v)
      if v == nil then return nil end
      if s.values then v = SP:ValueIndex(s, v) end
      return self.slider:OffsetOf(v)
    end
    local xd, xr, xs
    if name and self.slider.frame:IsShown() then
      xd = x(SP:GetDefault(s))
      xr = x(s.rec)
      xs = x(SP:ToNumber(s, SP:SnapshotValue(name)))
    end
    -- On whole screen pixels, as text is drawn: a mark between two pixels comes out a pixel
    -- narrower than the same arrow in the text.
    local track = self.slider.track
    local function onPixel(m, x, y)
      local left, top = track:GetLeft(), track:GetTop()
      local phys = GetPhysicalScreenSize and select(2, GetPhysicalScreenSize())
      local scale = m:GetEffectiveScale()
      if not (left and top and phys and phys > 0 and scale and scale > 0) then return x, y end
      local unit = 768 / phys / scale -- one screen pixel, in the mark's units
      local function snap(v) return math.floor(v / unit + 0.5) * unit end
      return snap(left + x) - left, snap(top + y) - top
    end
    local function place(m, pos, level, above, down)
      if not pos then m:Hide() return end
      local markup = levelMarkup(level, above)
      m.text:SetText(markup or "")
      if markup then m.tex:Hide() else showLevel(m.tex, level, not above) end
      local y = above and (1 + MARK_H - (down or 0)) or -((track:GetHeight() or 0) + 1)
      local x
      x, y = onPixel(m, pos - m:GetWidth() / 2, y)
      m:ClearAllPoints()
      m:SetPoint("TOPLEFT", track, "TOPLEFT", x, y)
      m:Show()
    end
    -- Where the default meets the recommended mark, its single arrow is drawn lower, so the
    -- two arrows end level at the bottom (the default in front).
    local meet = xd and xr and math.abs(xd - xr) < 1
    place(self.markDefault, xd, 1, true, meet and DEFAULT_DROP or 0)
    place(self.markRec, xr, 3, true)
    place(self.markSnap, xs, 2, false)
  end

  d.warning = d:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
  d.warning:SetWidth(305)
  d.warning:SetJustifyH("LEFT")
  d.warning:SetTextColor(unpack(PAST_COLOR))
  d.warning:SetText(L.PAST_GAME_WARNING)

  -- In the top right corner, level with the setting's name: which way gives quality and which
  -- performance, in its tooltip.
  d.quality = CreateFrame("Frame", nil, d)
  d.quality:SetSize(20, 20)
  d.quality:SetPoint("TOPRIGHT", -14, -25)
  d.quality:EnableMouse(true)
  local qualityIcon = d.quality:CreateTexture(nil, "OVERLAY")
  qualityIcon:SetAllPoints()
  qualityIcon:SetTexture("Interface\\DialogFrame\\UI-Dialog-Icon-AlertNew")
  d.quality:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:AddLine(SP.L.QP_TITLE)
    GameTooltip:AddLine(self.text, 1, 1, 1, true)
    GameTooltip:Show()
  end)
  d.quality:SetScript("OnLeave", function() GameTooltip:Hide() end)

  -- Dev mode: a small marker on the corner of the setting's icon on settings not fully tested
  -- yet; its tooltip says what is left.
  d.dev = CreateFrame("Frame", nil, d)
  d.dev:SetSize(18, 18)
  d.dev:SetPoint("CENTER", d.iconFrame, "BOTTOMRIGHT", -3, 3)
  d.dev:SetFrameLevel(d.iconFrame:GetFrameLevel() + 5)
  d.dev:EnableMouse(true)
  local devIcon = d.dev:CreateTexture(nil, "OVERLAY")
  devIcon:SetAllPoints()
  devIcon:SetTexture("Interface\\DialogFrame\\UI-Dialog-Icon-AlertNew")
  d.dev:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:AddLine(SP.L.DEV_UNTESTED, 1, 0.5, 0.1)
    for _, line in ipairs(self.notes or {}) do GameTooltip:AddLine(line, 1, 1, 1, true) end
    GameTooltip:Show()
  end)
  d.dev:SetScript("OnLeave", function() GameTooltip:Hide() end)
  d.dev:Hide()

  d.noTwin = d:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
  d.noTwin:SetWidth(305)
  d.noTwin:SetJustifyH("LEFT")
  d.noTwin:SetText(L.NO_RAID_TWIN)

  d.valuesTitle = d:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
  d.valuesTitle:SetText(L.VALUES_TITLE)
  d.values = d:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall2")
  d.values:SetWidth(305)
  d.values:SetJustifyH("LEFT")
  d.values:SetSpacing(2)
  -- Console Default, on the right on the Game Min line.
  d.valuesRight = d:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall2")
  d.valuesRight:SetPoint("TOPLEFT", d.values, "TOPLEFT", 165, 0)
  d.valuesRight:SetWidth(140)
  d.valuesRight:SetJustifyH("LEFT")
  d.valuesRight:SetWordWrap(false)
  d.extra =d:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall2")
  d.extra:SetWidth(305)
  d.extra:SetJustifyH("LEFT")
  d.extra:SetSpacing(2)
  d.extra:SetTextColor(0.8, 0.8, 0.8)

  d.btnDefault = S.Button(d, L.BTN_DEFAULT, 130, function()
    local s = d.setting
    local v = s and SP:GetDefault(s)
    if v then SP:SetValue(s, v, true) end
  end)
  d.btnDefault:SetPoint("BOTTOMRIGHT", d, "BOTTOM", -4, 11)
  d.btnDefault:HookScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    local s = d.setting
    if s then GameTooltip:AddLine(SP.L.TIP_DEFAULT:format(valueText(s, SP:GetDefault(s))), 1, 0.82, 0) end
    GameTooltip:AddLine(SP.L.TIP_DEFAULT_NOTE, 1, 1, 1, true)
    GameTooltip:Show()
  end)
  d.btnDefault:HookScript("OnLeave", function() GameTooltip:Hide() end)
  d.btnRec = S.Button(d, L.BTN_RECOMMENDED, 130, function()
    if d.setting then SP:SetValue(d.setting, d.setting.rec, true) end
  end)
  d.btnRec:SetPoint("BOTTOMLEFT", d, "BOTTOM", 4, 11)
  d.btnRec:HookScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    local s = d.setting
    if s then GameTooltip:AddLine(SP.L.TIP_RECOMMENDED:format(valueText(s, s.rec)), 1, 0.82, 0) end
    GameTooltip:AddLine(SP.L.TIP_RECOMMENDED_NOTE, 1, 1, 1, true)
    GameTooltip:Show()
  end)
  d.btnRec:HookScript("OnLeave", function() GameTooltip:Hide() end)

  -- A caution for settings known to cause trouble on some screens (s.caution), just above the buttons.
  d.caution = d:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
  d.caution:SetPoint("BOTTOM", d, "BOTTOM", 0, 46)
  d.caution:SetWidth(305)
  d.caution:SetJustifyH("CENTER")
  d.caution:SetTextColor(1, 0.35, 0.25)
  d.caution:Hide()

  -- The values block must stay clear of the buttons, also in languages with longer words and
  -- when the own-risk warning shows. Each try packs it tighter until it fits: blank lines
  -- between the blocks, then none, then a smaller font.
  local SMALLER = _G.GameFontHighlightSmall or _G.GameFontHighlightExtraSmall
  local function overlaps()
    local below = d.caution:IsShown() and d.caution or d.btnDefault
    local last = (d.extra:IsShown() and d.extra) or (d.warning:IsShown() and d.warning) or d.values
    local bottom, top = last:GetBottom(), below:GetTop()
    return bottom and top and bottom < top + 6
  end
  function d:FitValues()
    local blocks = self.valueBlocks
    if not blocks then return end
    self.values:SetFontObject(_G.GameFontHighlightSmall2)
    self.valuesRight:SetFontObject(_G.GameFontHighlightSmall2)
    self.values:SetSpacing(2)
    self.values:SetText(table.concat(blocks, "\n\n"))
    if not overlaps() then self.compact = nil return end
    self.values:SetText(table.concat(blocks, "\n"))
    self.compact = 1
    if not overlaps() or not SMALLER then return end
    self.values:SetFontObject(SMALLER)
    self.valuesRight:SetFontObject(SMALLER)
    self.values:SetSpacing(1)
    self.compact = 2
  end

  d.empty = d:CreateFontString(nil, "OVERLAY", "GameFontDisable")
  d.empty:SetPoint("CENTER")

  local parts = { "iconFrame", "name", "sub", "cvarLine", "desc", "menuLine", "valueTitle", "valueText", "valuesTitle", "values",
    "valuesRight", "btnDefault", "btnRec" }

  function d:SetSetting(s)
    self.setting = s
    self:Refresh()
  end

  function d:Refresh()
    local s = self.setting
    for _, k in ipairs(parts) do self[k]:SetShown(s ~= nil) end
    self.slider.frame:SetShown(s ~= nil)
    self.warning:Hide()
    self.noTwin:Hide()
    self.extra:Hide()
    self.caution:SetShown(s and s.caution and true or false)
    self.quality:SetShown(s ~= nil)
    if s then
      local effect = SP:EffectOf(s)
      local toggle = s.kind == "toggle"
      self.quality.text = SP.L[(effect == "taste" and "QP_TASTE") or (effect == "file" and "QP_FILE")
        or (effect == "unknown" and "QP_UNKNOWN")
        or (effect == "higher" and (toggle and "QP_ON" or "QP_HIGHER")) or (toggle and "QP_OFF" or "QP_LOWER")]
    end
    self.dev.notes = s and devNotes(s)
    self.dev:SetShown(self.dev.notes ~= nil)
    if not s then
      self.empty:SetText(SP.L.EMPTY)
      return
    end
    self.empty:SetText("")
    local L = SP.L
    self.icon:SetTexture(iconPath(s.icon) or iconPath(GROUP_ICON[s.group]) or tabIcon(SP:TabOf(s)) or ICON)
    self.name:SetText(L["N_" .. s.cvar])
    local groupLabel
    for _, g in ipairs(SP.Groups) do if g.key == s.group then groupLabel = L[g.label] end end
    -- The group under the name, unless it reads the same (View distance / View distance).
    local nameText = L["N_" .. s.cvar]
    local showSub = groupLabel and groupLabel ~= nameText
    self.sub:SetText(showSub and groupLabel or "")
    self.cvarLine:ClearAllPoints()
    self.cvarLine:SetPoint("TOPLEFT", showSub and self.sub or self.name, "BOTTOMLEFT", 0, -3)
    self.cvarLine:SetText(L.TIP_CVAR:format(SP:CVarFor(s) or s.cvar))
    if s.caution then self.caution:SetText(L["W_" .. s.cvar]) end
    -- The extra information: the setting's own (X_<cvar>), then a note for its whole group
    -- (GN_<group>), if there is one.
    local extras = {}
    for _, key in ipairs({ "X_" .. s.cvar, "GN_" .. s.group }) do
      if L[key] ~= key then extras[#extras + 1] = L[key] end
    end
    self.extra:SetText(table.concat(extras, " "))
    self.extra:SetShown(#extras > 0)

    -- "Value:" a blank line under the game menu line of the setting with the longest text, so
    -- the slider and the values stay in the same place whichever setting is shown.
    if self.layoutLocale ~= SP.localeCode then
      local most = 0
      for _, other in ipairs(SP.Settings) do
        self.desc:SetText(L["D_" .. other.cvar])
        self.menuLine:SetText(menuText(other))
        local h = (self.desc:GetStringHeight() or 0) + 13 + (self.menuLine:GetStringHeight() or 0)
        if h > most then most = h end
      end
      self.layoutY = math.max(119, 87 + most + 16)
      self.layoutLocale = SP.localeCode
    end
    self.desc:SetText(L["D_" .. s.cvar])
    self.menuLine:SetText(menuText(s))
    local y = self.layoutY
    self.valueTitle:ClearAllPoints()
    self.valueTitle:SetPoint("TOPLEFT", 27, -y)
    self.slider.frame:ClearAllPoints()
    self.slider.frame:SetPoint("TOPLEFT", 27, -(y + 22))
    self.valuesTitle:ClearAllPoints()
    self.valuesTitle:SetPoint("TOPLEFT", self.slider.frame, "BOTTOMLEFT", 0, -16)

    local name = SP:CVarFor(s)
    local v = SP:GetValue(s)
    if name and v then
      if s.values then
        self.slider:Set(1, #s.values, 1, SP:ValueIndex(s, v))
      else
        self.slider:Set(s.min, s.max, s.step, math.max(s.min, math.min(s.max, v)))
      end
      self.slider:SetEnabled(true)
      showValue(s, v)
      self:PlaceMarks()
      self.btnDefault:Enable()
      self.btnRec:Enable()
    else
      self.slider.frame:Hide()
      self.valueText:SetText("")
      self.noTwin:ClearAllPoints()
      self.noTwin:SetPoint("TOPLEFT", 27, -(y + 22))
      self.noTwin:Show()
      placeValues()
      self.btnDefault:Disable()
      self.btnRec:Disable()
    end

    self.values:ClearAllPoints()
    self.values:SetPoint("TOPLEFT", self.valuesTitle, "BOTTOMLEFT", 0, -4)
    -- The values, as one block (FitValues can take further blocks, a blank line between them).
    -- Game Min/Max: what the game sets at its lowest and highest ("-" when nothing is known, "not
    -- measured yet" when a menu sets it but we have not seen how far). Recommended is in the
    -- Recommended button's tooltip.
    local blocks = {}
    local function menuValue(x)
      if x then return valueText(s, x) end
      return (s.menu or s.menuUnchecked) and L.NOT_MEASURED or "-"
    end
    -- Game Min over Game Max on the left; Console Default on the right on the Game Min line.
    self.valuesRight:SetText(levelIcon(1) .. L.TIP_DEFAULT:format(name and valueText(s, SP:GetDefault(s)) or "-"))
    local first = {
      L.TIP_GAME_MIN:format(menuValue(s.gameMin)),
      L.TIP_GAME_MAX:format(menuValue(s.gameMax)),
      "", -- a blank line; the current value shows next to the slider
      levelIcon(2, -4) .. L.TIP_SNAPSHOT:format(name and valueText(s, SP:ToNumber(s, SP:SnapshotValue(name))) or "-"),
      levelIcon(3, -4) .. L.TIP_REC_VALUE:format(s.rec and valueText(s, s.rec) or "-"),
      levelIndent() .. ((s.maxBy == "client" and L.TIP_SPLUS_MAX_CLIENT) or (s.maxBy == "game" and L.TIP_SPLUS_MAX_GAME)
        or L.TIP_SPLUS_MAX_ADDON):format(valueText(s, s.max)),
    }
    if s.lowerIsMore then first[#first + 1] = "|cff99ccff" .. L.TIP_LOWER_MORE .. "|r" end
    table.insert(blocks, table.concat(first, "\n"))
    self.valueBlocks = blocks
    self:FitValues()
    -- Positions are not always laid out yet when the window has just opened: check again next frame.
    C_Timer.After(0, function()
      if self.setting ~= s then return end
      self:FitValues()
      self:PlaceMarks()
    end)
  end

  return d
end

------------------------------------------------------------------------
-- Window
------------------------------------------------------------------------
local function setPortrait(f)
  local portrait = (f.PortraitContainer and (f.PortraitContainer.portrait or f.PortraitContainer.Portrait))
    or f.portrait or f.Portrait
  if f.SetPortraitToAsset and pcall(f.SetPortraitToAsset, f, ICON) then return end
  if not portrait then return end
  if SetPortraitToTexture then
    pcall(SetPortraitToTexture, portrait, ICON)
  else
    portrait:SetTexture(ICON)
  end
end

local function setTitle(f, text)
  if f.SetTitle and pcall(f.SetTitle, f, text) then return end
  local t = (f.TitleContainer and f.TitleContainer.TitleText) or f.TitleText
  if t then t:SetText(text) end
end

local function build()
  local L = SP.L
  local ok, f = pcall(CreateFrame, "Frame", "SettingsPlusFrame", UIParent, "PortraitFrameTemplate")
  if not ok or not f then
    f = S.Window(UIParent, "SettingsPlusFrame")
    S.Close(f, function() f:Hide() end)
  else
    setPortrait(f)
    setTitle(f, L.ADDON_NAME)
    if f.CloseButton then f.CloseButton:SetScript("OnClick", function() f:Hide() end) end
  end
  frame = f
  f:SetSize(WIDTH, HEIGHT)
  f:SetPoint("CENTER")
  f:SetFrameStrata("HIGH")
  f:SetToplevel(true)
  f:EnableMouse(true)
  f:SetMovable(true)
  f:SetClampedToScreen(true)
  f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart", f.StartMoving)
  f:SetScript("OnDragStop", f.StopMovingOrSizing)
  f:Hide()
  tinsert(UISpecialFrames, "SettingsPlusFrame")

  -- Background art, as on the Professions window's pages.
  f.art = f:CreateTexture(nil, "BACKGROUND", nil, 1)
  f.art:SetPoint("TOPLEFT", 3, -21)
  f.art:SetSize(WIDTH - 8, HEIGHT - 24)
  if not setAtlasOr(f.art, "Profession-Background-Template2") then
    f.art:SetAllPoints()
    f.art:SetColorTexture(S.BG[1], S.BG[2], S.BG[3], 1)
  end

  -- Where the Professions window shows the rank bar: what this window is.
  local sub = S.Text(f, "GameFontHighlight", L.SUBTITLE)
  sub:SetPoint("TOPLEFT", 110, -42)
  local version = S.Text(f, "GameFontDisableSmall", "v" .. SP.version)
  version:SetPoint("TOPRIGHT", -14, -46)

  local content = CreateFrame("Frame", nil, f)
  content:SetPoint("TOPLEFT", 5, -72)
  content:SetPoint("BOTTOMRIGHT", -2, 5)

  -- Header box: which set is being changed | count, Revert all. Below: what that means and
  -- the warning about the game's own quality presets.
  local bar = S.FramedBox(content)
  bar:SetPoint("TOPLEFT", 0, 0)
  bar:SetPoint("TOPRIGHT", -5, 0)
  bar:SetHeight(100)
  f.bar = bar

  bar.set = S.Button(bar, "", 150, function()
    SP.editRaid = not SP.editRaid or nil
    SP:RefreshWindow()
  end)
  bar.set:SetPoint("TOPLEFT", 18, -14)
  bar.set:HookScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOMRIGHT")
    GameTooltip:SetText(L.SET_TIP, 1, 1, 1, 1, true)
    GameTooltip:Show()
  end)
  bar.set:HookScript("OnLeave", function() GameTooltip:Hide() end)

  -- Revert to Snapshot, and under it All to Default: both the same width.
  local BAR_BUTTON_W = 160
  bar.revert = S.Button(bar, L.REVERT_SNAPSHOT, BAR_BUTTON_W, function() SP:ConfirmRestoreSnapshot() end)
  bar.revert:SetPoint("TOPRIGHT", -18, -14)
  bar.revert:HookScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOMLEFT")
    GameTooltip:SetText(L.REVERT_SNAPSHOT_TIP, 1, 1, 1, 1, true)
    GameTooltip:Show()
  end)
  bar.revert:HookScript("OnLeave", function() GameTooltip:Hide() end)

  bar.defaults = S.Button(bar, L.DEFAULT_ALL, BAR_BUTTON_W, function() StaticPopup_Show("SETTINGSPLUS_DEFAULT_ALL") end)
  bar.defaults:SetPoint("TOPRIGHT", bar.revert, "BOTTOMRIGHT", 0, -4)
  bar.defaults:HookScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOMLEFT")
    GameTooltip:SetText(L.DEFAULT_ALL_TIP, 1, 1, 1, 1, true)
    GameTooltip:Show()
  end)
  bar.defaults:HookScript("OnLeave", function() GameTooltip:Hide() end)

  bar.count = S.Text(bar, "GameFontNormalSmall")
  bar.count:SetPoint("RIGHT", bar.revert, "LEFT", -10, 0)

  bar.desc = S.Text(bar, "GameFontNormal")
  bar.desc:SetPoint("TOPLEFT", 20, -56)
  bar.desc:SetPoint("RIGHT", bar.defaults, "LEFT", -10, 0)
  bar.desc:SetJustifyH("LEFT")
  bar.desc:SetWordWrap(false)
  bar.warn = S.Text(bar, "GameFontHighlightSmall", L.MSG_PRESET_WARNING)
  bar.warn:SetPoint("TOPLEFT", bar.desc, "BOTTOMLEFT", 12, -6)
  bar.warn:SetPoint("RIGHT", bar.defaults, "LEFT", -10, 0)
  bar.warn:SetJustifyH("LEFT")
  bar.warn:SetWordWrap(false)

  -- Side tabs on the right edge, built like the Professions window's: 55x55, 57 px apart,
  -- with the common-sidetab art (the spellbook tab texture if that art is missing).
  f.tabs = {}
  local sidetab = S.HasAtlas("common-sidetab")
  for i, t in ipairs(SP.Tabs) do
    local tab = CreateFrame("Button", nil, f)
    tab:SetSize(55, 55)
    tab:SetPoint("TOPLEFT", f, "TOPRIGHT", 0, -60 - (i - 1) * 57)
    tab.bg = tab:CreateTexture(nil, "BACKGROUND")
    tab.icon = tab:CreateTexture(nil, "ARTWORK")
    tab.icon:SetTexture(iconPath(t.icon) or ICON)
    tab.sel = tab:CreateTexture(nil, "OVERLAY")
    local hl = tab:CreateTexture(nil, "HIGHLIGHT")
    if sidetab then
      for _, tex in ipairs({ tab.bg, tab.sel, hl }) do
        tex:SetSize(55, 60)
        tex:SetPoint("LEFT")
      end
      tab.bg:SetAtlas("common-sidetab")
      tab.sel:SetAtlas("common-sidetab-selected")
      hl:SetAtlas("common-sidetab-hover")
      tab.icon:SetSize(50, 50)
      tab.icon:SetPoint("LEFT", 0, 0)
      if S.HasAtlas("common-sidetab-mask") and tab.CreateMaskTexture then
        local mask = tab:CreateMaskTexture()
        mask:SetAtlas("common-sidetab-mask")
        mask:SetSize(55, 60)
        mask:SetPoint("LEFT")
        tab.icon:AddMaskTexture(mask)
      else
        tab.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
      end
    else
      tab.bg:SetTexture("Interface\\SpellBook\\SpellBook-SkillLineTab")
      tab.bg:SetPoint("TOPLEFT", -5, 18)
      tab.bg:SetSize(110, 110)
      tab.icon:SetPoint("TOPLEFT", 4, -4)
      tab.icon:SetSize(42, 42)
      tab.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
      tab.sel:SetTexture("Interface\\Buttons\\CheckButtonHilight")
      tab.sel:SetAllPoints(tab.icon)
      tab.sel:SetBlendMode("ADD")
      hl:SetTexture("Interface\\Buttons\\ButtonHilight-Square")
      hl:SetAllPoints(tab.icon)
      hl:SetBlendMode("ADD")
    end
    tab.sel:Hide()
    tab:SetScript("OnClick", function()
      if currentTab() ~= t.key then
        SP.db.tab = t.key
        state.selected = nil
        PlaySound((SOUNDKIT and SOUNDKIT.IG_CHARACTER_INFO_TAB) or 841)
      end
      SP:RefreshWindow()
    end)
    tab:SetScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      GameTooltip:SetText(SP.L[t.label])
      GameTooltip:Show()
    end)
    tab:SetScript("OnLeave", function() GameTooltip:Hide() end)
    tab.key = t.key
    f.tabs[i] = tab
  end

  f.details = createDetails(content)
  f.list = createList(content)
  f.list:SetPoint("TOPLEFT", bar, "BOTTOMLEFT", 0, -4)
  f.list:SetPoint("BOTTOMLEFT", 0, 0)
  f.list:SetWidth(304)
  f.details:SetPoint("TOPLEFT", f.list, "TOPRIGHT", 2, 0)
  f.details:SetPoint("BOTTOMRIGHT", -5, 0)
  f.profiles = SP.CreateProfilesPanel(content)
  f.profiles:SetPoint("TOPLEFT", bar, "BOTTOMLEFT", 0, -4)
  f.profiles:SetPoint("BOTTOMRIGHT", 0, 0)
  f.profiles.icon = tabIcon("profiles") or ICON
  f.profiles:Hide()

  StaticPopupDialogs["SETTINGSPLUS_DEFAULT_ALL"] = {
    text = L.DEFAULT_ALL_CONFIRM,
    button1 = YES,
    button2 = NO,
    OnAccept = function() SP:DefaultAll() end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
  }

  f:HookScript("OnShow", function() SP:RefreshWindow() end)
  -- Follow changes made elsewhere (console, other add-ons, the options menu).
  f:RegisterEvent("CVAR_UPDATE")
  f:SetScript("OnEvent", function() SP:RefreshWindow() end)
end

-- Redraws everything; batched to once per frame, since one change can fire several events.
local pending
function SP:RefreshWindow()
  if not frame or not frame:IsShown() or pending then return end
  pending = true
  C_Timer.After(0, function()
    pending = nil
    if not frame:IsShown() then return end
    local L = SP.L
    local tab = currentTab()
    for _, t in ipairs(frame.tabs) do t.sel:SetShown(t.key == tab) end
    -- The normal/raid set and the warning about the quality presets only concern graphics.
    local graphics = tab == "graphics"
    frame.bar.set:SetShown(graphics)
    frame.bar.warn:SetShown(graphics)
    -- Without the warning line under it, the description may take two lines.
    frame.bar.desc:SetWordWrap(not graphics)
    if frame.bar.desc.SetMaxLines then frame.bar.desc:SetMaxLines(graphics and 1 or 2) end
    frame.bar.set:SetText(SP.editRaid and L.SET_RAID or L.SET_NORMAL)
    if graphics then
      frame.bar.desc:SetText(SP.editRaid and L.SET_RAID_DESC or L.SET_NORMAL_DESC)
    else
      frame.bar.desc:SetText(L["TAB_" .. tab:upper() .. "_DESC"])
    end
    frame.bar.count:SetText(L.CHANGED_COUNT:format(SP:SnapshotChangedCount()))
    -- The Profiles tab shows its own panel in place of the list and the details.
    local profiles = tab == "profiles"
    frame.list:SetShown(not profiles)
    frame.details:SetShown(not profiles)
    frame.profiles:SetShown(profiles)
    if profiles then
      frame.profiles:Refresh()
      return
    end
    local s = frame.list:SetData()
    frame.details:SetSetting(s)
  end)
end

SP:On("VALUE_CHANGED", function() SP:RefreshWindow() end)

-- Opens the window, always on the first tab. It opens only once the player has taken the
-- snapshot on the welcome screen.
function SP:OpenWindow()
  if not self:HasSnapshot() then
    self:ShowWelcome()
    return
  end
  self:FillSnapshot()
  if not frame then build() end
  if not frame:IsShown() then
    self.db.tab = self.Tabs[1].key
    state.selected = nil
  end
  frame:Show()
  self:RefreshWindow()
end

function SP:ToggleWindow()
  if frame and frame:IsShown() then frame:Hide() else self:OpenWindow() end
end
