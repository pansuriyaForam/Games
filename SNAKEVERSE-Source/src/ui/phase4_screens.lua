-- Dedicated UI Screens for Phase 4: Campaign Map, Level Details, Boss Intro, Challenge Select & Daily Challenge
-- Keeps src/ui/screens.lua clean and modular.

local settings   = require("settings")
local campaign   = require("src.campaign.campaign")
local challenges = require("src.challenges.challenges")
local daily      = require("src.daily.daily")
local Components = require("src.ui.components")

local Phase4Screens = {}

local function drawButtons(fonts)
    Components.clampFocus()
    for i, b in ipairs(Components.items) do
        Components.drawButton(b, i, fonts)
    end
end

-- 1. Campaign World Selection Screen
function Phase4Screens.drawCampaignMap(saveData, fonts, beginFn)
    beginFn("campaign")
    local cw, ch = 680, 520
    local cx, cy = (settings.virtualWidth - cw) / 2, (settings.virtualHeight - ch) / 2
    Components.drawCard(cx, cy, cw, ch)

    love.graphics.setFont(fonts.heading)
    love.graphics.setColor(0.0, 0.90, 1.0, 1)
    love.graphics.print("CAMPAIGN MODE", cx + 28, cy + 22)

    local y = cy + 76
    for _, lvl in ipairs(campaign.levels) do
        local unlocked = campaign.isUnlocked(saveData, lvl.index)
        local cleared  = campaign.isCompleted(saveData, lvl.index)
        local best     = (saveData.campaign and saveData.campaign.bestScores and saveData.campaign.bestScores[lvl.index]) or 0
        local tag      = cleared and ("CLEARED  |  Best: " .. best) or (unlocked and "UNLOCKED" or "LOCKED")
        local title    = lvl.name .. "   [" .. tag .. "]"
        local sub      = unlocked and lvl.objectiveText or "Clear the previous world to unlock."

        Components.registerButton("camp_select_" .. lvl.index, cx + 28, y, cw - 56, 68, title, "secondary", {
            sublabel = sub,
            disabled = not unlocked
        })
        y = y + 78
    end

    Components.registerButton("close_modal", cx + cw - 126, cy + 20, 98, 34, "BACK (ESC)", "secondary")
    drawButtons(fonts)
end

-- 2. Campaign Level Detail / Boss Intro Screen
function Phase4Screens.drawCampaignDetail(levelIndex, saveData, fonts, beginFn)
    beginFn("campaign_detail")
    local lvl = campaign.getLevel(levelIndex) or campaign.levels[1]
    local cw, ch = 600, 420
    local cx, cy = (settings.virtualWidth - cw) / 2, (settings.virtualHeight - ch) / 2
    Components.drawCard(cx, cy, cw, ch)

    love.graphics.setFont(fonts.tiny)
    love.graphics.setColor(lvl.boss and 1.0 or 0.0, lvl.boss and 0.35 or 1.0, lvl.boss and 0.50 or 0.62, 1)
    love.graphics.print(lvl.boss and "BOSS ENCOUNTER" or "CAMPAIGN MISSION", cx + 32, cy + 24)

    love.graphics.setFont(fonts.heading)
    love.graphics.setColor(0.96, 0.98, 1.0, 1)
    love.graphics.print(lvl.name, cx + 32, cy + 44)

    love.graphics.setFont(fonts.body)
    love.graphics.setColor(0.0, 0.90, 1.0, 1)
    love.graphics.print(lvl.subtitle, cx + 32, cy + 78)

    love.graphics.setColor(1, 1, 1, 0.05)
    love.graphics.rectangle("fill", cx + 32, cy + 114, cw - 64, 150, 12, 12)
    love.graphics.setFont(fonts.smallBold)
    love.graphics.setColor(0.0, 1.0, 0.53, 1)
    love.graphics.print("OBJECTIVE & BRIEFING", cx + 48, cy + 128)
    love.graphics.setFont(fonts.body)
    love.graphics.setColor(0.88, 0.92, 0.98, 1)
    love.graphics.printf(lvl.objectiveText, cx + 48, cy + 154, cw - 96, "left")

    local extra = string.format(
        "Obstacles: %d   |   Theme: %s   |   Best Score: %d",
        lvl.obstacleCount or 0,
        settings.themes[lvl.theme].name,
        (saveData.campaign and saveData.campaign.bestScores and saveData.campaign.bestScores[lvl.index]) or 0
    )
    love.graphics.setFont(fonts.tiny)
    love.graphics.setColor(0.65, 0.72, 0.85, 1)
    love.graphics.print(extra, cx + 48, cy + 226)

    Components.registerButton("camp_launch_" .. lvl.index, cx + 32, cy + 286, cw - 64, 48, lvl.boss and "ENTER BOSS ARENA" or "START MISSION", "primary")
    Components.registerButton("camp_back", cx + 32, cy + 346, cw - 64, 38, "BACK TO CAMPAIGN MAP", "secondary")
    drawButtons(fonts)
end

