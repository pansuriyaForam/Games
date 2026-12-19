-- SNAKEVERSE Desktop UI Screens (Phase 3 + Phase 4)
-- Uses src/ui/components.lua for consistent neon buttons, panels, and keyboard focus navigation,
-- src/ui/phase4_screens.lua for Campaign / Challenge / Daily screens,
-- and src/core/display.lua for safe virtual scissor clipping (zero graphics state leaks).

local settings      = require("settings")
local skins         = require("skins")
local achievements  = require("achievements")
local campaign      = require("src.campaign.campaign")
local challenges    = require("src.challenges.challenges")
local display       = require("src.core.display")
local Components    = require("src.ui.components")
local Phase4Screens = require("src.ui.phase4_screens")
local utils         = require("src.core.utils")

local Screens = {
    fonts = {},
    screenShake = { x = 0, y = 0, timer = 0, intensity = 0 },
    scorePop = 0,
    confirmReset = false,
    lastScreen = nil
}

-- Cache all fonts once at startup (never allocate inside love.draw)
function Screens.initFonts()
    Screens.fonts.splash    = love.graphics.newFont(56)
    Screens.fonts.title     = love.graphics.newFont(44)
    Screens.fonts.heading   = love.graphics.newFont(26)
    Screens.fonts.medium    = love.graphics.newFont(18)
    Screens.fonts.body      = love.graphics.newFont(14)
    Screens.fonts.smallBold = love.graphics.newFont(13)
    Screens.fonts.tiny      = love.graphics.newFont(11)
end

function Screens.triggerScreenShake(intensity, animIntensity)
    if animIntensity == "low" then return end
    local scale = animIntensity == "medium" and 0.6 or 1.0
    Screens.screenShake.timer = 0.22
    Screens.screenShake.intensity = intensity * scale
end

function Screens.update(dt, mx, my)
    if Screens.screenShake.timer > 0 then
        Screens.screenShake.timer = math.max(0, Screens.screenShake.timer - dt)
        Screens.screenShake.x = love.math.random(-Screens.screenShake.intensity, Screens.screenShake.intensity)
        Screens.screenShake.y = love.math.random(-Screens.screenShake.intensity, Screens.screenShake.intensity)
    else
        Screens.screenShake.x, Screens.screenShake.y = 0, 0
    end
    if Screens.scorePop > 0 then
        Screens.scorePop = math.max(0, Screens.scorePop - dt * 4)
    end
    Components.updateMouseHover(mx, my, dt)
end

function Screens.moveFocus(delta)
    return Components.moveFocus(delta)
end

function Screens.getFocusedId()
    return Components.getFocusedId()
end

function Screens.hitTest(mx, my)
    return Components.hitTest(mx, my)
end

-- Build layout & focus list for the active screen (called before drawing so focus & hitTest stay exact)
local function begin(screenName)
    local changed = (Screens.lastScreen ~= screenName)
    Screens.lastScreen = screenName
    Components.beginScreen(changed)
end

local function drawAllButtons()
    Components.clampFocus()
    for i, b in ipairs(Components.items) do
        Components.drawButton(b, i, Screens.fonts)
    end
end

-- Phase 4 Screen Delegations
function Screens.drawCampaignMap(saveData)
    Phase4Screens.drawCampaignMap(saveData, Screens.fonts, begin)
end

function Screens.drawCampaignDetail(levelIndex, saveData)
    Phase4Screens.drawCampaignDetail(levelIndex, saveData, Screens.fonts, begin)
end

function Screens.drawChallenges(saveData)
    Phase4Screens.drawChallenges(saveData, Screens.fonts, begin)
end

function Screens.drawDaily(todayCfg, saveData)
    Phase4Screens.drawDaily(todayCfg, saveData, Screens.fonts, begin)
end

function Screens.drawObjectiveBanner(text, bossInstance)
    Phase4Screens.drawObjectiveBanner(text, bossInstance, Screens.fonts)
end

