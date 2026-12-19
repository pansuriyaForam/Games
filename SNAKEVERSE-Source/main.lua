-- SNAKEVERSE: A Neon Arcade Adventure (LÖVE2D Edition — Phase 4 Campaign, Challenges, Bosses & Daily)
local settings     = require("settings")
local storage      = require("storage")
local skins        = require("skins")
local achievements = require("achievements")
local audio        = require("audio")
local background   = require("background")
local particles    = require("particles")
local display      = require("src.core.display")
local transition   = require("src.core.transition")
local obstacles    = require("src.world.obstacles")
local food         = require("src.world.food")
local Snake        = require("src.entities.snake")
local Boss         = require("src.boss.boss")
local campaign     = require("src.campaign.campaign")
local challenges   = require("src.challenges.challenges")
local daily        = require("src.daily.daily")
local ui           = require("src.ui.screens")

local saveData
local playerSnake
local screen = "splash" -- splash | menu | modes | campaign | campaign_detail | challenges | daily | stats | credits | playing | paused | gameover | victory | skins | howto | achievements | settings
local settingsReturn = "menu"
local selectedCampaignIndex = 1
local todayDaily = nil
local animTime = 0
local splashTime = 0
local SPLASH_DURATION = 2.6

local activeCampaignLevel = nil
local activeChallenge = nil
local activeDaily = nil
local activeBoss = nil
local activeThemeOverride = nil
local activeModeCfg = nil

local gameState = {
    runKind = "classic", -- classic | campaign | challenge | daily
    mode = "normal",
    hudModeLabel = nil,
    campaignLevelIndex = nil,
    score = 0,
    level = 1,
    foodEaten = 0,
    elapsed = 0,
    newRecord = false,
    usedShield = false,
    gridWidth = settings.gridWidth,
    gridHeight = settings.gridHeight,
    allowSpecialFood = true,
    resultTitle = nil,
    resultSubtitle = nil,
    snakeBody = {}
}

local touchStartX, touchStartY = nil, nil

local function navigateTo(targetScreen, halfDuration)
    transition.start(function()
        screen = targetScreen
    end, halfDuration or 0.14)
end

local function initRunCommon(opts)
    saveData.stats.gamesPlayed = (saveData.stats.gamesPlayed or 0) + 1
    storage.save(saveData)

    transition.start(function()
        gameState.runKind            = opts.runKind or "classic"
        gameState.mode               = opts.mode or saveData.settings.mode
        gameState.hudModeLabel       = opts.hudModeLabel
        gameState.campaignLevelIndex = opts.campaignLevelIndex
        gameState.score              = 0
        gameState.level              = 1
        gameState.foodEaten          = 0
        gameState.elapsed            = 0
        gameState.newRecord          = false
        gameState.usedShield         = false
        gameState.gridWidth          = opts.gridWidth or settings.gridWidth
        gameState.gridHeight         = opts.gridHeight or settings.gridHeight
        gameState.allowSpecialFood   = (opts.allowSpecialFood ~= false)
        gameState.resultTitle        = nil
        gameState.resultSubtitle     = nil

        activeCampaignLevel = opts.campaignLevel
        activeChallenge     = opts.challenge
        activeDaily         = opts.dailyCfg
        activeThemeOverride = opts.themeOverride
        activeModeCfg       = opts.modeCfg or settings.modes[gameState.mode]

        local startX = math.min(6, math.max(4, math.floor(gameState.gridWidth / 3)))
        local startY = math.floor(gameState.gridHeight / 2)
        playerSnake = Snake.new({
            id = "player",
            startX = startX,
            startY = startY,
            startLength = 3,
            dir = { x = 1, y = 0 },
            gridWidth = gameState.gridWidth,
            gridHeight = gameState.gridHeight
        })

        obstacles.reset()
        particles.reset()
        food.reset(playerSnake.body, obstacles.list, nil, gameState.gridWidth, gameState.gridHeight)

        if opts.fixedObstacleCount then
            if opts.fixedObstacleCount > 0 then
                obstacles.generateForLevel(1, nil, playerSnake.body, food.items, playerSnake.dir, opts.fixedObstacleCount, gameState.gridWidth, gameState.gridHeight)
            end
        else
            obstacles.generateForLevel(1, settings.modes[gameState.mode], playerSnake.body, food.items, playerSnake.dir, nil, gameState.gridWidth, gameState.gridHeight)
        end

        if opts.bossConfig then
            local bCfg = {}
            for k, v in pairs(opts.bossConfig) do bCfg[k] = v end
            bCfg.gridWidth  = gameState.gridWidth
            bCfg.gridHeight = gameState.gridHeight
            activeBoss = Boss.new(bCfg)
        else
            activeBoss = nil
        end

        gameState.snakeBody = playerSnake.body
        screen = "playing"
    end, 0.14)
