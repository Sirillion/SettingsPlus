-- Shared widgets in the WoW Forever look (taken from Profession Journal): dark panels, gold borders,
-- gold titles, red buttons.
local _, SP = ...

local S = {}
SP.Style = S

S.GOLD = { 1, 0.82, 0 }
S.BORDER = { 0.62, 0.49, 0.2 }
S.BG = { 0.08, 0.065, 0.045, 0.97 }
S.INSET = { 0.12, 0.1, 0.07, 0.9 }

local BACKDROP = {
  bgFile = "Interface\\Buttons\\WHITE8X8",
  edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
  tile = false, edgeSize = 14,
  insets = { left = 3, right = 3, top = 3, bottom = 3 },
}

local DIALOG_BACKDROP = {
  bgFile = "Interface\\Buttons\\WHITE8X8",
  edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Gold-Border",
  tile = false, edgeSize = 26,
  insets = { left = 7, right = 7, top = 7, bottom = 7 },
}

local function withBackdrop(frame)
  if not frame.SetBackdrop and BackdropTemplateMixin then Mixin(frame, BackdropTemplateMixin) end
end

-- Inset panel with a thin gold border.
function S.Panel(parent, name)
  local f = CreateFrame("Frame", name, parent, BackdropTemplateMixin and "BackdropTemplate" or nil)
  withBackdrop(f)
  f:SetBackdrop(BACKDROP)
  f:SetBackdropColor(unpack(S.INSET))
  f:SetBackdropBorderColor(unpack(S.BORDER))
  return f
end

-- Outer window with the gold dialog border.
function S.Window(parent, name)
  local f = CreateFrame("Frame", name, parent, BackdropTemplateMixin and "BackdropTemplate" or nil)
  withBackdrop(f)
  local ok = pcall(f.SetBackdrop, f, DIALOG_BACKDROP)
  if not ok then f:SetBackdrop(BACKDROP) end
  f:SetBackdropColor(unpack(S.BG))
  f:SetBackdropBorderColor(1, 1, 1)
  return f
end

function S.Text(parent, font, text, r, g, b)
  local fs = parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlight")
  if text then fs:SetText(text) end
  if r then fs:SetTextColor(r, g, b) end
  return fs
end

function S.Title(parent, text)
  return S.Text(parent, "GameFontNormalLarge", text)
end

-- Red button like the Professions window's Create button: the game's big red three-slice
-- template (atlases 128-RedButton-Left/_Center/Right), 28 px high, GameFontNormal.
-- If the template is missing, fall back to the standard red panel button.
S.BUTTON_HEIGHT = 28

local function newButton(parent)
  local ok, b = pcall(CreateFrame, "Button", nil, parent, "BigRedThreeSliceButtonTemplate")
  if ok and b then return b, true end
  return CreateFrame("Button", nil, parent, "UIPanelButtonTemplate"), false
end

function S.Button(parent, text, width, onClick)
  local b, threeSlice = newButton(parent)
  b:SetSize(width or 120, S.BUTTON_HEIGHT)
  if threeSlice then
    -- The template scales its three pieces to the button's height.
    if b.UpdateScale then pcall(b.UpdateScale, b) end
    if b.UpdateButton then pcall(b.UpdateButton, b) end
    -- The template's own text does not show for buttons made by add-ons, so draw the
    -- label ourselves (GameFontNormal, like Create) and route SetText/GetText to it.
    local label = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    label:SetPoint("LEFT", 8, 0)
    label:SetPoint("RIGHT", -8, 0)
    label:SetJustifyH("CENTER")
    label:SetWordWrap(false)
    b.label = label
    b.SetText = function(_, t) label:SetText(t) end
    b.GetText = function() return label:GetText() end
    b:HookScript("OnMouseDown", function(self) if self:IsEnabled() then label:SetPoint("LEFT", 9, -1); label:SetPoint("RIGHT", -7, -1) end end)
    b:HookScript("OnMouseUp", function() label:SetPoint("LEFT", 8, 0); label:SetPoint("RIGHT", -8, 0) end)
    hooksecurefunc(b, "Disable", function() label:SetFontObject("GameFontDisable") end)
    hooksecurefunc(b, "Enable", function() label:SetFontObject("GameFontNormal") end)
  end
  b:SetText(text or "")
  -- Make sure the button takes clicks whatever the template set up.
  b:EnableMouse(true)
  b:RegisterForClicks("LeftButtonUp")
  if onClick then b:SetScript("OnClick", onClick) end
  return b