-- 1. Animated Splash Screen
function Screens.drawSplash(splashTime, saveData)
    begin("splash")
    local vw, vh = settings.virtualWidth, settings.virtualHeight
    local progress = utils.clamp(splashTime / 0.85, 0, 1)
    local alpha = utils.clamp(splashTime / 0.45, 0, 1)

    love.graphics.setColor(0.0, 0.90, 1.0, 0.08 * alpha)
    love.graphics.circle("fill", vw / 2, vh / 2 - 20, 180 + math.sin(splashTime * 2.5) * 14)
    love.graphics.setColor(0.0, 1.0, 0.53, 0.06 * alpha)
    love.graphics.circle("fill", vw / 2, vh / 2 - 20, 120)

    local lineW = 460 * progress
    love.graphics.setColor(0.0, 0.90, 1.0, 0.75 * alpha)
    love.graphics.setLineWidth(2)
    love.graphics.line(vw / 2 - lineW / 2, vh / 2 + 20, vw / 2 + lineW / 2, vh / 2 + 20)
    love.graphics.setLineWidth(1)

    local skin = skins.getById(saveData.selectedSkin, saveData)
    local headX = vw / 2 - 210 + splashTime * 190
    for i = 14, 1, -1 do
        local sx = headX - (i - 1) * 13
        local sy = vh / 2 - 96 + math.sin(splashTime * 5 - i * 0.45) * 12
        if sx >= vw / 2 - 230 and sx <= vw / 2 + 230 then
            local col = skins.getSegmentColor(skin, i, 14, splashTime)
            love.graphics.setColor(col[1], col[2], col[3], alpha)
            love.graphics.circle("fill", sx, sy, i == 1 and 9 or math.max(4, 8.5 - i * 0.3))
        end
    end

    love.graphics.setFont(Screens.fonts.splash)
    love.graphics.setColor(0.0, 1.0, 0.62, alpha)
    love.graphics.printf("SNAKEVERSE", 0, vh / 2 - 58, vw, "center")

    love.graphics.setFont(Screens.fonts.body)
    love.graphics.setColor(0.0, 0.90, 1.0, 0.90 * alpha)
    love.graphics.printf("A NEON ARCADE ADVENTURE", 0, vh / 2 + 34, vw, "center")

    local blink = 0.45 + 0.45 * math.sin(splashTime * 4)
    love.graphics.setFont(Screens.fonts.tiny)
    love.graphics.setColor(0.65, 0.73, 0.86, blink)
    love.graphics.printf("Press any key or click to skip", 0, vh - 58, vw, "center")
    love.graphics.setColor(1, 1, 1, 1)
end

-- 2. Redesigned Desktop Main Menu (Phase 4: includes Campaign, Challenges & Daily Challenge)
function Screens.drawMainMenu(saveData, animTime)
    begin("menu")
    local cw, ch = 600, 568
    local cx = (settings.virtualWidth - cw) / 2
    local cy = (settings.virtualHeight - ch) / 2
    Components.drawCard(cx, cy, cw, ch)

    local pulse = 0.88 + 0.12 * math.sin(animTime * 2.8)
    love.graphics.setFont(Screens.fonts.title)
    love.graphics.setColor(0.0, 1.0 * pulse, 0.64, 1)
    love.graphics.printf("SNAKEVERSE", cx, cy + 16, cw, "center")
    love.graphics.setFont(Screens.fonts.tiny)
    love.graphics.setColor(0.0, 0.90, 1.0, 0.92)
    love.graphics.printf("A NEON ARCADE ADVENTURE  |  DESKTOP EDITION", cx, cy + 64, cw, "center")

    -- Animated snake banner with virtual scissor clipping
    local bx, by, bw, bh = cx + 32, cy + 84, cw - 64, 68
    love.graphics.setColor(0.02, 0.035, 0.08, 0.96)
    love.graphics.rectangle("fill", bx, by, bw, bh, 12, 12)
    love.graphics.setColor(0.0, 1.0, 0.53, 0.24)
    love.graphics.rectangle("line", bx, by, bw, bh, 12, 12)

    display.setVirtualScissor(bx + 2, by + 2, bw - 4, bh - 4)
    local skin = skins.getById(saveData.selectedSkin, saveData)
    local segs = 16
    local headX = bx + ((animTime * 95) % (bw + 200)) - 40
    for i = segs, 1, -1 do
        local sx = headX - (i - 1) * 14
        local sy = by + bh / 2 + math.sin(animTime * 4.2 - i * 0.45) * 13
        local col = skins.getSegmentColor(skin, i, segs, animTime)
        local r = i == 1 and 9.5 or math.max(4.2, 9 - i * 0.30)
        love.graphics.setColor(skin.glow[1], skin.glow[2], skin.glow[3], 0.22)
        love.graphics.circle("fill", sx, sy, r * 1.45)
        love.graphics.setColor(col[1], col[2], col[3], 1)
        love.graphics.circle("fill", sx, sy, r)
        if i == 1 then
            love.graphics.setColor(1, 1, 1, 1)
            love.graphics.circle("fill", sx + 3.5, sy - 3.0, 2.3)
            love.graphics.circle("fill", sx + 3.5, sy + 3.0, 2.3)
            love.graphics.setColor(skin.eye[1], skin.eye[2], skin.eye[3], 1)
            love.graphics.circle("fill", sx + 4.5, sy - 3.0, 1.1)
            love.graphics.circle("fill", sx + 4.5, sy + 3.0, 1.1)
        end
    end
    display.clearScissor()

    -- Best score / total points pill
    love.graphics.setColor(1.0, 0.84, 0.0, 0.10)
    love.graphics.rectangle("fill", cx + 100, cy + 162, cw - 200, 28, 14, 14)
    love.graphics.setColor(1.0, 0.84, 0.0, 0.42)
    love.graphics.rectangle("line", cx + 100, cy + 162, cw - 200, 28, 14, 14)
    love.graphics.setFont(Screens.fonts.smallBold)
    love.graphics.setColor(1.0, 0.84, 0.0, 1)
    love.graphics.printf("BEST: " .. saveData.bestScore .. "   |   TOTAL PTS: " .. saveData.totalPoints, cx, cy + 168, cw, "center")

    -- Primary & Mode Actions
    local bw2 = (cw - 76) / 2
    Components.registerButton("menu_play",         cx + 32,       cy + 202, cw - 64, 42, "QUICK PLAY (" .. settings.modes[saveData.settings.mode].label .. ")", "primary")
    Components.registerButton("menu_campaign",     cx + 32,       cy + 254, bw2,     38, "CAMPAIGN", "secondary")
    Components.registerButton("menu_challenges",   cx + 44 + bw2, cy + 254, bw2,     38, "CHALLENGES", "secondary")
    Components.registerButton("menu_daily",        cx + 32,       cy + 300, bw2,     38, "DAILY CHALLENGE", "secondary")
    Components.registerButton("menu_modes",        cx + 44 + bw2, cy + 300, bw2,     38, "CLASSIC MODES", "secondary")

    Components.registerButton("menu_skins",        cx + 32,       cy + 346, bw2,     36, "SKINS", "secondary")
    Components.registerButton("menu_stats",        cx + 44 + bw2, cy + 346, bw2,     36, "STATISTICS", "secondary")
    Components.registerButton("menu_achievements", cx + 32,       cy + 390, bw2,     36, "ACHIEVEMENTS", "secondary")
    Components.registerButton("menu_howto",        cx + 44 + bw2, cy + 390, bw2,     36, "HOW TO PLAY", "secondary")
    Components.registerButton("menu_settings",     cx + 32,       cy + 434, bw2,     36, "SETTINGS", "secondary")
    Components.registerButton("menu_credits",      cx + 44 + bw2, cy + 434, bw2,     36, "CREDITS", "secondary")
    Components.registerButton("menu_exit",         cx + 160,      cy + 482, cw - 320, 34, "EXIT GAME", "danger")

    drawAllButtons()

    love.graphics.setFont(Screens.fonts.tiny)
    love.graphics.setColor(0.55, 0.62, 0.74, 1)
    love.graphics.printf("Arrows / WASD: Navigate  |  Enter: Select  |  F11: Fullscreen", cx, cy + 532, cw, "center")
    love.graphics.setColor(1, 1, 1, 1)