end

-- Classic 4-mode launcher (100% backward-compatible with Phases 1–3)
local function startNewGame(modeOverride)
    if modeOverride then
        saveData.settings.mode = modeOverride
    end
    initRunCommon({
        runKind = "classic",
        mode = saveData.settings.mode,
        hudModeLabel = nil,
        allowSpecialFood = true
    })
end

local function startCampaignLevel(index)
    local lvl = campaign.getLevel(index)
    if not lvl or not campaign.isUnlocked(saveData, index) then return end
    selectedCampaignIndex = index
    initRunCommon({
        runKind = "campaign",
        mode = saveData.settings.mode,
        hudModeLabel = "WORLD " .. lvl.index,
        campaignLevelIndex = lvl.index,
        campaignLevel = lvl,
        themeOverride = lvl.theme,
        fixedObstacleCount = lvl.obstacleCount or 0,
        allowSpecialFood = (lvl.allowSpecialFood ~= false),
        bossConfig = lvl.boss,
        modeCfg = { baseSpeed = lvl.baseSpeed, minSpeed = lvl.minSpeed, speedStep = 0.004 }
    })
end

local function startChallenge(chId)
    local ch = challenges.getById(chId)
    if not ch then return end
    initRunCommon({
        runKind = "challenge",
        mode = saveData.settings.mode,
        hudModeLabel = "CHALLENGE",
        challenge = ch,
        themeOverride = ch.theme,
        gridWidth = ch.gridWidth or settings.gridWidth,
        gridHeight = ch.gridHeight or settings.gridHeight,
        fixedObstacleCount = ch.obstacleCount or 0,
        allowSpecialFood = (ch.allowSpecialFood ~= false),
        modeCfg = {
            baseSpeed = ch.baseSpeed,
            minSpeed = ch.minSpeed,
            speedStep = (ch.id == "survival") and 0.010 or 0.004
        }
    })
end

local function startDailyChallenge()
    todayDaily = daily.generateForDate(daily.getTodayDate())
    initRunCommon({
        runKind = "daily",
        mode = saveData.settings.mode,
        hudModeLabel = "DAILY",
        dailyCfg = todayDaily,
        themeOverride = todayDaily.theme,
        fixedObstacleCount = todayDaily.obstacleCount or 0,
        allowSpecialFood = (todayDaily.allowSpecialFood ~= false),
        modeCfg = { baseSpeed = todayDaily.baseSpeed, minSpeed = todayDaily.minSpeed, speedStep = 0.004 }
    })
end

local function restartCurrentRun()
    if gameState.runKind == "campaign" and activeCampaignLevel then
        startCampaignLevel(activeCampaignLevel.index)
    elseif gameState.runKind == "challenge" and activeChallenge then
        startChallenge(activeChallenge.id)
    elseif gameState.runKind == "daily" then
        startDailyChallenge()
    else
        startNewGame()
    end
end