end

function S.Close(parent, onClick)
  local b = CreateFrame("Button", nil, parent, "UIPanelCloseButton")
  b:SetPoint("TOPRIGHT", -2, -2)
  if onClick then b:SetScript("OnClick", onClick) end
  return b
end


-- Small flat button with our own label (button templates do not always show text on buttons
-- made by add-ons in this client).
function S.SmallButton(parent, text, width, onClick)
  local b = CreateFrame("Button", nil, parent, BackdropTemplateMixin and "BackdropTemplate" or nil)
  withBackdrop(b)
  b:SetSize(width or 24, 20)
  b:SetBackdrop(BACKDROP)
  b:SetBackdropColor(0.2, 0.05, 0.03, 0.95)
  b:SetBackdropBorderColor(unpack(S.BORDER))
  local label = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  label:SetPoint("CENTER", 0, 0)
  label:SetText(text or "")
  b.label = label
  local hl = b:CreateTexture(nil, "HIGHLIGHT")
  hl:SetPoint("TOPLEFT", 3, -3)
  hl:SetPoint("BOTTOMRIGHT", -3, 3)
  hl:SetColorTexture(1, 0.82, 0, 0.15)
  b:SetScript("OnMouseDown", function() label:SetPoint("CENTER", 1, -1) end)
  b:SetScript("OnMouseUp", function() label:SetPoint("CENTER", 0, 0) end)
  b:RegisterForClicks("LeftButtonUp")
  if onClick then b:SetScript("OnClick", onClick) end
  return b
end

local function hasAtlas(n)
  return n and C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(n) ~= nil
end
S.HasAtlas = hasAtlas