end

-- 3. Dedicated Classic Game Mode Selection Screen
function Screens.drawModes(saveData)
    begin("modes")
    local cw, ch = 640, 480
    local cx, cy = (settings.virtualWidth - cw) / 2, (settings.virtualHeight - ch) / 2
    Components.drawCard(cx, cy, cw, ch)

    love.graphics.setFont(Screens.fonts.heading)
    love.graphics.setColor(0.0, 0.90, 1.0, 1)
    love.graphics.print("CLASSIC GAME MODES", cx + 28, cy + 22)

    local descMap = {
        easy    = "Relaxed pace, obstacles start at Level 3. Clear Level 10 for Victory.",
        normal  = "Balanced neon arcade speed, obstacles from Level 2. Clear Level 10.",
        hard    = "High speed, denser obstacles from Level 1. True reflex test.",
        endless = "No level cap. Continuously scaling speed for pure high-score runs."
    }

    local bestByMode = (saveData.stats and saveData.stats.bestByMode) or {}
    local y = cy + 78
    for _, modeId in ipairs(settings.modeOrder) do
        local m = settings.modes[modeId]
        local best = bestByMode[modeId] or 0
        local label = m.label .. "   (Best: " .. best .. ")"
        Components.registerButton("launch_mode_" .. modeId, cx + 28, y, cw - 56, 68, label, "secondary", {
            sublabel = descMap[modeId],
            active = (saveData.settings.mode == modeId)
        })
        y = y + 80
    end

    Components.registerButton("close_modal", cx + cw - 126, cy + 20, 98, 34, "BACK (ESC)", "secondary")
    drawAllButtons()
end