local function finishGame(isVictory)
    if screen == "victory" or screen == "gameover" then return end

    -- Record Phase 4 progression & achievements cleanly by runKind
    if gameState.runKind == "campaign" and activeCampaignLevel then
        if isVictory then
            campaign.recordVictory(saveData, activeCampaignLevel.index, gameState.score)
            achievements.unlock(saveData, "campaign_pioneer", audio, storage)
            local allDone = true
            for i = 1, #campaign.levels do
                if not campaign.isCompleted(saveData, i) then allDone = false break end
            end
            if allDone then
                achievements.unlock(saveData, "campaign_victor", audio, storage)
            end
            gameState.resultTitle = activeCampaignLevel.boss and "BOSS DEFEATED!" or "WORLD CLEARED!"
            if activeCampaignLevel.index < #campaign.levels then
                gameState.resultSubtitle = "Unlocked " .. campaign.levels[activeCampaignLevel.index + 1].name .. "!"
            else
                gameState.resultSubtitle = "You conquered all 5 worlds of SNAKEVERSE!"
            end
        else
            gameState.resultTitle = gameState.resultTitle or "MISSION FAILED"
            gameState.resultSubtitle = gameState.resultSubtitle or activeCampaignLevel.objectiveText
        end
    elseif gameState.runKind == "challenge" and activeChallenge then
        challenges.recordResult(saveData, activeChallenge.id, gameState.score, isVictory)
        if isVictory then
            achievements.unlock(saveData, "challenger", audio, storage)
            gameState.resultTitle = "CHALLENGE CLEARED!"
            gameState.resultSubtitle = activeChallenge.name .. " completed — score recorded."
        else
            gameState.resultTitle = "CHALLENGE FAILED"
            gameState.resultSubtitle = activeChallenge.rulesText
        end
    elseif gameState.runKind == "daily" and activeDaily then
        daily.recordAttempt(saveData, activeDaily.date, gameState.score, isVictory)
        if isVictory then
            achievements.unlock(saveData, "daily_champion", audio, storage)
            gameState.resultTitle = "DAILY CLEARED!"
            gameState.resultSubtitle = activeDaily.date .. "  |  " .. activeDaily.name
        else
            gameState.resultTitle = "DAILY FAILED"
            gameState.resultSubtitle = activeDaily.rulesText
        end
    end

    screen = isVictory and "victory" or "gameover"
    storage.save(saveData)

    local head = (playerSnake and playerSnake:getHead()) or { x = 10, y = 8 }
    if isVictory then
        audio.play("highScore")
        particles.createFoodParticles(head.x, head.y, { 1.0, 0.84, 0.0 }, 34, saveData.settings.animIntensity)
    else
        audio.play("gameOver")
        ui.triggerScreenShake(9, saveData.settings.animIntensity)
        particles.createFoodParticles(head.x, head.y, { 1.0, 0.23, 0.36 }, 28, saveData.settings.animIntensity)
    end
end

