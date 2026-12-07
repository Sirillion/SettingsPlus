-- Minimap button: click opens or closes the window, right-click opens the welcome screen to take
-- a new snapshot, drag moves it around the minimap.
-- /splus minimap shows or hides it. Built like Profession Journal's minimap button.
local _, SP = ...

local ICON = "Interface\\Icons\\inv_tinkermodule_yellow"
local button

local function settings()
  SP.db.minimap = SP.db.minimap or { pos = 200 }
  return SP.db.minimap
end

local function updatePosition()
  local angle = math.rad(settings().pos or 200)
  local radius = (Minimap:GetWidth() / 2) + 5
  button:ClearAllPoints()
  button:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * radius, math.sin(angle) * radius)
end

local function create()
  button = CreateFrame("Button", "SettingsPlusMinimapButton", Minimap)
  button:SetSize(31, 31)
  button:SetFrameStrata("MEDIUM")
  button:SetFrameLevel(8)
  button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  button:RegisterForDrag("LeftButton")
  button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

  local icon = button:CreateTexture(nil, "BACKGROUND")
  icon:SetTexture(ICON)
  icon:SetSize(20, 20)
  icon:SetPoint("TOPLEFT", 7, -5)
  icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

  local border = button:CreateTexture(nil, "OVERLAY")
  border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
  border:SetSize(53, 53)
  border:SetPoint("TOPLEFT")

  button:SetScript("OnClick", function(_, mouse)
    if mouse == "RightButton" then SP:ShowWelcome(true) else SP:ToggleWindow() end
  end)
  button:SetScript("OnDragStart", function(self)
    self:SetScript("OnUpdate", function()
      local mx, my = Minimap:GetCenter()
      local cx, cy = GetCursorPosition()
      local scale = Minimap:GetEffectiveScale()
      cx, cy = cx / scale, cy / scale
      settings().pos = math.deg(math.atan2(cy - my, cx - mx)) % 360
      updatePosition()
    end)
  end)
  button:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
  button:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:AddLine(SP.L.ADDON_NAME)
    GameTooltip:AddLine(SP.L.MINIMAP_CLICK, 0.8, 0.8, 0.8)
    GameTooltip:AddLine(SP.L.MINIMAP_RIGHT, 0.8, 0.8, 0.8)
    GameTooltip:AddLine(SP.L.MINIMAP_DRAG, 0.8, 0.8, 0.8)
    GameTooltip:Show()
  end)
  button:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

function SP:UpdateMinimapButton()
  if not Minimap then return end
  if not button then create() end
  if settings().hide then
    button:Hide()
  else
    button:Show()
    updatePosition()
  end
end

function SP:ToggleMinimapButton()
  settings().hide = not settings().hide or nil
  self:UpdateMinimapButton()
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function() SP:UpdateMinimapButton() end)