-- 4. Dedicated Statistics Screen (includes Campaign, Challenge & Daily progress)
function Screens.drawStats(saveData)
    begin("stats")
    local cw, ch = 660, 520
    local cx, cy = (settings.virtualWidth - cw) / 2, (settings.virtualHeight - ch) / 2
    Components.drawCard(cx, cy, cw, ch)

    love.graphics.setFont(Screens.fonts.heading)
    love.graphics.setColor(0.0, 0.90, 1.0, 1)
    love.graphics.print("PLAYER STATISTICS", cx + 28, cy + 22)

    local st = saveData.stats or {}
    local achUnlocked = 0
    for _ in pairs(saveData.achievements or {}) do achUnlocked = achUnlocked + 1 end
    local skinsUnlocked = 0
    for _, sk in ipairs(skins.list) do
        if sk.isUnlocked(saveData) then skinsUnlocked = skinsUnlocked + 1 end
    end
    local campCleared = 0
    for i = 1, #campaign.levels do
        if campaign.isCompleted(saveData, i) then campCleared = campCleared + 1 end
    end
    local chalCleared = 0
    for _, chItem in ipairs(challenges.list) do
        if saveData.challenges and saveData.challenges.completed and saveData.challenges.completed[chItem.id] then
            chalCleared = chalCleared + 1
        end
    end
    local dailyCleared = (saveData.daily and saveData.daily.totalCompleted) or 0

    local cards = {
        { label = "BEST SCORE",      val = tostring(saveData.bestScore or 0),        col = { 1.0, 0.84, 0.0 } },
        { label = "TOTAL POINTS",    val = tostring(saveData.totalPoints or 0),      col = { 0.0, 1.0, 0.53 } },
        { label = "GAMES PLAYED",    val = tostring(st.gamesPlayed or 0),            col = { 0.0, 0.90, 1.0 } },
        { label = "CAMPAIGN",        val = campCleared .. " / " .. #campaign.levels, col = { 0.75, 0.45, 1.0 } },
        { label = "CHALLENGES",      val = chalCleared .. " / " .. #challenges.list, col = { 1.0, 0.55, 0.14 } },
        { label = "DAILIES CLEARED", val = tostring(dailyCleared),                   col = { 1.0, 0.84, 0.0 } }
    }

    local cardW = (cw - 84) / 3
    for i, c in ipairs(cards) do
        local col = (i - 1) % 3
        local row = math.floor((i - 1) / 3)
        local sx = cx + 28 + col * (cardW + 14)
        local sy = cy + 78 + row * 82
        love.graphics.setColor(1, 1, 1, 0.045)
        love.graphics.rectangle("fill", sx, sy, cardW, 68, 12, 12)
        love.graphics.setFont(Screens.fonts.tiny)
        love.graphics.setColor(0.60, 0.68, 0.80, 1)
        love.graphics.printf(c.label, sx, sy + 10, cardW, "center")
        love.graphics.setFont(Screens.fonts.heading)
        love.graphics.setColor(c.col[1], c.col[2], c.col[3], 1)
        love.graphics.printf(c.val, sx, sy + 28, cardW, "center")
    end

    local py = cy + 266
    love.graphics.setFont(Screens.fonts.smallBold)
    love.graphics.setColor(0.95, 0.97, 1.0, 1)
    love.graphics.print(string.format("Achievements Unlocked: %d / %d", achUnlocked, #achievements.list), cx + 28, py)
    Components.drawProgressBar(cx + 28, py + 24, cw - 56, 12, achUnlocked / math.max(1, #achievements.list), { 0.0, 1.0, 0.53 })

    love.graphics.setFont(Screens.fonts.smallBold)
    love.graphics.setColor(0.95, 0.97, 1.0, 1)
    love.graphics.print(string.format("Skins Unlocked: %d / %d", skinsUnlocked, #skins.list), cx + 28, py + 56)
    Components.drawProgressBar(cx + 28, py + 80, cw - 56, 12, skinsUnlocked / math.max(1, #skins.list), { 0.0, 0.90, 1.0 })

    local bm = st.bestByMode or {}
    love.graphics.setFont(Screens.fonts.tiny)
    love.graphics.setColor(0.66, 0.74, 0.86, 1)
    love.graphics.printf(
        string.format("Classic Bests — Easy: %d  |  Normal: %d  |  Hard: %d  |  Endless: %d  |  Food: %d",
            bm.easy or 0, bm.normal or 0, bm.hard or 0, bm.endless or 0, st.totalFood or 0),
        cx + 28, cy + ch - 76, cw - 56, "center"
    )

    Components.registerButton("close_modal", cx + cw - 126, cy + 20, 98, 34, "BACK (ESC)", "secondary")
    drawAllButtons()
end

-- 5. Dedicated Credits Screen
function Screens.drawCredits()
    begin("credits")
    local cw, ch = 580, 440
    local cx, cy = (settings.virtualWidth - cw) / 2, (settings.virtualHeight - ch) / 2
    Components.drawCard(cx, cy, cw, ch)

    love.graphics.setFont(Screens.fonts.heading)
    love.graphics.setColor(0.0, 0.90, 1.0, 1)
    love.graphics.print("CREDITS", cx + 28, cy + 22)

    local entries = {
        { role = "GAME TITLE",     val = "SNAKEVERSE — A Neon Arcade Adventure (v2.2)" },
        { role = "ENGINE & STACK", val = "LÖVE2D 11.4+ (Lua)  +  Optional HTML5 Canvas Edition" },
        { role = "MODES & SYSTEMS",val = "Classic, Campaign, Boss Encounters, Challenges & Offline Daily" },
        { role = "AUDIO",          val = "Original SFX + Procedural LÖVE2D SoundData Synthesizer" },
        { role = "LICENSE",        val = "MIT License — Open for Portfolio & Indie Distribution" }
    }
    local y = cy + 80
    for _, e in ipairs(entries) do
        love.graphics.setColor(1, 1, 1, 0.04)
        love.graphics.rectangle("fill", cx + 28, y, cw - 56, 54, 10, 10)
        love.graphics.setFont(Screens.fonts.tiny)
        love.graphics.setColor(0.0, 1.0, 0.53, 1)
        love.graphics.print(e.role, cx + 44, y + 9)
        love.graphics.setFont(Screens.fonts.body)
        love.graphics.setColor(0.92, 0.95, 1.0, 1)
        love.graphics.print(e.val, cx + 44, y + 27)
        y = y + 64
    end

    Components.registerButton("close_modal", cx + cw - 126, cy + 20, 98, 34, "BACK (ESC)", "secondary")
    drawAllButtons()
end

-- 6. Gameplay HUD
function Screens.drawHUD(gameState, saveData, snakeObj, audioObj)
    begin("playing")
    local bx = settings.boardOffsetX
    local bw = settings.gridWidth * settings.gridSize
    local hx, hy, hw, hh = bx, 14, bw, 56

    love.graphics.setColor(0.035, 0.055, 0.14, 0.94)
    love.graphics.rectangle("fill", hx, hy, hw, hh, 12, 12)
    love.graphics.setColor(0.0, 0.90, 1.0, 0.30)
    love.graphics.setLineWidth(1.3)
    love.graphics.rectangle("line", hx, hy, hw, hh, 12, 12)
    love.graphics.setLineWidth(1)

    local modeLabel = gameState.hudModeLabel or settings.modes[gameState.mode].label
    local cols = {
        { label = "SCORE", val = tostring(gameState.score), col = Screens.scorePop > 0 and {0, 1, 0.53} or {0.96, 0.97, 1} },
        { label = "BEST",  val = tostring(saveData.bestScore), col = {1.0, 0.84, 0.0} },
        { label = "LEVEL", val = tostring(gameState.level), col = {0.0, 0.90, 1.0} },
        { label = "MODE",  val = modeLabel, col = {0.75, 0.45, 1.0} }
    }
    for i, c in ipairs(cols) do
        local cx = hx + 18 + (i - 1) * 118
        love.graphics.setFont(Screens.fonts.tiny)
        love.graphics.setColor(0.55, 0.62, 0.74, 1)
        love.graphics.print(c.label, cx, hy + 8)
        love.graphics.setFont(Screens.fonts.medium)
        love.graphics.setColor(c.col[1], c.col[2], c.col[3], 1)
        love.graphics.print(c.val, cx, hy + 24)
    end

    Components.registerButton("hud_pause",   hx + hw - 242, hy + 11, 70, 34, "PAUSE", "secondary")
    Components.registerButton("hud_mute",    hx + hw - 164, hy + 11, 50, 34, audioObj.muted and "MUTE" or "SFX", "secondary")
    Components.registerButton("hud_restart", hx + hw - 106, hy + 11, 50, 34, "RST", "secondary")
    Components.registerButton("hud_menu",    hx + hw - 48,  hy + 11, 38, 34, "X", "secondary")

    -- Active ability chips (placed below the board during Phase 4 runs so the objective banner has clear space)
    local ax = hx + 4
    local ay = (gameState.runKind and gameState.runKind ~= "classic") and 656 or (hy + hh + 8)
    local chipH = (gameState.runKind and gameState.runKind ~= "classic") and 20 or 22
    local function drawChip(text, col, frac)
        local cw = 132
        love.graphics.setColor(0.04, 0.07, 0.16, 0.94)
        love.graphics.rectangle("fill", ax, ay, cw, chipH, 10, 10)
        love.graphics.setColor(col[1], col[2], col[3], 0.9)
        love.graphics.setLineWidth(1.2)
        love.graphics.rectangle("line", ax, ay, cw, chipH, 10, 10)
        love.graphics.setFont(Screens.fonts.tiny)
        love.graphics.print(text, ax + 10, ay + (chipH == 20 and 3 or 4))
        if frac then
            Components.drawProgressBar(ax + 78, ay + (chipH == 20 and 7 or 8), 44, 6, frac, col)
        end
        ax = ax + cw + 8
    end

    if snakeObj.abilities.shield then drawChip("SHIELD READY", {0.0, 0.90, 1.0}, nil) end
    if snakeObj.abilities.magnet > 0 then drawChip("MAGNET", {1.0, 0.55, 0.14}, snakeObj.abilities.magnet / 8.5) end
    if snakeObj.abilities.slowMo > 0 then drawChip("SLOW-MO", {0.71, 0.30, 1.0}, snakeObj.abilities.slowMo / 7.0) end
    if snakeObj.abilities.speedBoost > 0 then drawChip("TURBO 2x", {0.0, 1.0, 0.53}, snakeObj.abilities.speedBoost / 6.5) end
    if snakeObj.abilities.slowFood > 0 then drawChip("CHILL", {0.48, 0.64, 1.0}, snakeObj.abilities.slowFood / 7.0) end

    if saveData.settings.showDpad then
        local dx, dy = settings.virtualWidth - 156, settings.virtualHeight - 118
        Components.registerButton("dpad_up",    dx + 48, dy,      44, 40, "^", "pill")
        Components.registerButton("dpad_left",  dx,      dy + 46, 44, 40, "<", "pill")
        Components.registerButton("dpad_down",  dx + 48, dy + 46, 44, 40, "v", "pill")
        Components.registerButton("dpad_right", dx + 96, dy + 46, 44, 40, ">", "pill")
    end

    drawAllButtons()
end

-- 7. Pause Overlay
function Screens.drawPause()
    begin("paused")
    love.graphics.setColor(0.01, 0.02, 0.06, 0.74)
    love.graphics.rectangle("fill", 0, 0, settings.virtualWidth, settings.virtualHeight)
    local cw, ch = 420, 324
    local cx, cy = (settings.virtualWidth - cw) / 2, (settings.virtualHeight - ch) / 2
    Components.drawCard(cx, cy, cw, ch)

    love.graphics.setFont(Screens.fonts.heading)
    love.graphics.setColor(0.0, 0.90, 1.0, 1)
    love.graphics.printf("PAUSED", cx, cy + 26, cw, "center")

    Components.registerButton("pause_resume",   cx + 36, cy + 82,  cw - 72, 48, "RESUME", "primary")
    Components.registerButton("pause_restart",  cx + 36, cy + 144, cw - 72, 40, "RESTART", "secondary")
    Components.registerButton("pause_settings", cx + 36, cy + 194, cw - 72, 40, "SETTINGS", "secondary")
    Components.registerButton("pause_menu",     cx + 36, cy + 244, cw - 72, 40, "MAIN MENU", "secondary")
    drawAllButtons()
end

-- 8. Game Over / Victory Screen (supports Classic, Campaign, Boss, Challenge & Daily)
function Screens.drawResult(isVictory, gameState, saveData)
    begin(isVictory and "victory" or "gameover")
    love.graphics.setColor(0.01, 0.02, 0.06, 0.80)
    love.graphics.rectangle("fill", 0, 0, settings.virtualWidth, settings.virtualHeight)

    local hasNextWorld = isVictory and gameState.runKind == "campaign" and gameState.campaignLevelIndex and gameState.campaignLevelIndex < #campaign.levels
    local hasEndless   = isVictory and (not gameState.runKind or gameState.runKind == "classic")
    local hasExtraBtn  = hasNextWorld or hasEndless

    local cw, ch = 500, hasExtraBtn and 476 or 424
    local cx, cy = (settings.virtualWidth - cw) / 2, (settings.virtualHeight - ch) / 2
    Components.drawCard(cx, cy, cw, ch)

    local titleText = gameState.resultTitle or (isVictory and "VICTORY!" or "GAME OVER")
    love.graphics.setFont(Screens.fonts.title)
    if isVictory then
        love.graphics.setColor(1.0, 0.84, 0.0, 1)
    else
        love.graphics.setColor(1.0, 0.23, 0.36, 1)
    end
    love.graphics.printf(titleText, cx, cy + 20, cw, "center")

    if gameState.resultSubtitle then
        love.graphics.setFont(Screens.fonts.body)
        love.graphics.setColor(0.75, 0.86, 0.98, 1)
        love.graphics.printf(gameState.resultSubtitle, cx + 24, cy + 72, cw - 48, "center")
    elseif gameState.newRecord then
        love.graphics.setFont(Screens.fonts.smallBold)
        love.graphics.setColor(1.0, 0.84, 0.0, 1)
        love.graphics.printf("*** NEW PERSONAL BEST! ***", cx, cy + 74, cw, "center")
    end

    local stats = {
        { label = "FINAL SCORE",    val = tostring(gameState.score),     col = {1, 1, 1} },
        { label = "BEST SCORE",     val = tostring(saveData.bestScore),  col = {1.0, 0.84, 0.0} },
        { label = "FOOD COLLECTED", val = tostring(gameState.foodEaten), col = {0.0, 1.0, 0.53} },
        { label = "TIME SURVIVED",  val = math.floor(gameState.elapsed or 0) .. "s", col = {0.0, 0.90, 1.0} }
    }
    local sw = (cw - 80) / 2
    for i, st in ipairs(stats) do
        local colIdx = (i - 1) % 2
        local rowIdx = math.floor((i - 1) / 2)
        local sx = cx + 32 + colIdx * (sw + 16)
        local sy = cy + 114 + rowIdx * 68
        love.graphics.setColor(1, 1, 1, 0.05)
        love.graphics.rectangle("fill", sx, sy, sw, 56, 10, 10)
        love.graphics.setFont(Screens.fonts.tiny)
        love.graphics.setColor(0.58, 0.65, 0.78, 1)
        love.graphics.printf(st.label, sx, sy + 8, sw, "center")
        love.graphics.setFont(Screens.fonts.heading)
        love.graphics.setColor(st.col[1], st.col[2], st.col[3], 1)
        love.graphics.printf(st.val, sx, sy + 24, sw, "center")
    end

    local by = cy + 266
    if hasNextWorld then
        Components.registerButton("res_next_campaign", cx + 32, by, cw - 64, 48, "NEXT WORLD", "primary")
        by = by + 58
        Components.registerButton("res_again", cx + 32, by, cw - 64, 40, "REPLAY LEVEL (R)", "secondary")
    else
        Components.registerButton("res_again", cx + 32, by, cw - 64, 48, "PLAY AGAIN (R)", "primary")
        if hasEndless then
            by = by + 58
            Components.registerButton("res_endless", cx + 32, by, cw - 64, 40, "CONTINUE IN ENDLESS", "secondary")
        end
    end
    Components.registerButton("res_menu", cx + 32, by + 56, cw - 64, 40, "MAIN MENU", "secondary")
    drawAllButtons()
end

-- 9. Skins Screen
function Screens.drawSkins(saveData, animTime)
    begin("skins")
    local cw, ch = 680, 520
    local cx, cy = (settings.virtualWidth - cw) / 2, (settings.virtualHeight - ch) / 2
    Components.drawCard(cx, cy, cw, ch)

    love.graphics.setFont(Screens.fonts.heading)
    love.graphics.setColor(0.0, 0.90, 1.0, 1)
    love.graphics.print("SNAKE SKINS", cx + 28, cy + 22)

    local cardW, cardH = 196, 114
    for idx, skin in ipairs(skins.list) do
        local col = (idx - 1) % 3
        local row = math.floor((idx - 1) / 3)
        local sx = cx + 28 + col * (cardW + 18)
        local sy = cy + 74 + row * (cardH + 14)
        local unlocked = skin.isUnlocked(saveData)
        local selected = saveData.selectedSkin == skin.id

        Components.registerButton("skin_" .. skin.id, sx, sy, cardW, cardH, "", "secondary", { disabled = not unlocked })
        local focused = (Components.focusIndex == #Components.items)

        love.graphics.setColor(selected and 0.0 or 1.0, selected and 1.0 or 1.0, selected and 0.53 or 1.0, selected and 0.14 or 0.05)
        love.graphics.rectangle("fill", sx, sy, cardW, cardH, 12, 12)
        love.graphics.setColor(focused and 0.0 or (selected and 0.0 or 1.0), focused and 0.95 or (selected and 1.0 or 1.0), focused and 1.0 or (selected and 0.53 or 1.0), (focused or selected) and 0.95 or 0.18)
        love.graphics.setLineWidth((focused or selected) and 2 or 1.3)
        love.graphics.rectangle("line", sx, sy, cardW, cardH, 12, 12)
        love.graphics.setLineWidth(1)

        for i = 7, 1, -1 do
            local pc = skins.getSegmentColor(skin, i, 7, animTime)
            love.graphics.setColor(pc[1], pc[2], pc[3], unlocked and 1.0 or 0.38)
            love.graphics.circle("fill", sx + 146 - (i - 1) * 16, sy + 32 + math.sin(i * 0.7) * 5, i == 1 and 9 or 7)
        end

        love.graphics.setFont(Screens.fonts.smallBold)
        love.graphics.setColor(0.95, 0.97, 1.0, unlocked and 1.0 or 0.55)
        love.graphics.print(skin.name, sx + 12, sy + 64)
        love.graphics.setFont(Screens.fonts.tiny)
        love.graphics.setColor(selected and 0.0 or 0.62, selected and 1.0 or 0.70, selected and 0.53 or 0.82, 1)
        love.graphics.print(selected and "EQUIPPED" or (unlocked and "Enter / Click" or "LOCKED: " .. skin.reqText), sx + 12, sy + 86)
    end

    local closeBtn = Components.registerButton("close_modal", cx + cw - 126, cy + 20, 98, 34, "BACK (ESC)", "secondary")
    Components.clampFocus()
    Components.drawButton(closeBtn, #Components.items, Screens.fonts)
    love.graphics.setColor(1, 1, 1, 1)
end

-- 10. How To Play Screen
function Screens.drawHowTo()
    begin("howto")
    local cw, ch = 660, 480
    local cx, cy = (settings.virtualWidth - cw) / 2, (settings.virtualHeight - ch) / 2
    Components.drawCard(cx, cy, cw, ch)

    love.graphics.setFont(Screens.fonts.heading)
    love.graphics.setColor(0.0, 0.90, 1.0, 1)
    love.graphics.print("HOW TO PLAY", cx + 28, cy + 22)

    local lines = {
        { title = "CONTROLS", body = "Arrow Keys or WASD to steer. F11 toggles Fullscreen. Space/P: Pause, R: Restart, M: Mute, Esc: Back." },
        { title = "SPECIAL FOODS & ABILITIES", body = "Red (+10), Gold (* +50), Cyan (> Turbo 2x), Blue (~ Chill), Purple (? Shield / Magnet / Slow-Mo)." },
        { title = "CAMPAIGN & BOSSES", body = "Conquer 5 themed worlds. In Boss Arenas, dodge glowing telegraph warnings and eat food to damage the Boss." },
        { title = "CHALLENGES & DAILY", body = "Master 5 special rule challenges or play today's offline deterministic Daily Challenge." }
    }
    local y = cy + 78
    for _, item in ipairs(lines) do
        love.graphics.setColor(1, 1, 1, 0.05)
        love.graphics.rectangle("fill", cx + 28, y, cw - 56, 84, 12, 12)
        love.graphics.setFont(Screens.fonts.smallBold)
        love.graphics.setColor(0.0, 1.0, 0.53, 1)
        love.graphics.print(item.title, cx + 44, y + 12)
        love.graphics.setFont(Screens.fonts.body)
        love.graphics.setColor(0.84, 0.88, 0.96, 1)
        love.graphics.printf(item.body, cx + 44, y + 34, cw - 88, "left")
        y = y + 96
    end

    Components.registerButton("close_modal", cx + cw - 126, cy + 20, 98, 34, "BACK (ESC)", "secondary")
    drawAllButtons()
end

-- 11. Achievements Screen (2-column grid cleanly fits all 12 Classic + Phase 4 achievements)
function Screens.drawAchievements(saveData)
    begin("achievements")
    local cw, ch = 720, 520
    local cx, cy = (settings.virtualWidth - cw) / 2, (settings.virtualHeight - ch) / 2
    Components.drawCard(cx, cy, cw, ch)

    love.graphics.setFont(Screens.fonts.heading)
    love.graphics.setColor(0.0, 0.90, 1.0, 1)
    love.graphics.print("ACHIEVEMENTS", cx + 28, cy + 22)

    local cardW = (cw - 72) / 2
    local cardH = 60
    for idx, a in ipairs(achievements.list) do
        local col = (idx - 1) % 2
        local row = math.floor((idx - 1) / 2)
        local sx = cx + 28 + col * (cardW + 16)
        local sy = cy + 74 + row * (cardH + 10)
        local done = saveData.achievements[a.id] == true

        love.graphics.setColor(done and 0.0 or 1.0, done and 1.0 or 1.0, done and 0.53 or 1.0, done and 0.11 or 0.04)
        love.graphics.rectangle("fill", sx, sy, cardW, cardH, 10, 10)
        love.graphics.setColor(done and 0.0 or 1.0, done and 1.0 or 1.0, done and 0.53 or 1.0, done and 0.58 or 0.14)
        love.graphics.rectangle("line", sx, sy, cardW, cardH, 10, 10)

        love.graphics.setFont(Screens.fonts.smallBold)
        love.graphics.setColor(0.96, 0.97, 1.0, 1)
        love.graphics.print(a.name, sx + 12, sy + 8)
        love.graphics.setFont(Screens.fonts.tiny)
        love.graphics.setColor(0.64, 0.72, 0.84, 1)
        love.graphics.printf(a.desc, sx + 12, sy + 28, cardW - 92, "left")

        love.graphics.setFont(Screens.fonts.tiny)
        love.graphics.setColor(done and 0.0 or 0.55, done and 1.0 or 0.62, done and 0.53 or 0.74, 1)
        love.graphics.printf(done and "UNLOCKED" or "LOCKED", sx + cardW - 82, sy + 22, 70, "right")
    end

    Components.registerButton("close_modal", cx + cw - 126, cy + 20, 98, 34, "BACK (ESC)", "secondary")
    drawAllButtons()
end

-- 12. Settings Screen (includes Desktop Fullscreen & Resolution Presets)
function Screens.drawSettings(saveData)
    begin("settings")
    local cw, ch = 580, 580
    local cx, cy = (settings.virtualWidth - cw) / 2, (settings.virtualHeight - ch) / 2
    Components.drawCard(cx, cy, cw, ch)

    love.graphics.setFont(Screens.fonts.heading)
    love.graphics.setColor(0.0, 0.90, 1.0, 1)
    love.graphics.print("SETTINGS", cx + 28, cy + 20)

    local s = saveData.settings
    local rows = {
        { label = "Display Mode (F11)",  id = "set_fullscreen", val = s.fullscreen and "FULLSCREEN" or "WINDOWED", active = s.fullscreen },
        { label = "Window Resolution",   id = "set_resolution", val = display.getResolutionLabel(s.resolutionIndex), active = not s.fullscreen },
        { label = "Background Music",    id = "set_music",      val = s.musicOn and "ON" or "OFF",   active = s.musicOn },
        { label = "Music Volume",        id = "set_mvol",       val = math.floor(s.musicVol * 100) .. "%", active = true },
        { label = "Sound Effects",       id = "set_sfx",        val = s.sfxOn and "ON" or "OFF",     active = s.sfxOn },
        { label = "SFX Volume",          id = "set_svol",       val = math.floor(s.sfxVol * 100) .. "%", active = true },
        { label = "Animation Intensity", id = "set_anim",       val = string.upper(s.animIntensity), active = true },
        { label = "Arena Theme",         id = "set_theme",      val = settings.themes[s.theme].name, active = true },
        { label = "On-Screen D-Pad",     id = "set_dpad",       val = s.showDpad and "ON" or "OFF",  active = s.showDpad }
    }

    local y = cy + 68
    for _, r in ipairs(rows) do
        love.graphics.setColor(1, 1, 1, 0.04)
        love.graphics.rectangle("fill", cx + 28, y, cw - 56, 40, 10, 10)
        love.graphics.setFont(Screens.fonts.body)
        love.graphics.setColor(0.95, 0.97, 1.0, 1)
        love.graphics.print(r.label, cx + 44, y + 11)
        Components.registerButton(r.id, cx + cw - 190, y + 4, 148, 32, r.val, "pill", { active = r.active })
        y = y + 46
    end

    if not Screens.confirmReset then
        Components.registerButton("set_reset_ask", cx + 28, cy + ch - 56, 175, 36, "RESET GAME DATA", "danger")
    else
        love.graphics.setFont(Screens.fonts.smallBold)
        love.graphics.setColor(1.0, 0.45, 0.55, 1)
        love.graphics.print("Erase all progress?", cx + 28, cy + ch - 45)
        Components.registerButton("set_reset_yes", cx + 210, cy + ch - 56, 120, 36, "YES, RESET", "danger")
        Components.registerButton("set_reset_no",  cx + 342, cy + ch - 56, 100, 36, "CANCEL", "secondary")
    end

    Components.registerButton("close_modal", cx + cw - 126, cy + 18, 98, 34, "BACK (ESC)", "secondary")
    drawAllButtons()
end

return Screens