-- 3. Challenge Mode Selection Screen
function Phase4Screens.drawChallenges(saveData, fonts, beginFn)
    beginFn("challenges")
    local cw, ch = 680, 520
    local cx, cy = (settings.virtualWidth - cw) / 2, (settings.virtualHeight - ch) / 2
    Components.drawCard(cx, cy, cw, ch)

    love.graphics.setFont(fonts.heading)
    love.graphics.setColor(0.0, 0.90, 1.0, 1)
    love.graphics.print("CHALLENGE MODE", cx + 28, cy + 22)

    local y = cy + 76
    for _, chItem in ipairs(challenges.list) do
        local done = saveData.challenges and saveData.challenges.completed and saveData.challenges.completed[chItem.id]
        local best = (saveData.challenges and saveData.challenges.bestScores and saveData.challenges.bestScores[chItem.id]) or 0
        local title = chItem.name .. "   [" .. (done and ("CLEARED | Best: " .. best) or ("Best: " .. best)) .. "]"
        Components.registerButton("chal_launch_" .. chItem.id, cx + 28, y, cw - 56, 68, title, "secondary", {
            sublabel = chItem.rulesText
        })
        y = y + 78
    end

    Components.registerButton("close_modal", cx + cw - 126, cy + 20, 98, 34, "BACK (ESC)", "secondary")
    drawButtons(fonts)
end

-- 4. Daily Challenge Screen
function Phase4Screens.drawDaily(todayCfg, saveData, fonts, beginFn)
    beginFn("daily")
    local cw, ch = 600, 440
    local cx, cy = (settings.virtualWidth - cw) / 2, (settings.virtualHeight - ch) / 2
    Components.drawCard(cx, cy, cw, ch)

    local entry = daily.getEntry(saveData, todayCfg.date)
    love.graphics.setFont(fonts.tiny)
    love.graphics.setColor(1.0, 0.84, 0.0, 1)
    love.graphics.print("DAILY CHALLENGE  |  " .. todayCfg.date .. "  |  SEED #" .. todayCfg.seed, cx + 32, cy + 24)

    love.graphics.setFont(fonts.heading)
    love.graphics.setColor(0.0, 0.95, 1.0, 1)
    love.graphics.print(todayCfg.name, cx + 32, cy + 48)

    love.graphics.setColor(1, 1, 1, 0.05)
    love.graphics.rectangle("fill", cx + 32, cy + 96, cw - 64, 174, 12, 12)
    love.graphics.setFont(fonts.smallBold)
    love.graphics.setColor(0.0, 1.0, 0.53, 1)
    love.graphics.print("TODAY'S DETERMINISTIC RULES", cx + 48, cy + 112)
    love.graphics.setFont(fonts.body)
    love.graphics.setColor(0.90, 0.94, 1.0, 1)
    love.graphics.printf(todayCfg.rulesText, cx + 48, cy + 138, cw - 96, "left")

    love.graphics.setFont(fonts.smallBold)
    love.graphics.setColor(entry.completed and 0.0 or 1.0, entry.completed and 1.0 or 0.84, entry.completed and 0.53 or 0.25, 1)
    love.graphics.print("Status: " .. (entry.completed and "COMPLETED TODAY!" or "NOT YET COMPLETED"), cx + 48, cy + 196)
    love.graphics.setFont(fonts.tiny)
    love.graphics.setColor(0.70, 0.78, 0.90, 1)
    love.graphics.print(
        string.format("Today's Best: %d   |   Attempts: %d   |   Total Dailies Cleared: %d",
            entry.bestScore or 0, entry.attempts or 0, (saveData.daily and saveData.daily.totalCompleted) or 0),
        cx + 48, cy + 224
    )

    Components.registerButton("daily_launch", cx + 32, cy + 294, cw - 64, 48, entry.completed and "REPLAY FOR HIGHER SCORE" or "START DAILY CHALLENGE", "primary")
    Components.registerButton("close_modal", cx + 32, cy + 356, cw - 64, 38, "BACK (ESC)", "secondary")
    drawButtons(fonts)
end

-- 5. Active Objective / Boss Health Banner drawn cleanly above the board during Phase 4 runs
function Phase4Screens.drawObjectiveBanner(text, bossInstance, fonts)
    if not text then return end
    local bx = settings.boardOffsetX
    local bw = settings.gridWidth * settings.gridSize
    local by = 76

    love.graphics.setColor(0.04, 0.07, 0.16, 0.94)
    love.graphics.rectangle("fill", bx, by, bw, 28, 8, 8)
    love.graphics.setColor(bossInstance and 1.0 or 0.0, bossInstance and 0.28 or 0.90, bossInstance and 0.45 or 1.0, 0.55)
    love.graphics.rectangle("line", bx, by, bw, 28, 8, 8)

    love.graphics.setFont(fonts.tiny)
    love.graphics.setColor(0.95, 0.97, 1.0, 1)
    love.graphics.print(text, bx + 12, by + 7)

    if bossInstance and not bossInstance.defeated then
        local barW = 200
        local barX = bx + bw - barW - 12
        Components.drawProgressBar(barX, by + 9, barW, 10, bossInstance.hp / math.max(1, bossInstance.maxHp), { 1.0, 0.23, 0.40 })
    end
    love.graphics.setColor(1, 1, 1, 1)
end

return Phase4Screens