local function handleFoodEaten(f)
    gameState.foodEaten = gameState.foodEaten + 1
    saveData.stats.totalFood = (saveData.stats.totalFood or 0) + 1
    local mult = playerSnake.abilities.speedBoost > 0 and 2 or 1
    local pts = 10

    if f.type == "normal" then
        pts = (10 + (gameState.level - 1) * 2) * mult
        playerSnake.growPending = playerSnake.growPending + 1
        audio.play("eat")
        particles.createFoodParticles(f.x, f.y, { 1.0, 0.23, 0.36 }, 16, saveData.settings.animIntensity)
        particles.addFloatText(f.x, f.y, "+" .. pts, { 0.0, 1.0, 0.53 })
        ui.triggerScreenShake(2.2, saveData.settings.animIntensity)
        local ok = food.spawn("normal", playerSnake.body, obstacles.list, gameState.elapsed, nil, gameState.gridWidth, gameState.gridHeight)
        if not ok then
            finishGame(true)
            return
        end
    elseif f.type == "golden" then
        pts = 50 * mult
        playerSnake.growPending = playerSnake.growPending + 2
        saveData.goldenCollected = (saveData.goldenCollected or 0) + 1
        audio.play("golden")
        particles.createFoodParticles(f.x, f.y, { 1.0, 0.84, 0.0 }, 28, saveData.settings.animIntensity)
        particles.addFloatText(f.x, f.y, "+" .. pts .. " GOLDEN!", { 1.0, 0.84, 0.0 })
        ui.triggerScreenShake(4, saveData.settings.animIntensity)
        achievements.unlock(saveData, "golden_hunter", audio, storage)
    elseif f.type == "speed" then
        pts = 20 * mult
        playerSnake.growPending = playerSnake.growPending + 1
        playerSnake.abilities.speedBoost = 6.5
        playerSnake.abilities.slowFood = 0
        audio.play("powerup")
        particles.createFoodParticles(f.x, f.y, { 0.0, 0.90, 1.0 }, 22, saveData.settings.animIntensity)
        particles.addFloatText(f.x, f.y, "TURBO 2x!", { 0.0, 0.90, 1.0 })
        ui.triggerScreenShake(3, saveData.settings.animIntensity)
    elseif f.type == "slow" then
        pts = 15 * mult
        playerSnake.growPending = playerSnake.growPending + 1
        playerSnake.abilities.slowFood = 7.0
        playerSnake.abilities.speedBoost = 0
        audio.play("powerup")
        particles.createFoodParticles(f.x, f.y, { 0.48, 0.64, 1.0 }, 20, saveData.settings.animIntensity)
        particles.addFloatText(f.x, f.y, "CHILL SPEED", { 0.48, 0.64, 1.0 })
    elseif f.type == "mystery" then
        pts = 25 * mult
        audio.play("powerup")
        particles.createFoodParticles(f.x, f.y, { 0.71, 0.30, 1.0 }, 24, saveData.settings.animIntensity)
        local roll = love.math.random()
        if roll < 0.28 then
            playerSnake.abilities.shield = true
            particles.addFloatText(f.x, f.y, "SHIELD ON!", { 0.0, 0.90, 1.0 })
        elseif roll < 0.56 then
            playerSnake.abilities.magnet = 8.5
            particles.addFloatText(f.x, f.y, "MAGNET 8s!", { 1.0, 0.55, 0.14 })
        elseif roll < 0.80 then
            playerSnake.abilities.slowMo = 7.0
            particles.addFloatText(f.x, f.y, "SLOW-MO 7s!", { 0.71, 0.30, 1.0 })
        else
            pts = pts + 45
            particles.addFloatText(f.x, f.y, "+" .. pts .. " JACKPOT!", { 1.0, 0.84, 0.0 })
        end
        ui.triggerScreenShake(3.5, saveData.settings.animIntensity)
    end

    gameState.score = gameState.score + pts
    saveData.totalPoints = (saveData.totalPoints or 0) + pts
    ui.scorePop = 1.0

    -- Boss takes 1 damage whenever food is collected during a Boss Encounter
    if activeBoss and not activeBoss.defeated then
        local phaseUp = activeBoss:takeDamage(1)
        if activeBoss.defeated then
            achievements.unlock(saveData, "boss_slayer", audio, storage)
            particles.addFloatText(f.x, math.max(1, f.y - 1), activeBoss.name .. " DEFEATED!", { 1.0, 0.84, 0.0 })
            finishGame(true)
            return
        elseif phaseUp then
            audio.play("levelUp")
            ui.triggerScreenShake(6, saveData.settings.animIntensity)
            particles.addFloatText(f.x, math.max(1, f.y - 1), "BOSS PHASE " .. activeBoss.phase .. "!", { 1.0, 0.35, 0.45 })
        else
            particles.addFloatText(f.x, math.max(1, f.y - 1), "BOSS -1 HP", { 1.0, 0.65, 0.20 })
        end
    end

    -- Classic-mode best score tracking (isolated from Phase 4 modes)
    if gameState.runKind == "classic" then
        local bm = saveData.stats.bestByMode
        if gameState.score > (bm[gameState.mode] or 0) then
            bm[gameState.mode] = gameState.score
        end
    end

    if gameState.score > saveData.bestScore then
        if not gameState.newRecord and saveData.bestScore > 0 then
            audio.play("highScore")
            achievements.pushToast("NEW RECORD!", "Best Score: " .. gameState.score, "You beat your personal best!")
        end
        saveData.bestScore = gameState.score
        gameState.newRecord = true
    end

    -- Classic level-up progression (only in Classic mode so Campaign/Challenge/Daily keep exact board rules)
    if gameState.runKind == "classic" then
        local nextLevel = 1 + math.floor(gameState.foodEaten / 5)
        if nextLevel > gameState.level then
            gameState.level = nextLevel
            if gameState.level > (saveData.highestLevel or 1) then
                saveData.highestLevel = gameState.level
            end
            audio.play("levelUp")
            local head = playerSnake:getHead()
            particles.addFloatText(head.x, math.max(1, head.y - 1), "LEVEL " .. gameState.level .. "!", { 0.0, 0.90, 1.0 })
            obstacles.generateForLevel(gameState.level, settings.modes[gameState.mode], playerSnake.body, food.items, playerSnake.dir)

            if gameState.level >= settings.modes[gameState.mode].victoryLevel then
                finishGame(true)
                return
            end
        end
    end

    storage.save(saveData)
end

local function toggleFullscreen()
    saveData.settings.fullscreen = not saveData.settings.fullscreen
    display.applySettings(saveData.settings)
    storage.save(saveData)
end