-- Slider with - and + steppers, as in the game's own settings: MinimalSliderWithSteppersTemplate
-- when the client has it, otherwise our own (dark track, knob, two small buttons).
-- onChange(value) is called when the player moves it (not when Set is called).
-- Returns an object with :Set(min, max, step, value), :SetEnabled(on) and .frame to anchor.
-- Where a value sits along the slider's track: x from the track's left edge to the middle of
-- the thumb at that value (the thumb's middle runs from half a thumb in at each end).
local function addOffsetOf(o)
  function o:OffsetOf(value)
    local track, min, max = self.track, self.min, self.max
    if not track or not min or not max then return nil end
    local w = track:GetWidth() or 0
    if w <= 0 then return nil end
    local thumb = track.GetThumbTexture and track:GetThumbTexture()
    local half = math.min(((thumb and thumb:GetWidth()) or 0) / 2, w / 2)
    local frac = max > min and (math.max(min, math.min(max, value)) - min) / (max - min) or 0
    return half + frac * (w - 2 * half)
  end
end

function S.StepSlider(parent, width, onChange)
  local o = {}
  local updating
  addOffsetOf(o)

  local ok, f = pcall(CreateFrame, "Frame", nil, parent, "MinimalSliderWithSteppersTemplate")
  if ok and f and f.Init and f.Slider and MinimalSliderWithSteppersMixin and MinimalSliderWithSteppersMixin.Event then
    f:SetSize(width, 20)
    o.frame = f
    o.track = f.Slider
    local okReg = pcall(f.RegisterCallback, f, MinimalSliderWithSteppersMixin.Event.OnValueChanged, function(_, v)
      if not updating then onChange(v) end
    end, o)
    if okReg then
      function o:Set(min, max, step, value)
        updating = true
        o.min, o.max = min, max
        local steps = math.max(1, math.floor((max - min) / step + 0.5))
        local done = pcall(f.Init, f, value, min, max, steps, {})
        if not done then f.Slider:SetMinMaxValues(min, max) f.Slider:SetValueStep(step) f.Slider:SetValue(value) end
        updating = nil
      end
      function o:SetEnabled(on) if f.SetEnabled then pcall(f.SetEnabled, f, on) end end
      return o
    end
    f:Hide()
  end

  -- Own version.
  f = CreateFrame("Frame", nil, parent)
  f:SetSize(width, 20)
  o.frame = f
  local s = CreateFrame("Slider", nil, f, BackdropTemplateMixin and "BackdropTemplate" or nil)
  withBackdrop(s)
  s:SetOrientation("HORIZONTAL")
  s:SetPoint("LEFT", 26, 0)
  s:SetPoint("RIGHT", -26, 0)
  s:SetHeight(10)
  o.track = s
  s:SetBackdrop(BACKDROP)
  s:SetBackdropColor(0, 0, 0, 0.6)
  s:SetBackdropBorderColor(unpack(S.BORDER))
  local thumb = s:CreateTexture(nil, "OVERLAY")
  if hasAtlas("Minimal_SliderBar_Button") then
    thumb:SetAtlas("Minimal_SliderBar_Button", true)
  else
    thumb:SetTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal")
    thumb:SetSize(32, 32)
  end
  s:SetThumbTexture(thumb)
  s:SetObeyStepOnDrag(true)
  s:EnableMouseWheel(true)
  s:SetScript("OnValueChanged", function(_, v) if not updating then onChange(v) end end)
  local function nudge(dir)
    local step = s:GetValueStep() or 1
    s:SetValue((s:GetValue() or 0) + dir * step)
  end
  s:SetScript("OnMouseWheel", function(_, delta) nudge(delta > 0 and 1 or -1) end)
  local back = S.SmallButton(f, "-", 22, function() nudge(-1) end)
  back:SetPoint("LEFT", 0, 0)
  local fwd = S.SmallButton(f, "+", 22, function() nudge(1) end)
  fwd:SetPoint("RIGHT", 0, 0)
  function o:Set(min, max, step, value)
    updating = true
    o.min, o.max = min, max
    s:SetMinMaxValues(min, max)
    s:SetValueStep(step)
    s:SetValue(value)
    updating = nil
  end
  function o:SetEnabled(on)
    s:EnableMouse(on)
    if on then back:Enable() fwd:Enable() else back:Disable() fwd:Disable() end
  end
  return o
end

-- Check box with label. onClick(checked) is called when the player clicks it.
function S.Check(parent, label, onClick, tooltip)
  local c = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
  c:SetSize(24, 24)
  c.label = S.Text(c, "GameFontHighlight", label)
  c.label:SetPoint("LEFT", c, "RIGHT", 2, 1)
  c:SetHitRectInsets(0, -c.label:GetStringWidth() - 4, 0, 0)
  c:SetScript("OnClick", function(self) onClick(self:GetChecked() and true or false) end)
  if tooltip then
    c:SetScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      GameTooltip:SetText(tooltip, 1, 1, 1, 1, true)
      GameTooltip:Show()
    end)
    c:SetScript("OnLeave", function() GameTooltip:Hide() end)
  end
  return c
end

------------------------------------------------------------------------
-- Atlas art for a frame lower than the art's native height (the recipe list and recipe
-- panel are 517 and 484 high in the game, ours are lower under the header card): the top
-- and bottom `edge` px are drawn at full size, the middle shows the centre band of the art
-- unscaled, so frames and pictures are not squashed. Taller than native: the middle stretches.
------------------------------------------------------------------------
function S.CroppedArt(parent, layer, edge, sublevel)
  local art = { parent = parent, edge = edge }
  art.top = parent:CreateTexture(nil, layer, nil, sublevel)
  art.top:SetPoint("TOPLEFT")
  art.top:SetPoint("TOPRIGHT")
  art.bottom = parent:CreateTexture(nil, layer, nil, sublevel)
  art.bottom:SetPoint("BOTTOMLEFT")
  art.bottom:SetPoint("BOTTOMRIGHT")
  art.middle = parent:CreateTexture(nil, layer, nil, sublevel)
  art.middle:SetPoint("TOPLEFT", art.top, "BOTTOMLEFT")
  art.middle:SetPoint("BOTTOMRIGHT", art.bottom, "TOPRIGHT")

  function art:Update()
    local info = self.info
    local h = self.parent:GetHeight() or 0
    if not info or h <= 0 then return end
    local file = info.file or info.filename
    local L, R, T, B = info.leftTexCoord, info.rightTexCoord, info.topTexCoord, info.bottomTexCoord
    local native = info.height
    local edge = math.min(self.edge, h / 2)
    local dv = (B - T) / native
    for _, t in ipairs({ self.top, self.middle, self.bottom }) do t:SetTexture(file) t:Show() end
    self.top:SetHeight(edge)
    self.bottom:SetHeight(edge)
    self.top:SetTexCoord(L, R, T, T + dv * edge)
    self.bottom:SetTexCoord(L, R, B - dv * edge, B)
    local mid = h - 2 * edge
    local nativeMid = native - 2 * edge
    if mid >= nativeMid then
      self.middle:SetTexCoord(L, R, T + dv * edge, B - dv * edge)
    else
      local cut = (nativeMid - mid) / 2
      self.middle:SetTexCoord(L, R, T + dv * (edge + cut), B - dv * (edge + cut))
    end
  end

  -- Returns false when the atlas does not exist.
  function art:SetAtlas(atlas)
    local info = atlas and C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(atlas)
    self.info = info
    if not info then
      self.top:Hide() self.middle:Hide() self.bottom:Hide()
      return false
    end
    self:Update()
    return true
  end

  parent:HookScript("OnSizeChanged", function() art:Update() end)
  return art
