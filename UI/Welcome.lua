-- Welcome screen, built like Profession Journal's: the quest log's gold frame with the scrollwork
-- on top, its dark painted background, an X in the top right corner. Two sections stacked: icon on
-- top, name and text under it, a button below.
--   1. What it means to go past the game's own limits (at your own risk).
--   2. The snapshot of the player's settings (Core\Snapshot.lua). Settings+ does not open until it
--      is taken; once taken, the same place offers to restore it, or (opened with a right-click on
--      the minimap button or /splus snapshot) to take a new one in its place.
-- Shown on login until the snapshot is taken, and again with /splus welcome.
local _, SP = ...
local S = SP.Style

local frame

local RISK_ICON = { "inv_tinkermodule_yellow" }
local SNAPSHOT_ICON = { "inv_misc_-selfiecamera_normal", "INV_Misc_Book_09" }

------------------------------------------------------------------------
-- Quest log art (as Profession Journal reads it with /pj questart):
--   QuestLog-frame            the gold outer frame
--   QuestLog-frame-filigree   the scrollwork on the top edge
--   QuestLog-main-background  the dark painted background of the quest list
------------------------------------------------------------------------
local QUEST_FRAME = { "QuestLog-frame" }
local QUEST_TOP = { "QuestLog-frame-filigree" }
local QUEST_BG = { "QuestLog-main-background", "QuestDetailsBackgrounds" }
-- How far below the window's top edge the scrollwork's centre sits, so it lies on the frame line.
local TOP_DETAIL_Y = -6

local function first(names)
  for _, n in ipairs(names) do if S.HasAtlas(n) then return n end end
end

-- The icon's path, or nil when the client has no such file.
local function iconPath(names)
  for _, name in ipairs(names) do
    local path = "Interface\\Icons\\" .. name
    if not GetFileIDFromPath or GetFileIDFromPath(path) then return path end
  end
end

local function icon(parent, names, size)
  local t = parent:CreateTexture(nil, "ARTWORK")
  t:SetSize(size, size)
  t:SetTexture(iconPath(names) or "Interface\\Icons\\INV_Misc_QuestionMark")
  t:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  return t
end

-- Texture showing an atlas cropped (not squashed) to fill w x h, centred.
local function fillAtlas(tex, atlas, w, h)
  local info = C_Texture.GetAtlasInfo(atlas)
  local file = info.file or info.filename
  local L, R, T, B = info.leftTexCoord, info.rightTexCoord, info.topTexCoord, info.bottomTexCoord
  local scale = math.max(w / info.width, h / info.height)
  local fu = math.min(1, w / (info.width * scale))
  local fv = math.min(1, h / (info.height * scale))
  local du, dv = (R - L) * (1 - fu) / 2, (B - T) * (1 - fv) / 2
  tex:SetTexture(file)
  tex:SetTexCoord(L + du, R - du, T + dv, B - dv)
end

-- The window: dark painted background, gold quest log frame, scrollwork on top.
local function questWindow(name, w, h)
  local box = CreateFrame("Frame", name, UIParent)
  box:SetSize(w, h)
  local art = { frame = first(QUEST_FRAME), top = first(QUEST_TOP), bg = first(QUEST_BG) }

  local bg = box:CreateTexture(nil, "BACKGROUND")
  bg:SetPoint("TOPLEFT", 4, -4)
  bg:SetPoint("BOTTOMRIGHT", -4, 4)
  if art.bg then
    fillAtlas(bg, art.bg, w - 8, h - 8)
    box:HookScript("OnSizeChanged", function(_, nw, nh) fillAtlas(bg, art.bg, nw - 8, nh - 8) end)
  else
    bg:SetColorTexture(0.06, 0.05, 0.04, 0.95)
  end

  local framed = false
  if art.frame then framed = S.NineSliceArt(box, "BORDER", 48):SetAtlas(art.frame) end
  if not framed then
    local p = S.Panel(box)
    p:SetAllPoints()
    p:SetBackdropColor(0, 0, 0, 0)
    p:SetBackdropBorderColor(S.GOLD[1], S.GOLD[2], S.GOLD[3], 1)
  end

  if art.top then
    local info = C_Texture.GetAtlasInfo(art.top)
    local top = box:CreateTexture(nil, "ARTWORK", nil, 2)
    top:SetAtlas(art.top)
    top:SetSize(info.width, info.height)
    top:SetPoint("CENTER", box, "TOP", 0, TOP_DETAIL_Y)
  end
  return box
end

-- Divider: a solid thin gold line with a dark shadow under it.
local function divider(parent, width)
  local f = CreateFrame("Frame", nil, parent)
  f:SetSize(width, 20)
  local line = f:CreateTexture(nil, "ARTWORK")
  line:SetHeight(1)
  line:SetPoint("LEFT", 0, 0)
  line:SetPoint("RIGHT", 0, 0)
  line:SetColorTexture(S.GOLD[1], S.GOLD[2], S.GOLD[3], 0.75)
  local shadow = f:CreateTexture(nil, "ARTWORK")
  shadow:SetHeight(1)
  shadow:SetPoint("TOPLEFT", line, "BOTTOMLEFT")
  shadow:SetPoint("TOPRIGHT", line, "BOTTOMRIGHT")
  shadow:SetColorTexture(0, 0, 0, 0.6)
  return f
end

------------------------------------------------------------------------
-- Window
------------------------------------------------------------------------
local W = 340
local ICON_SIZE = 56

