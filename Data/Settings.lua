-- The graphics settings Settings+ shows, with the limits it keeps to.
--
-- Fields:
--   cvar     the console variable.
--   raid     its twin used in raids and battlegrounds (when RAIDsettingsEnabled = 1), if any.
--   kind     "range" (a number moved in steps), "level" (whole quality levels) or "toggle" (off/on).
--   min      the lowest value Settings+ sets. The client does NOT check lower limits: a value below
--            the normal range crashed the game (see Core\Probe.lua). Never lower these.
--   max      the highest value Settings+ sets.
--   maxBy    "client": measured with /splus probe, the client refuses anything higher.
--            "addon": the client has no limit, so this one is ours; values above `tested` are
--            untried and shown as such.
--            "game": Settings+ keeps to the range of the game's own menu, so every value is one the
--            game offers and nothing is untried.
--            Every toggle is "game": off and on is all there is.
--   tested   the highest value known to work in game (in use when probed on client 1.60.1.71309).
--   step     how much one click on - or + moves it.
--   rec      recommended value for a strong PC.
--   lowerIsMore  lower values show more detail (cull sizes).
--   values   the only values the setting takes, in order (the slider moves over them); min and max
--            are the first and last.
--   unit     "MB" or "KB": the value is in bytes and shown in megabytes or kilobytes.
--   choices  the words the CVar takes, in order (screenshotFormat); values are their positions,
--            choiceNames what the window shows for each.
--   menuUnchecked  not yet compared with the game's own menu.
--   unconfirmed  every value holds in game, but no visible effect has been seen yet (dev marker).
--   menu     the option in the game's own menu (graphics, controls or audio) that overwrites this setting (MENU_<key> in
--            the locale files), measured with /splus watch on client 1.60.1.71309, one option at a time.
--            No menu: the game never changes it.
--   gameMin, gameMax  what that option sets at its lowest and highest position (/splus watch, normal
--            set). Base Game Quality 1 and 10 give the same, except Particle Density, which Base 1 leaves
--            one step above its lowest. For lowerIsMore settings gameMin can be the larger.
--            Without a menu: the range the client's own help text gives, when it gives one. ffxGlow: 0/1
--            from Warcraft Wiki (it was a checkbox in the options before 4.0.1).
--   caution  show the W_<cvar> warning above the buttons (a known side effect on some hardware).
--   effect   which way gives quality (the details panel's quality/performance tooltip, SP:EffectOf):
--            "reverse" lower (or off) gives more quality, though lowerIsMore is not set;
--            "taste" no effect on quality or performance; "file" only the saved screenshots;
--            "unknown" which way gives quality is not known yet.
--            Without it: higher (or on) gives more quality, lower more performance; lowerIsMore
--            turns that round. Camera, Screenshots and Music and Small Sounds have their own.
--   icon     its own icon in the details panel (a file in Interface\Icons); else the group's icon.
-- Names and explanations are in the locale files (N_<cvar> and D_<cvar>).
local _, SP = ...

-- The side tabs of the window. Each group belongs to one tab. The raid set only exists for graphics.
SP.Tabs = {
  -- icon: file names in Interface\Icons; with a list, the first one the client has.
  { key = "graphics", label = "TAB_GRAPHICS", icon = { "inv_misc_-selfiecamera_normal", "inv_tinkermodule_yellow" } },
  { key = "camera", label = "TAB_CAMERA", icon = { "inv_jewelcrafting_815_focusinglens", "Ability_Hunter_EagleEye" } },
  { key = "sound", label = "TAB_SOUND", icon = "inv_111_statsoundwaveemitter_ventureco" },
  -- Profiles: not a list of settings (UI\Profiles.lua), always the last tab. The icon is the
  -- one of the legacy talent trees window (confirmed in game); the others are fallbacks.
  { key = "profiles", label = "TAB_PROFILES", icon = { "achievement_guildperk_everybodysfriend", "inv_misc_groupneedmore", "INV_Misc_Book_09" } },
}

SP.Groups = {
  { key = "view", label = "G_VIEW", tab = "graphics" },
  { key = "ground", label = "G_GROUND", tab = "graphics" },
  { key = "shadow", label = "G_SHADOW", tab = "graphics" },
  { key = "water", label = "G_WATER", tab = "graphics" },
  { key = "effects", label = "G_EFFECTS", tab = "graphics" },
  { key = "ao", label = "G_AO", tab = "graphics" },
  { key = "screenshot", label = "G_SCREENSHOT", tab = "graphics" },
  { key = "camera", label = "G_CAMERA_ZOOM", tab = "camera" },
  { key = "cameraCollision", label = "G_CAMERA_COLLISION", tab = "camera" },
  { key = "soundQuality", label = "G_SOUND_QUALITY", tab = "sound" },
  { key = "soundSpace", label = "G_SOUND_SPACE", tab = "sound" },
  { key = "soundDetails", label = "G_SOUND_DETAILS", tab = "sound" },
}

SP.Settings = {
  -- View distance and level of detail
  { cvar = "farclip", menu = "VIEW", gameMin = 3000, gameMax = 10000, raid = "RAIDfarclip", group = "view", kind = "range",
    min = 500, max = 20000, maxBy = "addon", tested = 20000, step = 500, rec = 10000 },
  { cvar = "horizonStart", menu = "VIEW", gameMin = 400, gameMax = 4000, raid = "RAIDhorizonStart", group = "view", kind = "range",
    min = 400, max = 10000, maxBy = "addon", tested = 10000, step = 100, rec = 4000 },
  { cvar = "horizonClip", menu = "VIEW", gameMin = 3000, gameMax = 10000, raid = "RAIDhorizonClip", group = "view", kind = "range",
    min = 800, max = 20000, maxBy = "addon", tested = 20000, step = 200, rec = 10000 },
  { cvar = "terrainLodDist", menu = "VIEW", gameMin = 200, gameMax = 650, raid = "RAIDterrainLodDist", group = "view", kind = "range",
    min = 200, max = 2000, maxBy = "addon", tested = 2000, step = 50, rec = 1000 },
  { cvar = "wmoLodDist", menu = "VIEW", gameMin = 250, gameMax = 400, raid = "RAIDwmoLodDist", group = "view", kind = "range",
    min = 100, max = 2000, maxBy = "addon", tested = 2000, step = 50, rec = 800 },
  { cvar = "wmoDoodadDist", group = "view", kind = "range",
    min = 500, max = 10000, maxBy = "addon", tested = 10000, step = 250, rec = 2000 },
  { cvar = "doodadLodScale", menu = "ENV", gameMin = 50, gameMax = 150, raid = "RAIDdoodadLodScale", group = "view", kind = "range",
    min = 50, max = 400, maxBy = "addon", tested = 400, step = 10, rec = 150 },
  -- lodObjectFadeScale: the client takes up to 5000, but it costs a lot of frame rate. Measured
  -- in game on a strong PC: 200 = 111 FPS, 400 = 110, 600 = 103, 800 = 84, 1000 = 68, 1500 = 51,
  -- 5000 = 54 (the cost levels off above 1500).
  -- Settings+ keeps the client's 5000 for very strong graphics cards, warns about the cost and
  -- recommends 200, as player guides do (400 measured nearly as free).
  { cvar = "lodObjectFadeScale", menu = "ENV", gameMin = 50, gameMax = 150, raid = "RAIDlodObjectFadeScale", caution = true,
    group = "view", kind = "range", min = 50, max = 5000, maxBy = "client", tested = 5000, step = 50, rec = 200 },
  { cvar = "lodObjectCullDist", raid = "RAIDlodObjectCullDist", group = "view", kind = "range",
    min = 0, max = 200, maxBy = "client", tested = 200, step = 5, rec = 30 },
  -- Small Object Hide Size: the client puts anything below 6 back up to 6 (seen in game).
  -- Smallest Object Size: the menu sets 0 at Environment Detail 1-8, 30 at 9 and 20 at 10, so
  -- whether lower shows more is unclear; no "lower shows more" note until someone can tell.
  { cvar = "lodObjectCullSize", menu = "ENV", gameMin = 35, gameMax = 14, raid = "RAIDlodObjectCullSize", group = "view", kind = "range",
    min = 6, max = 100, maxBy = "client", tested = 6, step = 1, rec = 8, lowerIsMore = true },
  -- lodObjectMinSize: higher only hides more (no visible gain past the menu), so Settings+ keeps
  -- to the menu's own values, 0 to 30.
  { cvar = "lodObjectMinSize", effect = "reverse", menu = "ENV", gameMin = 0, gameMax = 20, raid = "RAIDlodObjectMinSize", group = "view", kind = "range",
    min = 0, max = 30, maxBy = "game", tested = 30, step = 1, rec = 20 },
  -- No game menu changes these three (every menu level was watched). wmoLodDistScale is open
  -- in the client (probe); lodObjectSizeScale was not probed. Neither goes below the default 1.
  -- Both were set to every step up to their max in game without errors or artifacts, but no
  -- visible change was seen yet (fog and rain), so the recommendation stays at the default.
  { cvar = "lodObjectSizeScale", unconfirmed = true, group = "view", kind = "range",
    min = 1, max = 3, maxBy = "addon", tested = 3, step = 0.25, rec = 1 },
  -- wmoLodDistScale: no visible change in game, even with wmoLodDist at 100 (tested 1 to 4).
  { cvar = "wmoLodDistScale", group = "view", kind = "range",
    min = 1, max = 4, maxBy = "addon", tested = 4, step = 0.25, rec = 1 },
  { cvar = "dynamicLod", effect = "reverse", gameMin = 0, gameMax = 1, group = "view", kind = "toggle",
    min = 0, max = 1, maxBy = "game", tested = 1, step = 1, rec = 0 },
  -- World streaming: how far around the camera, and how far ahead of movement, the world is
  -- loaded in advance. No game menu changes these (watched); not probed. Never below the default.
  -- Tested to the top with no visible change: they only load sooner (less pop-in at speed on a
  -- slow disk), so the window says so and they keep their defaults as Recommended.
  { cvar = "streamingCameraRadius", group = "view", kind = "range",
    min = 100, max = 500, maxBy = "addon", tested = 500, step = 25, rec = 100 },
  { cvar = "streamingCameraMaxRadius", group = "view", kind = "range",
    min = 250, max = 1000, maxBy = "addon", tested = 1000, step = 50, rec = 250 },
  { cvar = "streamingCameraLookAheadTime", group = "view", kind = "range",
    min = 2000, max = 5000, maxBy = "addon", tested = 5000, step = 500, rec = 2000 },
  { cvar = "entityLodDist", menu = "VIEW", gameMin = 5, gameMax = 10, raid = "RAIDentityLodDist", group = "view", kind = "range",
    min = 1, max = 100, maxBy = "addon", tested = 100, step = 1, rec = 10 },

  -- Ground clutter
  { cvar = "groundEffectDensity", menu = "CLUTTER", gameMin = 16, gameMax = 48, raid = "RAIDgroundEffectDensity", group = "ground", kind = "range",
    min = 16, max = 256, maxBy = "client", tested = 256, step = 8, rec = 256 },
  { cvar = "groundEffectDist", menu = "CLUTTER", gameMin = 40, gameMax = 320, raid = "RAIDgroundEffectDist", group = "ground", kind = "range",
    min = 40, max = 500, maxBy = "client", tested = 500, step = 10, rec = 500 },
  { cvar = "groundEffectFade", raid = "RAIDgroundEffectFade", group = "ground", kind = "range",
    min = 40, max = 500, maxBy = "addon", tested = 500, step = 10, rec = 450 },

  -- Shadows and light
  { cvar = "shadowMode", menu = "SHADOW", gameMin = 2, gameMax = 4, raid = "RAIDshadowMode", group = "shadow", kind = "level",
    min = 0, max = 4, maxBy = "client", tested = 4, step = 1, rec = 4 },
  { cvar = "shadowNumCascades", menu = "SHADOW", gameMin = 3, gameMax = 4, raid = "RAIDshadowNumCascades", group = "shadow", kind = "level",
    min = 1, max = 4, maxBy = "addon", tested = 4, step = 1, rec = 4 },
  { cvar = "shadowSoft", menu = "SHADOW", gameMin = 0, gameMax = 1, raid = "RAIDshadowSoft", group = "shadow", kind = "toggle",
    min = 0, max = 1, maxBy = "game", tested = 1, step = 1, rec = 1 },
  { cvar = "shadowBlendCascades", menu = "SHADOW", gameMin = 1, gameMax = 1, raid = "RAIDshadowBlendCascades", group = "shadow", kind = "toggle",
    min = 0, max = 1, maxBy = "game", tested = 1, step = 1, rec = 1 },
  -- Shadow texture size: kept to the sizes the menu uses. Not probed on purpose: a huge value makes
  -- the game reserve a huge amount of graphics memory (see Core\Probe.lua).
  { cvar = "shadowTextureSize", menu = "SHADOW", gameMin = 512, gameMax = 2048, raid = "RAIDshadowTextureSize", group = "shadow", kind = "range",
    values = { 512, 768, 1024, 1536, 2048 }, min = 512, max = 2048, maxBy = "game", tested = 2048, step = 256, rec = 2048 },
  { cvar = "entityShadowFadeScale", menu = "VIEW", gameMin = 10, gameMax = 50, raid = "RAIDentityShadowFadeScale", group = "shadow", kind = "range",
    min = 10, max = 200, maxBy = "addon", tested = 200, step = 5, rec = 50 },
  { cvar = "maxLightDist", group = "shadow", kind = "range",
    min = 256, max = 2048, maxBy = "client", tested = 2048, step = 64, rec = 2048 },
  { cvar = "SSAO", menu = "SSAO", gameMin = 0, gameMax = 4, raid = "RAIDSSAO", group = "shadow", kind = "level",
    min = 0, max = 4, maxBy = "client", tested = 4, step = 1, rec = 4 },
  { cvar = "sunShafts", menu = "DEPTH", gameMin = 0, gameMax = 2, raid = "RAIDsunShafts", group = "shadow", kind = "level",
    min = 0, max = 2, maxBy = "client", tested = 2, step = 1, rec = 2 },
  -- Global Illumination starts at 1, the console default and the lowest the menu sets: 0 is untried.
  { cvar = "giQuality", menu = "LIGHT", gameMin = 1, gameMax = 4, raid = "RAIDgiQuality", group = "shadow", kind = "level",
    min = 1, max = 4, maxBy = "addon", tested = 4, step = 1, rec = 4 },

  -- Water, weather and sky
  { cvar = "waterDetail", menu = "LIQUID", gameMin = 0, gameMax = 3, raid = "RAIDWaterDetail", group = "water", kind = "level",
    min = 0, max = 3, maxBy = "client", tested = 3, step = 1, rec = 3 },
  { cvar = "pbrLiquidDetail", menu = "PBR", gameMin = 0, gameMax = 2, raid = "RAIDpbrLiquidDetail", group = "water", kind = "level",
    min = 0, max = 2, maxBy = "client", tested = 2, step = 1, rec = 2 },
  { cvar = "rippleDetail", menu = "LIQUID", gameMin = 0, gameMax = 2, raid = "RAIDrippleDetail", group = "water", kind = "level",
    min = 0, max = 2, maxBy = "client", tested = 2, step = 1, rec = 2 },
  { cvar = "reflectionMode", menu = "LIQUID", gameMin = 0, gameMax = 3, raid = "RAIDreflectionMode", group = "water", kind = "level",
    min = 0, max = 4, maxBy = "client", tested = 4, step = 1, rec = 3 },
  { cvar = "refraction", menu = "DEPTH", gameMin = 0, gameMax = 2, raid = "RAIDrefraction", group = "water", kind = "level",
    min = 0, max = 2, maxBy = "client", tested = 2, step = 1, rec = 2 },
  { cvar = "weatherDensity", menu = "PARTICLE", gameMin = 0, gameMax = 3, raid = "RAIDweatherDensity", group = "water", kind = "level",
    min = 0, max = 3, maxBy = "client", tested = 3, step = 1, rec = 3 },
  { cvar = "volumeFogLevel", menu = "COMPUTE", gameMin = 0, gameMax = 4, raid = "RAIDVolumeFogLevel", group = "water", kind = "level",
    min = 0, max = 4, maxBy = "client", tested = 4, step = 1, rec = 4 },
  { cvar = "SkyCloudLOD", group = "water", kind = "level",
    min = 0, max = 3, maxBy = "addon", tested = 3, step = 1, rec = 3 },

  -- Effects and textures
  { cvar = "particleDensity", menu = "PARTICLE", gameMin = 10, gameMax = 100, raid = "RAIDparticleDensity", group = "effects", kind = "range",
    min = 10, max = 100, maxBy = "client", tested = 100, step = 10, rec = 100 },
  { cvar = "particleMTDensity", menu = "PARTICLE", gameMin = 20, gameMax = 100, raid = "RAIDparticleMTDensity", group = "effects", kind = "range",
    min = 20, max = 100, maxBy = "client", tested = 100, step = 10, rec = 100 },
  -- Spell Density: the game's help for the twin it sets with it (spellVisualDensityFilterSetting) calls 0
  -- "none (dev-only)", so Settings+ starts at 1 like the menu. Layered particles start at the
  -- menu's lowest (20) too: lower is untried.
  { cvar = "spellClutter", menu = "SPELL", gameMin = 1, gameMax = 4, raid = "RAIDspellClutter", group = "effects", kind = "level",
    min = 1, max = 4, maxBy = "client", tested = 4, step = 1, rec = 4 },
  { cvar = "projectedTextures", menu = "PROJECTED", gameMin = 0, gameMax = 1, raid = "RAIDprojectedTextures", group = "effects", kind = "toggle",
    min = 0, max = 1, maxBy = "game", tested = 1, step = 1, rec = 1 },
  { cvar = "textureFilteringMode", menu = "TEXFILTER", gameMin = 0, gameMax = 5, group = "effects", kind = "level",
    min = 0, max = 5, maxBy = "client", tested = 5, step = 1, rec = 5 },
  -- Full-screen glow. A matter of taste more than power: off gives a crisper picture.
  { cvar = "ffxGlow", gameMin = 0, gameMax = 1, group = "effects", kind = "toggle",
    min = 0, max = 1, maxBy = "game", tested = 1, step = 1, rec = 0 },
  -- Sharpening (the FSR sharpening pass). The game's help text gives ResampleSharpness the range
  -- 0..2 with 0 the strongest, and -1 for off; off is left to ResampleAlwaysSharpen instead.
  { cvar = "ResampleAlwaysSharpen", gameMin = 0, gameMax = 1, caution = true, group = "effects", kind = "toggle",
    min = 0, max = 1, maxBy = "game", tested = 1, step = 1, rec = 0 },
  { cvar = "ResampleSharpness", menu = "SHARPNESS", gameMin = 0, gameMax = 2, group = "effects", kind = "range",
    min = 0, max = 2, maxBy = "game", tested = 0, step = 0.1, rec = 0.2, lowerIsMore = true },
  -- Character textures (armor and faces are put together into one texture per character). No
  -- game menu changes these (watched). 1 to 8 is the range the client's help text gives for
  -- MaxCharacterComponentLoadStartsPerFrame. componentTexCacheSize is in MB; not probed.
  { cvar = "MaxCharacterComponentLoadStartsPerFrame", gameMin = 1, gameMax = 8, group = "effects", kind = "range",
    min = 1, max = 8, maxBy = "game", tested = 8, step = 1, rec = 4 },
  { cvar = "componentTexCacheSize", group = "effects", kind = "range",
    values = { 32, 64, 128, 256 }, min = 32, max = 256, maxBy = "addon", tested = 256, step = 1, rec = 32 },

  -- Camera. cameraDistanceMaxZoomFactor is stored per account on Blizzard's servers: fine to
  -- change now and then, but never probed (see Core\Probe.lua). The game's own slider is under
  -- Options > Controls and runs from 1 to 2 in steps of 0.1, the same steps as ours. The client
  -- itself stops at 4 (a higher value snaps back), but the camera stops zooming out at 3.4
  -- (about 50 yards; seen in game), so Settings+ stops there.
  { cvar = "cameraDistanceMaxZoomFactor", menu = "CAMERA", gameMin = 1, gameMax = 2, group = "camera", kind = "range",
    min = 1, max = 3.4, maxBy = "client", tested = 3.4, step = 0.1, rec = 3.4 },
  -- None probed (camera CVars can be stored on Blizzard's servers). Watched against the Controls
  -- menu (client 1.60.1.71309): only Water Collision there sets one of these. cameraZoomSpeed and
  -- cameraIndirectOffset: the upper ends (50 and 10) are the ones camera addons commonly use.
  -- Zoom Speed: every step up to 50 zoomed faster in game; See-Through Strength worked
  -- well up to 10 against walls, trees and other objects.
  { cvar = "cameraZoomSpeed", group = "camera", kind = "range",
    min = 5, max = 50, maxBy = "addon", tested = 50, step = 5, rec = 20 },
  { cvar = "cameraIndirectVisibility", gameMin = 0, gameMax = 1, group = "cameraCollision", kind = "toggle",
    min = 0, max = 1, maxBy = "game", tested = 1, step = 1, rec = 1 },
  { cvar = "cameraIndirectOffset", group = "cameraCollision", kind = "range",
    min = 1, max = 10, maxBy = "addon", tested = 10, step = 1, rec = 10 },
  { cvar = "cameraWaterCollision", menu = "WATERCOLL", gameMin = 0, gameMax = 1, group = "cameraCollision", kind = "toggle",
    min = 0, max = 1, maxBy = "game", tested = 1, step = 1, rec = 0 },

  -- Screenshots. No game menu; 1 to 10 is the range the client's help text gives.
  { cvar = "screenshotQuality", gameMin = 1, gameMax = 10, group = "screenshot", kind = "range",
    min = 1, max = 10, maxBy = "game", tested = 10, step = 1, rec = 10 },
  -- The file type of screenshots. The client keeps a word ("jpeg"); all three are seen in game.
  { cvar = "screenshotFormat", group = "screenshot", kind = "range",
    choices = { "jpeg", "png", "tga" }, choiceNames = { "JPEG", "PNG", "TGA" },
    values = { 1, 2, 3 }, min = 1, max = 3, maxBy = "game", tested = 3, step = 1, rec = 1 },

  -- Sound. Compared with the game's own Audio menu (/splus watch, client 1.60.1.71309): the menu
  -- sets Sound Channels from 20 to 128, Cache Size to 64 or 128 MB and the toggles with a menu below.
  -- The others never moved.
  -- Sound Channels: the client itself stops at 128 too (a higher value snaps back). Sound Memory
  -- 512 MB and Output Sample Rate 48000 were tried in game (sound kept working after a restart).
  -- None of these is probed: the values stay at sizes and rates a sound system normally takes.
  { cvar = "Sound_NumChannels", icon = "inv_111_remotecontrol_ventureco", menu = "CHANNELS", gameMin = 20, gameMax = 128, group = "soundQuality", kind = "range",
    values = { 20, 24, 32, 48, 64, 96, 128 }, min = 20, max = 128, maxBy = "client", tested = 128, step = 1, rec = 128 },
  { cvar = "Sound_MaxCacheSizeInBytes", icon = "inv_tinkermodule_purple", menu = "CACHE", gameMin = 67108864, gameMax = 134217728, group = "soundQuality", kind = "range", unit = "MB",
    values = { 67108864, 134217728, 268435456, 536870912 }, min = 67108864, max = 536870912, maxBy = "addon",
    tested = 536870912, step = 1, rec = 536870912 },
  { cvar = "Sound_MaxCacheableSizeInBytes", group = "soundQuality", kind = "range", unit = "KB",
    values = { 174762, 262144, 524288, 1048576, 2097152 }, min = 174762, max = 2097152, maxBy = "addon",
    tested = 2097152, step = 1, rec = 2097152 },
  -- SoundPerf_VariationCap: made for 32-bit machines (client help text). Not probed.
  { cvar = "SoundPerf_VariationCap", group = "soundQuality", kind = "range",
    min = 32, max = 64, maxBy = "addon", tested = 64, step = 8, rec = 64 },
  { cvar = "Sound_OutputSampleRate", icon = "inv_111_forcefieldmodule_ventureco", group = "soundQuality", kind = "range",
    values = { 44100, 48000 }, min = 44100, max = 48000, maxBy = "addon", tested = 48000, step = 1, rec = 48000 },
  { cvar = "Sound_EnableReverb", menu = "REVERB", gameMin = 0, gameMax = 1, group = "soundSpace", kind = "toggle",
    min = 0, max = 1, maxBy = "game", tested = 1, step = 1, rec = 1 },
  { cvar = "Sound_EnablePositionalLowPassFilter", menu = "LOWPASS", gameMin = 0, gameMax = 1, group = "soundSpace", kind = "toggle",
    min = 0, max = 1, maxBy = "game", tested = 1, step = 1, rec = 1 },
  { cvar = "Sound_EnableDSPEffects", gameMin = 0, gameMax = 1, group = "soundSpace", kind = "toggle",
    min = 0, max = 1, maxBy = "game", tested = 1, step = 1, rec = 1 },
  { cvar = "Sound_ListenerAtCharacter", effect = "taste", gameMin = 0, gameMax = 1, group = "soundSpace", kind = "toggle",
    min = 0, max = 1, maxBy = "game", tested = 1, step = 1, rec = 1 },
  { cvar = "Sound_AlternateListener", effect = "taste", gameMin = 0, gameMax = 1, group = "soundSpace", kind = "toggle",
    min = 0, max = 1, maxBy = "game", tested = 1, step = 1, rec = 1 },
  { cvar = "Sound_ZoneMusicNoDelay", menu = "LOOPMUSIC", gameMin = 0, gameMax = 1, group = "soundDetails", kind = "toggle",
    min = 0, max = 1, maxBy = "game", tested = 1, step = 1, rec = 0 },
  { cvar = "FootstepSounds", icon = "ability_demonhunter_doublejump", gameMin = 0, gameMax = 1, group = "soundDetails", kind = "toggle",
    min = 0, max = 1, maxBy = "game", tested = 1, step = 1, rec = 1 },
  { cvar = "Sound_EnableArmorFoleySoundForSelf", icon = "inv_10_specialization_leatherworking_largechainmail_color1", gameMin = 0, gameMax = 1, group = "soundDetails", kind = "toggle",
    min = 0, max = 1, maxBy = "game", tested = 1, step = 1, rec = 1 },
  { cvar = "Sound_EnableArmorFoleySoundForOthers", icon = "inv_10_specialization_leatherworking_chaincrafting_color1", gameMin = 0, gameMax = 1, group = "soundDetails", kind = "toggle",
    min = 0, max = 1, maxBy = "game", tested = 1, step = 1, rec = 1 },
  { cvar = "Sound_EnableEmoteSounds", icon = "inv_ability_druid_convokethespirits", menu = "EMOTE", gameMin = 0, gameMax = 1, group = "soundDetails", kind = "toggle",
    min = 0, max = 1, maxBy = "game", tested = 1, step = 1, rec = 1 },
  { cvar = "Sound_EnablePetSounds", icon = "inv_pitlordpet_fire", menu = "PET", gameMin = 0, gameMax = 1, group = "soundDetails", kind = "toggle",
    min = 0, max = 1, maxBy = "game", tested = 1, step = 1, rec = 1 },
  { cvar = "Sound_EnableErrorSpeech", icon = "ability_warrior_battleshout", menu = "ERRORSPEECH", gameMin = 0, gameMax = 1, group = "soundDetails", kind = "toggle",
    min = 0, max = 1, maxBy = "game", tested = 1, step = 1, rec = 1 },

  ------------------------------------------------------------------------
  -- Added in 0.18.0, from a comparison with another addon's list. Every CVar and its default
  -- were checked against this client's own dump (/splus dump, client 1.60.1); ranges come from
  -- the client's own help text where it gives one, else they start at the default and only go
  -- up (nothing below what the CVar normally takes). None is in the game's own menus as an
  -- option; whether a quality preset writes them is not measured yet (menuUnchecked). No visible
  -- effect seen in game yet (unconfirmed). Recommended is the default until tested.
  ------------------------------------------------------------------------
  -- Not probed: the client takes any value (entityLodOffset, TerrainLodDiv: /splus probe "open").
  -- Which way gives more detail is not known, so they only go up from the default.
  { cvar = "entityLodOffset", menuUnchecked = true, unconfirmed = true, effect = "unknown", group = "view", kind = "range",
    min = 10, max = 50, maxBy = "addon", tested = 10, step = 1, rec = 10 },
  { cvar = "TerrainLodDiv", raid = "RAIDTerrainLodDiv", menuUnchecked = true, unconfirmed = true, effect = "unknown",
    group = "view", kind = "range", min = 768, max = 2048, values = { 768, 1024, 1536, 2048 }, maxBy = "addon",
    tested = 768, step = 1, rec = 768 },
  -- Streaming: how far ahead objects and terrain are loaded (memory, not frame rate).
  { cvar = "preloadStreamingDistObject", menuUnchecked = true, unconfirmed = true, group = "view", kind = "range",
    min = 64, max = 256, maxBy = "addon", tested = 64, step = 16, rec = 64 },
  { cvar = "preloadStreamingDistTerrain", menuUnchecked = true, unconfirmed = true, group = "view", kind = "range",
    min = 256, max = 1024, maxBy = "addon", tested = 256, step = 64, rec = 256 },
  -- Shine. specular: the client's help text gives 0 to 1.
  { cvar = "specular", menuUnchecked = true, unconfirmed = true, gameMin = 0, gameMax = 1, group = "shadow", kind = "range",
    min = 0, max = 1, maxBy = "game", tested = 1, step = 0.05, rec = 1 },
  { cvar = "componentSpecular", menuUnchecked = true, unconfirmed = true, gameMin = 0, gameMax = 1, group = "shadow", kind = "toggle",
    min = 0, max = 1, maxBy = "game", tested = 1, step = 1, rec = 1 },
  { cvar = "componentEmissive", menuUnchecked = true, unconfirmed = true, gameMin = 0, gameMax = 1, group = "shadow", kind = "toggle",
    min = 0, max = 1, maxBy = "game", tested = 1, step = 1, rec = 1 },
  -- Air and water.
  { cvar = "particulatesEnabled", raid = "RAIDParticulatesEnabled", menuUnchecked = true, unconfirmed = true,
    gameMin = 0, gameMax = 1, group = "water", kind = "toggle", min = 0, max = 1, maxBy = "game", tested = 1, step = 1, rec = 1 },
  { cvar = "volumeFogInterior", menuUnchecked = true, unconfirmed = true, gameMin = 0, gameMax = 1, group = "water", kind = "toggle",
    min = 0, max = 1, maxBy = "game", tested = 1, step = 1, rec = 1 },
  -- On: reflections drawn at a lower resolution (by its name; not confirmed).
  { cvar = "reflectionDownscale", effect = "reverse", menuUnchecked = true, unconfirmed = true, gameMin = 0, gameMax = 1,
    group = "water", kind = "toggle", min = 0, max = 1, maxBy = "game", tested = 1, step = 1, rec = 0 },
  -- Effects.
  { cvar = "animFrameSkipLOD", effect = "reverse", menuUnchecked = true, unconfirmed = true, gameMin = 0, gameMax = 1,
    group = "effects", kind = "toggle", min = 0, max = 1, maxBy = "game", tested = 1, step = 1, rec = 0 },
  { cvar = "showfootprintparticles", menuUnchecked = true, unconfirmed = true, gameMin = 0, gameMax = 1, group = "effects", kind = "toggle",
    min = 0, max = 1, maxBy = "game", tested = 1, step = 1, rec = 1 },
  { cvar = "DepthBasedOpacity", raid = "RAIDDepthBasedOpacity", menuUnchecked = true, unconfirmed = true,
    gameMin = 0, gameMax = 1, group = "effects", kind = "toggle", min = 0, max = 1, maxBy = "game", tested = 1, step = 1, rec = 1 },
  { cvar = "ffxDeath", effect = "taste", menuUnchecked = true, unconfirmed = true, gameMin = 0, gameMax = 1, group = "effects", kind = "toggle",
    min = 0, max = 1, maxBy = "game", tested = 1, step = 1, rec = 1 },
  -- Ambient occlusion fine-tuning (Intel's ASSAO). Game Min/Max: the range the client's help text
  -- gives. Which SSAO levels use ASSAO is not known. The default stays Recommended.
  { cvar = "assaoRadius", effect = "taste", menuUnchecked = true, unconfirmed = true, gameMin = 0.01, gameMax = 100000,
    group = "ao", kind = "range", min = 0.5, max = 4, maxBy = "addon", tested = 1.85, step = 0.05, rec = 1.85 },
  { cvar = "assaoShadowMult", effect = "taste", menuUnchecked = true, unconfirmed = true, gameMin = 0, gameMax = 5,
    group = "ao", kind = "range", min = 0, max = 5, maxBy = "game", tested = 5, step = 0.05, rec = 1.1 },
  { cvar = "assaoShadowPower", effect = "taste", menuUnchecked = true, unconfirmed = true, gameMin = 0.5, gameMax = 5,
    group = "ao", kind = "range", min = 0.5, max = 5, maxBy = "game", tested = 5, step = 0.05, rec = 1.34 },
  { cvar = "assaoSharpness", effect = "taste", menuUnchecked = true, unconfirmed = true, gameMin = 0, gameMax = 1,
    group = "ao", kind = "range", min = 0, max = 1, maxBy = "game", tested = 1, step = 0.01, rec = 0.98 },
  { cvar = "assaoBlurPassCount", effect = "taste", menuUnchecked = true, unconfirmed = true, gameMin = 0, gameMax = 6,
    group = "ao", kind = "level", min = 0, max = 6, maxBy = "game", tested = 6, step = 1, rec = 2 },
  { cvar = "assaoDetailShadowStrength", effect = "taste", menuUnchecked = true, unconfirmed = true, gameMin = 0, gameMax = 5,
    group = "ao", kind = "range", min = 0, max = 5, maxBy = "game", tested = 5, step = 0.05, rec = 0 },
  -- The help text gives 0 to 0.2, yet the default is 0.4: no Game Min/Max, and up to 0.6 only.
  { cvar = "assaoHorizonAngleThresh", effect = "taste", menuUnchecked = true, unconfirmed = true,
    group = "ao", kind = "range", min = 0, max = 0.6, maxBy = "addon", tested = 0.4, step = 0.02, rec = 0.4 },
  { cvar = "assaoAdaptiveQualityLimit", menuUnchecked = true, unconfirmed = true, gameMin = 0, gameMax = 1,
    group = "ao", kind = "range", min = 0, max = 1, maxBy = "game", tested = 1, step = 0.05, rec = 0.45 },
  -- Fade distances: the help text gives 0 and no upper end.
  { cvar = "assaoFadeOutFrom", menuUnchecked = true, unconfirmed = true, gameMin = 0,
    group = "ao", kind = "range", min = 0, max = 500, maxBy = "addon", tested = 50, step = 10, rec = 50 },
  { cvar = "assaoFadeOutTo", menuUnchecked = true, unconfirmed = true, gameMin = 0,
    group = "ao", kind = "range", min = 50, max = 1000, maxBy = "addon", tested = 300, step = 25, rec = 300 },
}

SP.GroupTab = {}
for _, g in ipairs(SP.Groups) do SP.GroupTab[g.key] = g.tab end
function SP:TabOf(s) return SP.GroupTab[s.group] end

SP.SettingByCVar = {}
for _, s in ipairs(SP.Settings) do SP.SettingByCVar[s.cvar] = s end