end

------------------------------------------------------------------------
-- Atlas art as a nine-slice: the four corners (`corner` px of the art) are drawn at full
-- size, the edges and centre stretch between them. Keeps framed art sharp at any size.
------------------------------------------------------------------------
function S.NineSliceArt(parent, layer, corner, sublevel)
  local art = { parent = parent, corner = corner, tex = {} }
  for i = 1, 9 do art.tex[i] = parent:CreateTexture(nil, layer, nil, sublevel) end

  function art:Update()
    local info = self.info
    local w, h = self.parent:GetWidth() or 0, self.parent:GetHeight() or 0
    if not info or w <= 0 or h <= 0 then return end
    local file = info.file or info.filename
    local L, R, T, B = info.leftTexCoord, info.rightTexCoord, info.topTexCoord, info.bottomTexCoord
    local c = math.min(self.corner, w / 2, h / 2, info.width / 2, info.height / 2)
    local du, dv = (R - L) / info.width * c, (B - T) / info.height * c
    local xs = { { 0, c, L, L + du }, { c, w - c, L + du, R - du }, { w - c, w, R - du, R } }
    local ys = { { 0, c, T, T + dv }, { c, h - c, T + dv, B - dv }, { h - c, h, B - dv, B } }
    local i = 0
    for _, y in ipairs(ys) do
      for _, x in ipairs(xs) do
        i = i + 1
        local t = self.tex[i]
        t:SetTexture(file)
        t:ClearAllPoints()
        t:SetPoint("TOPLEFT", self.parent, "TOPLEFT", x[1], -y[1])
        t:SetSize(math.max(0.01, x[2] - x[1]), math.max(0.01, y[2] - y[1]))
        t:SetTexCoord(x[3], x[4], y[3], y[4])
        t:Show()
      end
    end
  end

  function art:SetAtlas(atlas)
    local info = atlas and C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(atlas)
    self.info = info
    if not info then
      for _, t in ipairs(self.tex) do t:Hide() end
      return false
    end
    self:Update()
    return true
  end

  parent:HookScript("OnSizeChanged", function() art:Update() end)
  return art
end

-- Plain framed box in the recipe panel's style: the summary list's dark background and the
-- game's inside frame (common-insideframe) as a nine-slice. No profession art.
function S.FramedBox(parent)
  local f = CreateFrame("Frame", nil, parent)
  f.fallback = f:CreateTexture(nil, "BACKGROUND", nil, -1)
  f.fallback:SetAllPoints()
  f.fallback:SetColorTexture(0.06, 0.05, 0.04, 0.95)
  f.bg = S.NineSliceArt(f, "BACKGROUND", 60)
  if f.bg:SetAtlas("Professions-background-summarylist") then f.fallback:Hide() end
  f.frame = S.NineSliceArt(f, "BORDER", 60)
  f.frame:SetAtlas("common-insideframe")
  function f:SetProfession() end
  return f
end

