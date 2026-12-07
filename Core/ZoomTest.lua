-- /splus zoomtest: measures how fast the camera zooms, to compare Zoom Speed values.
-- It only reads the camera distance (GetCameraZoom) while the player zooms with the mouse wheel;
-- it never moves the camera itself. Each zoom movement is printed once the camera has stood still
-- for a moment: distance moved, time taken and top speed in yards per second. The runs are
-- also kept in SettingsPlusDB.zoomTest, to be read after /reload.
local _, SP = ...

local STILL = 0.4 -- seconds without change that end a movement
local LIMIT = 300 -- the test stops itself after this many seconds

local frame, startedAt
local move -- the movement being measured: { from, to, t0, t1, peak }
local lastZoom, lastTime

local function finish()
  if not move then return end
  local dist = math.abs(move.to - move.from)
  local secs = move.t1 - move.t0
  if dist >= 1 and secs > 0 then
    local speed = tonumber(SP.GetCVar("cameraZoomSpeed"))
    SP:Print("Zoom %.1f -> %.1f yd: %.1f yd in %.2f s, top speed %.0f yd/s (Zoom Speed %s)",
      move.from, move.to, dist, secs, move.peak, tostring(speed))
    -- Kept in SavedVariables (zoomTest.runs) so the numbers can be read after /reload.
    local runs = SP.db.zoomTest.runs
    runs[#runs + 1] = { setting = speed, from = move.from, to = move.to, secs = secs, peak = move.peak }
  end
  move = nil
end

local function stop(quiet)
  if not frame then return end
  frame:SetScript("OnUpdate", nil)
  finish()
  frame, startedAt, lastZoom, lastTime = nil, nil, nil, nil
  if not quiet then SP:Print("Zoom test stopped.") end
end

local function onUpdate()
  local now, z = GetTime(), GetCameraZoom()
  if now - startedAt > LIMIT then
    stop(true)
    SP:Print("Zoom test stopped after %d seconds.", LIMIT)
    return
  end
  if lastZoom and z ~= lastZoom then
    local dt = now - lastTime
    if not move then move = { from = lastZoom, t0 = lastTime, peak = 0 } end
    move.to, move.t1 = z, now
    if dt > 0 then move.peak = math.max(move.peak, math.abs(z - lastZoom) / dt) end
  elseif move and now - move.t1 > STILL then
    finish()
  end
  lastZoom, lastTime = z, now
end

function SP:ZoomTest()
  if frame then return stop() end
  if not GetCameraZoom then return self:Print("This client has no GetCameraZoom; the zoom test can not run.") end
  -- A new test replaces the runs of the last one.
  self.db.zoomTest = { started = date("%Y-%m-%d %H:%M"), runs = {} }
  frame = CreateFrame("Frame")
  startedAt = GetTime()
  frame:SetScript("OnUpdate", onUpdate)
  self:Print("Zoom test on. Zoom all the way in, then spin the mouse wheel hard to zoom all the way out"
    .. " (and back in). Each movement is printed. /splus zoomtest again stops it.")
end