local function build()
  local L = SP.L
  local f = questWindow("SettingsPlusWelcome", W, 600)
  f:SetPoint("CENTER")
  f:SetFrameStrata("DIALOG")
  f:EnableMouse(true)
  f:SetMovable(true)
  f:SetClampedToScreen(true)
  f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart", f.StartMoving)
  f:SetScript("OnDragStop", f.StopMovingOrSizing)
  tinsert(UISpecialFrames, "SettingsPlusWelcome") -- Escape closes it

  local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
  close:SetSize(24, 24)
  close:SetPoint("TOPRIGHT", -16, -15)
  close:SetScript("OnClick", function() f:Hide() end)

  f.title = S.Text(f, "QuestFont_Huge", L.WELCOME_TITLE, S.GOLD[1], S.GOLD[2], S.GOLD[3])
  f.title:SetPoint("TOP", 0, -40)

  -- A section: icon on top, name, text, and an optional button.
  local CW = W - 40
  local function section(iconNames, name, withButton)
    local sec = {}
    sec.icon = icon(f, iconNames, ICON_SIZE)
    sec.name = S.Text(f, "GameFontNormalHuge", name)
    sec.name:SetPoint("TOP", sec.icon, "BOTTOM", 0, -8)
    sec.desc = S.Text(f, "GameFontHighlight", "", 0.9, 0.86, 0.76)
    sec.desc:SetPoint("TOP", sec.name, "BOTTOM", 0, -6)
    sec.desc:SetWidth(CW - 10)
    sec.desc:SetJustifyH("CENTER")
    sec.desc:SetSpacing(2)
    if withButton then
      sec.button = S.Button(f, "", 180)
      sec.button:SetPoint("TOP", sec.desc, "BOTTOM", 0, -12)
    end
    -- Places it with its top at y; returns the y below it.
    function sec:Place(y)
      self.icon:ClearAllPoints()
      self.icon:SetPoint("TOP", f, "TOP", 0, y)
      y = y - ICON_SIZE - 8 - self.name:GetStringHeight() - 6 - self.desc:GetStringHeight()
      if self.button then y = y - 12 - S.BUTTON_HEIGHT end
      return y
    end
    return sec
  end

  f.risk = section(RISK_ICON, L.WELCOME_RISK)
  f.risk.desc:SetText(L.WELCOME_RISK_DESC)
  f.div = divider(f, 220)
  f.snap = section(SNAPSHOT_ICON, L.WELCOME_SNAPSHOT, true)
  f.snap.button:SetScript("OnClick", function()
    if not SP:HasSnapshot() then
      if SP:TakeSnapshot() then
        f:Hide()
        SP:OpenWindow()
      end
    elseif f.retake then
      StaticPopup_Show("SETTINGSPLUS_REPLACE_SNAPSHOT", SP.db.snapshot.time or "?")
    else
      SP:ConfirmRestoreSnapshot()
    end
  end)

  StaticPopupDialogs["SETTINGSPLUS_REPLACE_SNAPSHOT"] = {
    text = L.REPLACE_CONFIRM,
    button1 = YES,
    button2 = NO,
    OnAccept = function()
      if SP:TakeSnapshot(true) then
        f:Hide()
        SP:OpenWindow()
      end
    end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
  }

  f.sub = S.Text(f, "GameFontHighlightSmall", "", 0.75, 0.72, 0.65)
  f.sub:SetWidth(W - 40)

  -- Texts and layout follow whether the snapshot is taken.
  function f:Update()
    local taken = SP:HasSnapshot()
    if taken and self.retake then
      self.snap.desc:SetText(L.WELCOME_SNAPSHOT_RETAKE:format(SP.db.snapshot.time or "?"))
      self.snap.button:SetText(L.BTN_NEW_SNAPSHOT)
      self.sub:SetText(L.WELCOME_SUB)
    elseif taken then
      self.snap.desc:SetText(L.WELCOME_SNAPSHOT_TAKEN:format(SP.db.snapshot.time or "?"))
      self.snap.button:SetText(L.BTN_RESTORE_SNAPSHOT)
      self.sub:SetText(L.WELCOME_SUB)
    else
      self.snap.desc:SetText(L.WELCOME_SNAPSHOT_DESC)
      self.snap.button:SetText(L.BTN_TAKE_SNAPSHOT)
      self.sub:SetText(L.WELCOME_SUB_NEW)
    end
    local y = self.risk:Place(-80)
    self.div:ClearAllPoints()
    self.div:SetPoint("TOP", 0, y - 14)
    y = self.snap:Place(y - 14 - self.div:GetHeight() - 14)
    self.sub:ClearAllPoints()
    self.sub:SetPoint("TOP", 0, y - 22)
    self:SetHeight(-(y - 22) + self.sub:GetStringHeight() + 22)
  end
  f:HookScript("OnShow", function(self) self:Update() end)
  return f
end

-- Asks before putting every setting back to the snapshot.
function SP:ConfirmRestoreSnapshot()
  if not self:HasSnapshot() then
    self:Print(self.L.MSG_NO_SNAPSHOT)
    return
  end
  StaticPopupDialogs["SETTINGSPLUS_RESTORE_SNAPSHOT"] = StaticPopupDialogs["SETTINGSPLUS_RESTORE_SNAPSHOT"] or {
    text = self.L.RESTORE_CONFIRM,
    button1 = YES,
    button2 = NO,
    OnAccept = function() SP:RestoreSnapshot() end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
  }
  StaticPopup_Show("SETTINGSPLUS_RESTORE_SNAPSHOT", self.db.snapshot.time or "?")
end

-- retake: offer to take a new snapshot in place of the one there is (instead of restoring it).
function SP:ShowWelcome(retake)
  if not frame then
    frame = build()
    frame:Hide()
  end
  frame.retake = retake and true or nil
  frame:Show()
  frame:Update()
end

-- On login, until the snapshot is taken.
local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function()
  C_Timer.After(2, function()
    if SP.db and not SP:HasSnapshot() then SP:ShowWelcome() end
  end)
end)
