-- The Profiles tab: in place of the list and the details panel. Left, the profiles and a New
-- Profile button; right, the chosen profile with Use Profile, Save Current Settings, Rename
-- and Delete. The window (UI\Window.lua) builds it and shows it on the profiles tab.
local _, SP = ...
local S = SP.Style

local ROW_H = 20

local function atlasOr(tex, atlas, r, g, b, a)
  if S.HasAtlas(atlas) then
    tex:SetAtlas(atlas)
    return true
  end
  tex:SetColorTexture(r or 1, g or 1, b or 1, a or 0.1)
  return false
end

-- The text in a popup's edit box (StaticPopup frames name it editBox or EditBox).
local function editBoxOf(popup)
  if not popup then return nil end
  return popup.editBox or popup.EditBox or (popup.GetEditBox and popup:GetEditBox())
end

function SP.CreateProfilesPanel(parent)
  local L = SP.L
  local p = CreateFrame("Frame", nil, parent)

  ----------------------------------------------------------------------
  -- Left: the profiles
  ----------------------------------------------------------------------
  local left = CreateFrame("Frame", nil, p)
  left:SetPoint("TOPLEFT", 0, 0)
  left:SetPoint("BOTTOMLEFT", 0, 0)
  left:SetWidth(304)
  left.bgFallback = left:CreateTexture(nil, "BACKGROUND", nil, -1)
  left.bgFallback:SetAllPoints()
  left.bgFallback:SetColorTexture(0.05, 0.04, 0.03, 0.9)
  left.bg = S.NineSliceArt(left, "BACKGROUND", 60)
  if left.bg:SetAtlas("Professions-background-summarylist") then left.bgFallback:Hide() end

  p.newButton = S.Button(left, L.BTN_NEW_PROFILE, 150, function()
    StaticPopup_Show("SETTINGSPLUS_NEW_PROFILE")
  end)
  p.newButton:SetPoint("TOP", 0, -10)
  p.newButton:HookScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(L.BTN_NEW_PROFILE_TIP, 1, 1, 1, 1, true)
    GameTooltip:Show()
  end)
  p.newButton:HookScript("OnLeave", function() GameTooltip:Hide() end)

  p.rows = {}
  local function row(i)
    if p.rows[i] then return p.rows[i] end
    local r = CreateFrame("Button", nil, left)
    r:SetSize(280, ROW_H)
    r:SetPoint("TOPLEFT", 12, -44 - (i - 1) * (ROW_H + 1))
    r.sel = r:CreateTexture(nil, "OVERLAY")
    r.sel:SetAllPoints()
    atlasOr(r.sel, "Professions_Recipe_Active", 1, 0.82, 0, 0.18)
    r.hl = r:CreateTexture(nil, "HIGHLIGHT")
    r.hl:SetAllPoints()
    atlasOr(r.hl, "Professions_Recipe_Hover", 1, 1, 1, 0.08)
    r.label = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight_NoShadow")
    r.label:SetPoint("LEFT", 10, 0)
    r.label:SetPoint("RIGHT", -60, 0)
    r.label:SetJustifyH("LEFT")
    r.label:SetWordWrap(false)
    r.tag = r:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    r.tag:SetPoint("RIGHT", -8, 0)
    r.tag:SetTextColor(0.25, 1, 0.25)
    r:SetScript("OnClick", function(self)
      p.selected = self.name
      PlaySound((SOUNDKIT and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON) or 856)
      p:Refresh()
    end)
    p.rows[i] = r
    return r
  end

  p.empty = left:CreateFontString(nil, "OVERLAY", "GameFontDisable")
  p.empty:SetPoint("TOP", 0, -60)
  p.empty:SetWidth(260)
  p.empty:SetText(L.PROFILES_EMPTY)

  ----------------------------------------------------------------------
  -- Right: the chosen profile
  ----------------------------------------------------------------------
  local d = CreateFrame("Frame", nil, p)
  d:SetPoint("TOPLEFT", left, "TOPRIGHT", 2, 0)
  d:SetPoint("BOTTOMRIGHT", -5, 0)
  d.bgFallback = d:CreateTexture(nil, "BACKGROUND", nil, -1)
  d.bgFallback:SetAllPoints()
  d.bgFallback:SetColorTexture(0.06, 0.05, 0.04, 0.95)
  d.bg = S.CroppedArt(d, "BACKGROUND", 120)
  local okArt = d.bg:SetAtlas("Profession-background-card-Engineering")
    or d.bg:SetAtlas("Profession-background-card-Tailoring")
  d.bgFallback:SetShown(not okArt)
  d.frame = S.NineSliceArt(d, "BORDER", 60)
  d.frame:SetAtlas("common-insideframe")
  p.details = d

  d.icon = d:CreateTexture(nil, "ARTWORK")
  d.icon:SetSize(47, 47)
  d.icon:SetPoint("TOPLEFT", 28, -28)
  d.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  d.ring = d:CreateTexture(nil, "OVERLAY")
  d.ring:SetSize(68, 68)
  d.ring:SetPoint("CENTER", d.icon, "CENTER")
  if not atlasOr(d.ring, "auctionhouse-itemicon-border-white") then
    d.ring:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
  end

  d.name = d:CreateFontString(nil, "ARTWORK", "GameFontHighlightMed2")
  d.name:SetPoint("TOPLEFT", 89, -30)
  d.name:SetWidth(225)
  d.name:SetJustifyH("LEFT")
  d.name:SetWordWrap(false)
  d.time = d:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
  d.time:SetPoint("TOPLEFT", d.name, "BOTTOMLEFT", 0, -3)
  d.time:SetJustifyH("LEFT")

  d.status = d:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
  d.status:SetPoint("TOPLEFT", 27, -95)
  d.status:SetWidth(305)
  d.status:SetJustifyH("LEFT")
  d.count = d:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall2")
  d.count:SetPoint("TOPLEFT", d.status, "BOTTOMLEFT", 0, -8)
  d.count:SetWidth(305)
  d.count:SetJustifyH("LEFT")
  d.note = d:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall2")
  d.note:SetPoint("TOPLEFT", d.count, "BOTTOMLEFT", 0, -16)
  d.note:SetWidth(305)
  d.note:SetJustifyH("LEFT")
  d.note:SetSpacing(2)
  d.note:SetTextColor(0.8, 0.8, 0.8)
  d.note:SetText(L.PROFILE_NOTE)

  d.none = d:CreateFontString(nil, "OVERLAY", "GameFontDisable")
  d.none:SetPoint("CENTER")
  d.none:SetWidth(280)
  d.none:SetText(L.PROFILE_NONE_SELECTED)

  local function tip(button, text)
    button:HookScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_TOP")
      GameTooltip:SetText(text, 1, 1, 1, 1, true)
      GameTooltip:Show()
    end)
    button:HookScript("OnLeave", function() GameTooltip:Hide() end)
  end

  -- Use Profile and Save Current Settings at the bottom, as Console Default and Recommended;
  -- Rename and Delete above them.
  d.use = S.Button(d, L.BTN_USE_PROFILE, 150, function()
    if p.selected then SP:ApplyProfile(p.selected) end
  end)
  d.use:SetPoint("BOTTOMRIGHT", d, "BOTTOM", -4, 11)
  tip(d.use, L.BTN_USE_PROFILE_TIP)
  d.save = S.Button(d, L.BTN_SAVE_PROFILE, 150, function()
    if p.selected then StaticPopup_Show("SETTINGSPLUS_OVERWRITE_PROFILE", p.selected, nil, p.selected) end
  end)
  d.save:SetPoint("BOTTOMLEFT", d, "BOTTOM", 4, 11)
  tip(d.save, L.BTN_SAVE_PROFILE_TIP)
  d.rename = S.Button(d, L.BTN_RENAME_PROFILE, 150, function()
    if p.selected then StaticPopup_Show("SETTINGSPLUS_RENAME_PROFILE", p.selected, nil, p.selected) end
  end)
  d.rename:SetPoint("BOTTOMRIGHT", d.use, "TOPRIGHT", 0, 6)
  d.delete = S.Button(d, L.BTN_DELETE_PROFILE, 150, function()
    if p.selected then StaticPopup_Show("SETTINGSPLUS_DELETE_PROFILE", p.selected, nil, p.selected) end
  end)
  d.delete:SetPoint("BOTTOMLEFT", d.save, "TOPLEFT", 0, 6)

  local parts = { d.icon, d.ring, d.name, d.time, d.status, d.count, d.note, d.use, d.save, d.rename, d.delete }

  ----------------------------------------------------------------------
  -- Actions
  ----------------------------------------------------------------------
  -- Saves a new profile; a name in use asks before writing over it.
  function p:SaveNew(name)
    local kept, why = SP:SaveProfile(name)
    if kept then
      self.selected = kept
    elseif why == "exists" then
      name = SP:CleanProfileName(name)
      StaticPopup_Show("SETTINGSPLUS_OVERWRITE_PROFILE", name, nil, name)
    elseif why == "full" then
      SP:Print(L.MSG_PROFILES_FULL, SP.MAX_PROFILES)
    end
    self:Refresh()
  end

  function p:Rename(old, new)
    local kept, why = SP:RenameProfile(old, new)
    if kept then
      self.selected = kept
    elseif why == "exists" then
      SP:Print(L.MSG_PROFILE_EXISTS, SP:CleanProfileName(new))
    end
    self:Refresh()
  end

  local function popup(key, def)
    def.timeout, def.whileDead, def.hideOnEscape, def.preferredIndex = 0, true, true, 3
    StaticPopupDialogs[key] = def
  end
  local function nameDialog(text, default, onName)
    return {
      text = text,
      button1 = ACCEPT or OKAY or "OK",
      button2 = CANCEL or "Cancel",
      hasEditBox = true,
      maxLetters = SP.MAX_PROFILE_NAME,
      OnShow = function(self)
        local eb = editBoxOf(self)
        if eb then
          eb:SetText(default(self) or "")
          eb:SetFocus()
          if eb.HighlightText then eb:HighlightText() end
        end
      end,
      OnAccept = function(self)
        local eb = editBoxOf(self)
        if eb then onName(self, eb:GetText()) end
      end,
      EditBoxOnEnterPressed = function(eb)
        local dialog = eb:GetParent()
        onName(dialog, eb:GetText())
        dialog:Hide()
      end,
      EditBoxOnEscapePressed = function(eb) eb:GetParent():Hide() end,
    }
  end
  popup("SETTINGSPLUS_NEW_PROFILE", nameDialog(L.PROFILE_NEW_PROMPT, function() return "" end,
    function(_, name) p:SaveNew(name) end))
  popup("SETTINGSPLUS_RENAME_PROFILE", nameDialog(L.PROFILE_RENAME_PROMPT, function(self) return self.data end,
    function(self, name) p:Rename(self.data, name) end))
  popup("SETTINGSPLUS_OVERWRITE_PROFILE", {
    text = L.PROFILE_OVERWRITE_CONFIRM, button1 = YES, button2 = NO,
    OnAccept = function(self)
      local name = self and self.data
      if name and SP:SaveProfile(name, true) then p.selected = SP:CleanProfileName(name) end
      p:Refresh()
    end,
  })
  popup("SETTINGSPLUS_DELETE_PROFILE", {
    text = L.PROFILE_DELETE_CONFIRM, button1 = YES, button2 = NO,
    OnAccept = function(self)
      local name = self and self.data
      if name and SP:DeleteProfile(name) and p.selected == name then p.selected = nil end
      p:Refresh()
    end,
  })

  ----------------------------------------------------------------------
  -- Drawing
  ----------------------------------------------------------------------
  p.icon = nil -- set by the window: the Profiles tab's icon
  function p:Refresh()
    local names = SP:ProfileNames()
    local inUse = SP:ProfileInUse()
    if self.selected and not SP:GetProfile(self.selected) then self.selected = nil end
    if not self.selected then self.selected = names[1] end
    for i, name in ipairs(names) do
      local r = row(i)
      r.name = name
      r.label:SetText(name)
      r.tag:SetText(name == inUse and L.PROFILE_IN_USE_TAG or "")
      r.sel:SetShown(name == self.selected)
      r:Show()
    end
    for i = #names + 1, #self.rows do self.rows[i]:Hide() end
    self.empty:SetShown(#names == 0)
    self.newButton:SetEnabled(#names < SP.MAX_PROFILES)

    local prof = SP:GetProfile(self.selected)
    for _, part in ipairs(parts) do part:SetShown(prof ~= nil) end
    d.none:SetShown(prof == nil and #names > 0)
    if not prof then return end
    d.icon:SetTexture(self.icon)
    d.name:SetText(self.selected)
    d.time:SetText(L.PROFILE_SAVED_AT:format(prof.time or "-"))
    local total = 0
    for _ in pairs(prof.cvars or {}) do total = total + 1 end
    local diff = SP:ProfileDiffCount(self.selected)
    if self.selected == inUse then
      d.status:SetText(L.PROFILE_MATCHES)
      d.status:SetTextColor(0.25, 1, 0.25)
    elseif diff == 0 then
      -- Same values as now, but another profile (or none) is the one in use.
      d.status:SetText(L.PROFILE_SAME)
      d.status:SetTextColor(1, 1, 1)
    else
      d.status:SetText(L.PROFILE_DIFFERS:format(diff))
      d.status:SetTextColor(1, 0.82, 0)
    end
    d.count:SetText(L.PROFILE_COUNT:format(total))
    d.use:SetEnabled(self.selected ~= inUse)
  end

  SP:On("PROFILES_CHANGED", function() if p:IsShown() then p:Refresh() end end)
  return p
end