local function handleButtonAction(id)
    if not id then return end

    if playerSnake and screen == "playing" then
        if id == "dpad_up" then playerSnake:queueDirection(0, -1) return
        elseif id == "dpad_down" then playerSnake:queueDirection(0, 1) return
        elseif id == "dpad_left" then playerSnake:queueDirection(-1, 0) return
        elseif id == "dpad_right" then playerSnake:queueDirection(1, 0) return end
    end

    audio.play("click")

    if id == "menu_play" then
        startNewGame()
    elseif id == "res_again" or id == "hud_restart" or id == "pause_restart" then
        restartCurrentRun()
    elseif id == "res_next_campaign" and activeCampaignLevel then
        selectedCampaignIndex = math.min(#campaign.levels, activeCampaignLevel.index + 1)
        navigateTo("campaign_detail")
    elseif id == "res_endless" then
        startNewGame("endless")
    elseif id == "menu_modes" then
        navigateTo("modes")
    elseif id == "menu_campaign" then
        navigateTo("campaign")
    elseif id == "menu_challenges" then
        navigateTo("challenges")
    elseif id == "menu_daily" then
        todayDaily = daily.generateForDate(daily.getTodayDate())
        navigateTo("daily")
    elseif id:sub(1, 12) == "launch_mode_" then
        startNewGame(id:sub(13))
    elseif id:sub(1, 12) == "camp_select_" then
        local idx = tonumber(id:sub(13))
        if idx and campaign.isUnlocked(saveData, idx) then
            selectedCampaignIndex = idx
            navigateTo("campaign_detail")
        end
    elseif id:sub(1, 12) == "camp_launch_" then
        local idx = tonumber(id:sub(13))
        if idx then startCampaignLevel(idx) end
    elseif id == "camp_back" then
        navigateTo("campaign")
    elseif id:sub(1, 12) == "chal_launch_" then
        startChallenge(id:sub(13))
    elseif id == "daily_launch" then
        startDailyChallenge()
    elseif id == "menu_skins" then
        navigateTo("skins")
    elseif id == "menu_stats" then
        navigateTo("stats")
    elseif id == "menu_howto" then
        navigateTo("howto")
    elseif id == "menu_achievements" then
        navigateTo("achievements")
    elseif id == "menu_credits" then
        navigateTo("credits")
    elseif id == "menu_settings" then
        settingsReturn = "menu"
        ui.confirmReset = false
        navigateTo("settings")
    elseif id == "pause_settings" then
        settingsReturn = "paused"
        ui.confirmReset = false
        navigateTo("settings")
    elseif id == "menu_exit" then
        love.event.quit()
    elseif id == "close_modal" then
        navigateTo((screen == "settings") and settingsReturn or "menu")
    elseif id == "hud_pause" then
        screen = "paused"
    elseif id == "pause_resume" then
        screen = "playing"
    elseif id == "hud_mute" then
        audio.toggleMute()
    elseif id == "hud_menu" or id == "pause_menu" or id == "res_menu" then
        activeThemeOverride = nil
        activeBoss = nil
        navigateTo("menu")
    elseif id:sub(1, 5) == "skin_" then
        local skinId = id:sub(6)
        for _, sk in ipairs(skins.list) do
            if sk.id == skinId and sk.isUnlocked(saveData) then
                saveData.selectedSkin = skinId
                storage.save(saveData)
                break
            end
        end
    elseif id == "set_fullscreen" then
        toggleFullscreen()
    elseif id == "set_resolution" then
        local idx = (saveData.settings.resolutionIndex or 1)
        saveData.settings.resolutionIndex = (idx % #display.resolutions) + 1
        saveData.settings.fullscreen = false
        display.applySettings(saveData.settings)
        storage.save(saveData)
    elseif id == "set_music" then
        saveData.settings.musicOn = not saveData.settings.musicOn
        audio.applySettings()
        storage.save(saveData)
    elseif id == "set_sfx" then
        saveData.settings.sfxOn = not saveData.settings.sfxOn
        storage.save(saveData)
    elseif id == "set_mvol" then
        saveData.settings.musicVol = (saveData.settings.musicVol >= 0.95) and 0.2 or (math.floor((saveData.settings.musicVol + 0.2) * 10 + 0.5) / 10)
        audio.applySettings()
        storage.save(saveData)
    elseif id == "set_svol" then
        saveData.settings.sfxVol = (saveData.settings.sfxVol >= 0.95) and 0.25 or (math.floor((saveData.settings.sfxVol + 0.25) * 100 + 0.5) / 100)
        storage.save(saveData)
    elseif id == "set_anim" then
        local nextAnim = { low = "medium", medium = "high", high = "low" }
        saveData.settings.animIntensity = nextAnim[saveData.settings.animIntensity] or "high"
        storage.save(saveData)
    elseif id == "set_theme" then
        local idx = 1
        for i, t in ipairs(settings.themeOrder) do
            if t == saveData.settings.theme then idx = i break end
        end
        saveData.settings.theme = settings.themeOrder[(idx % #settings.themeOrder) + 1]
        storage.save(saveData)
    elseif id == "set_dpad" then
        saveData.settings.showDpad = not saveData.settings.showDpad
        storage.save(saveData)
    elseif id == "set_reset_ask" then
        ui.confirmReset = true
    elseif id == "set_reset_no" then
        ui.confirmReset = false
    elseif id == "set_reset_yes" then
        saveData = storage.reset()
        audio.saveRef = saveData
        audio.applySettings()
        display.applySettings(saveData.settings)
        ui.confirmReset = false
        achievements.pushToast("DATA RESET", "Progress Cleared", "Fresh arcade profile ready.")
    end
end

local function checkBossHazardHit()
    if not activeBoss or activeBoss.defeated or not playerSnake then return false end
    local head = playerSnake:getHead()
    if not head then return false end
    if activeBoss:isHazardAt(head.x, head.y) and playerSnake.abilities.invuln <= 0 then
        if playerSnake.abilities.shield then
            playerSnake.abilities.shield = false
            playerSnake.abilities.invuln = 1.6
            gameState.usedShield = true
            audio.play("shield")
            ui.triggerScreenShake(7, saveData.settings.animIntensity)
            particles.createFoodParticles(head.x, head.y, { 0.0, 0.90, 1.0 }, 24, saveData.settings.animIntensity)
            particles.addFloatText(head.x, head.y, "SHIELD SAVED!", { 0.0, 0.90, 1.0 })
            achievements.unlock(saveData, "shield_bearer", audio, storage)
            return false
        else
            gameState.resultTitle = "BOSS DEFEATED YOU"
            gameState.resultSubtitle = "Dodge the glowing warning telegraph zones before beams activate!"
            finishGame(false)
            return true
        end
    end
    return false
end

local function evaluatePhase4Objectives()
    if screen ~= "playing" then return end
    if gameState.runKind == "campaign" and activeCampaignLevel then
        local st = campaign.evaluate(activeCampaignLevel, gameState, activeBoss)
        if st == "completed" then
            finishGame(true)
        elseif st == "failed" then
            gameState.resultTitle = "MISSION FAILED"
            gameState.resultSubtitle = "Rule broken: Shield is forbidden in " .. activeCampaignLevel.name .. "."
            finishGame(false)
        end
    elseif gameState.runKind == "challenge" and activeChallenge then
        local st = challenges.evaluate(activeChallenge, gameState)
        if st == "completed" then
            finishGame(true)
        elseif st == "failed" then
            finishGame(false)
        end
    elseif gameState.runKind == "daily" and activeDaily then
        local st = daily.evaluate(activeDaily, gameState)
        if st == "completed" then
            finishGame(true)
        elseif st == "failed" then
            finishGame(false)
        end
    end
end

function love.load(args)
    if args then
        for _, arg in ipairs(args) do
            if arg == "--test" then
                local p2 = require("tests.phase2_tests").runAll()
                local p3 = require("tests.phase3_tests").runAll()
                local p4 = require("tests.phase4_tests").runAll()
                love.event.quit((p2 and p3 and p4) and 0 or 1)
                return
            end
        end
    end

    saveData = storage.load()
    todayDaily = daily.generateForDate(daily.getTodayDate())
    display.applySettings(saveData.settings)
    ui.initFonts()
    audio.init(saveData)
    background.generateBackgroundStars()
    splashTime = 0
    screen = "splash"
end

function love.resize(w, h)
    display.updateViewport(w, h)
end

function love.update(dt)
    dt = math.min(dt, 0.05)
    animTime = animTime + dt

    transition.update(dt)
    background.update(dt)
    particles.update(dt)

    local mx, my = display.toVirtual(love.mouse.getPosition())
    ui.update(dt, mx, my)
    achievements.update(dt)

    if screen == "splash" then
        splashTime = splashTime + dt
        if splashTime >= SPLASH_DURATION and not transition.active then
            navigateTo("menu", 0.22)
        end
        return
    end

    if screen ~= "playing" or not playerSnake or transition.active then return end

    gameState.elapsed = gameState.elapsed + dt
    playerSnake:updateTimers(dt)

    if activeBoss and not activeBoss.defeated then
        activeBoss:update(dt)
        if checkBossHazardHit() then return end
    end

    local foodOk = food.update(dt, gameState.elapsed, playerSnake.body, obstacles.list, nil, {
        gridWidth = gameState.gridWidth,
        gridHeight = gameState.gridHeight,
        allowSpecialFood = gameState.allowSpecialFood
    })
    if not foodOk then
        finishGame(true)
        return
    end

    local speedLevel = (gameState.runKind == "challenge" and activeChallenge and activeChallenge.id == "survival")
        and (1 + math.floor(gameState.elapsed / 10))
        or gameState.level

    local stepDur = playerSnake:getCurrentStepDuration(activeModeCfg or settings.modes[gameState.mode], speedLevel)
    playerSnake.moveTimer = playerSnake.moveTimer + dt
    while playerSnake.moveTimer >= stepDur and screen == "playing" do
        playerSnake.moveTimer = playerSnake.moveTimer - stepDur
        local res = playerSnake:step(food.items, obstacles.list)
        if res.died then
            finishGame(false)
            return
        end
        if res.shieldSaved then
            gameState.usedShield = true
            audio.play("shield")
            ui.triggerScreenShake(7, saveData.settings.animIntensity)
            local h = playerSnake:getHead()
            particles.createFoodParticles(h.x, h.y, { 0.0, 0.90, 1.0 }, 24, saveData.settings.animIntensity)
            particles.addFloatText(h.x, h.y, "SHIELD SAVED!", { 0.0, 0.90, 1.0 })
            achievements.unlock(saveData, "shield_bearer", audio, storage)
        end
        if res.eatenFood then
            handleFoodEaten(res.eatenFood)
        end
        if screen ~= "playing" then return end
        if checkBossHazardHit() then return end

        gameState.snakeBody = playerSnake.body
        achievements.check(saveData, gameState, audio, storage)
        evaluatePhase4Objectives()
    end

    evaluatePhase4Objectives()
end

function love.keypressed(key)
    if key == "f11" then
        toggleFullscreen()
        return
    end

    if screen == "splash" then
        if not transition.active then
            navigateTo("menu", 0.14)
        end
        return
    end

    if screen == "playing" then
        if key == "p" or key == "space" or key == "escape" then
            audio.play("click")
            screen = "paused"
        elseif key == "r" then
            audio.play("click")
            restartCurrentRun()
        elseif key == "m" then
            audio.toggleMute()
        elseif playerSnake then
            if key == "up" or key == "w" then playerSnake:queueDirection(0, -1)
            elseif key == "down" or key == "s" then playerSnake:queueDirection(0, 1)
            elseif key == "left" or key == "a" then playerSnake:queueDirection(-1, 0)
            elseif key == "right" or key == "d" then playerSnake:queueDirection(1, 0) end
        end
        return
    end

    -- Unified keyboard navigation across all menus and overlays
    if key == "up" or key == "w" or key == "left" or key == "a" then
        ui.moveFocus(-1)
        audio.play("click")
    elseif key == "down" or key == "s" or key == "right" or key == "d" or key == "tab" then
        ui.moveFocus(1)
        audio.play("click")
    elseif key == "return" or key == "space" then
        handleButtonAction(ui.getFocusedId())
    elseif key == "r" and (screen == "paused" or screen == "gameover" or screen == "victory") then
        audio.play("click")
        restartCurrentRun()
    elseif key == "escape" then
        audio.play("click")
        if screen == "paused" then
            screen = "playing"
        elseif screen == "settings" then
            navigateTo(settingsReturn)
        elseif screen == "campaign_detail" then
            navigateTo("campaign")
        elseif screen ~= "menu" then
            activeThemeOverride = nil
            navigateTo("menu")
        end
    end
end

function love.mousepressed(x, y, button)
    if button ~= 1 then return end
    if screen == "splash" then
        if not transition.active then navigateTo("menu", 0.14) end
        return
    end
    local vx, vy = display.toVirtual(x, y)
    handleButtonAction(ui.hitTest(vx, vy))
end

function love.touchpressed(_, x, y)
    if screen == "splash" then
        if not transition.active then navigateTo("menu", 0.14) end
        return
    end
    local vx, vy = display.toVirtual(x, y)
    local hit = ui.hitTest(vx, vy)
    if hit then
        handleButtonAction(hit)
        touchStartX, touchStartY = nil, nil
    else
        touchStartX, touchStartY = x, y
    end
end

function love.touchmoved(_, x, y)
    if not touchStartX or screen ~= "playing" or not playerSnake then return end
    local dx = x - touchStartX
    local dy = y - touchStartY
    if math.abs(dx) > 24 or math.abs(dy) > 24 then
        if math.abs(dx) > math.abs(dy) then
            playerSnake:queueDirection(dx > 0 and 1 or -1, 0)
        else
            playerSnake:queueDirection(0, dy > 0 and 1 or -1)
        end
        touchStartX, touchStartY = x, y
    end
end

function love.touchreleased()
    touchStartX, touchStartY = nil, nil
end

local function getActiveObjectiveText()
    if gameState.runKind == "campaign" and activeCampaignLevel then
        return campaign.getProgressText(activeCampaignLevel, gameState, activeBoss)
    elseif gameState.runKind == "challenge" and activeChallenge then
        return challenges.getProgressText(activeChallenge, gameState)
    elseif gameState.runKind == "daily" and activeDaily then
        local rem = math.max(0, math.ceil(activeDaily.timeLimit - gameState.elapsed))
        return string.format("DAILY (%s): Food %d/%d  |  %ds left", activeDaily.name, gameState.foodEaten, activeDaily.targetFood, rem)
    end
    return nil
end

function love.draw()
    love.graphics.clear(0.02, 0.03, 0.07, 1)
    love.graphics.push()
    love.graphics.translate(display.offsetX, display.offsetY)
    love.graphics.scale(display.scale, display.scale)
    love.graphics.translate(ui.screenShake.x, ui.screenShake.y)

    local themeKey = ((screen == "playing" or screen == "paused" or screen == "gameover" or screen == "victory") and activeThemeOverride) or saveData.settings.theme
    local theme = settings.themes[themeKey] or settings.themes.midnight
    background.draw(theme, saveData.settings.animIntensity)

    if (screen == "playing" or screen == "paused" or screen == "gameover" or screen == "victory") and playerSnake then
        background.drawBoard(theme, gameState.gridWidth, gameState.gridHeight)
        if activeBoss and not activeBoss.defeated then
            activeBoss:draw(animTime)
        end
        obstacles.draw()
        food.draw(animTime, gameState.elapsed, ui.fonts.smallBold)
        local speedLevel = (gameState.runKind == "challenge" and activeChallenge and activeChallenge.id == "survival")
            and (1 + math.floor(gameState.elapsed / 10))
            or gameState.level
        local stepDur = playerSnake:getCurrentStepDuration(activeModeCfg or settings.modes[gameState.mode], speedLevel)
        local interp = screen == "playing" and math.min(1, playerSnake.moveTimer / stepDur) or 1
        local activeSkin = skins.getById(saveData.selectedSkin, saveData)
        playerSnake:draw(activeSkin, animTime, interp, saveData.settings.animIntensity)
        particles.draw(ui.fonts.smallBold)
        ui.drawHUD(gameState, saveData, playerSnake, audio)
        local objText = getActiveObjectiveText()
        if objText then
            ui.drawObjectiveBanner(objText, activeBoss)
        end
    end

    if screen == "splash" then
        ui.drawSplash(splashTime, saveData)
    elseif screen == "menu" then
        ui.drawMainMenu(saveData, animTime)
    elseif screen == "modes" then
        ui.drawModes(saveData)
    elseif screen == "campaign" then
        ui.drawCampaignMap(saveData)
    elseif screen == "campaign_detail" then
        ui.drawCampaignDetail(selectedCampaignIndex, saveData)
    elseif screen == "challenges" then
        ui.drawChallenges(saveData)
    elseif screen == "daily" then
        ui.drawDaily(todayDaily or daily.generateForDate(daily.getTodayDate()), saveData)
    elseif screen == "stats" then
        ui.drawStats(saveData)
    elseif screen == "credits" then
        ui.drawCredits()
    elseif screen == "paused" then
        ui.drawPause()
    elseif screen == "gameover" then
        ui.drawResult(false, gameState, saveData)
    elseif screen == "victory" then
        ui.drawResult(true, gameState, saveData)
    elseif screen == "skins" then
        ui.drawSkins(saveData, animTime)
    elseif screen == "howto" then
        ui.drawHowTo()
    elseif screen == "achievements" then
        ui.drawAchievements(saveData)
    elseif screen == "settings" then
        ui.drawSettings(saveData)
    end

    achievements.draw(ui.fonts, settings.virtualWidth)
    transition.draw(settings.virtualWidth, settings.virtualHeight)
    love.graphics.pop()
end
