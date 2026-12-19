-- Automated Phase 4 Test Suite
-- Tests Campaign unlocking/objectives, Challenge rules, Boss patterns/phases/damage,
-- Daily deterministic seeds/dates/best-score protection, Save migration, and Classic mode isolation.

local settings   = require("settings")
local storage    = require("storage")
local campaign   = require("src.campaign.campaign")
local challenges = require("src.challenges.challenges")
local Boss       = require("src.boss.boss")
local daily      = require("src.daily.daily")
local Snake      = require("src.entities.snake")
local food       = require("src.world.food")

local M = {}

local function assertTrue(cond, msg)
    if not cond then error("ASSERTION FAILED: " .. tostring(msg), 2) end
end

local function assertEq(actual, expected, msg)
    if actual ~= expected then
        error(string.format("ASSERTION FAILED: %s (expected %s, got %s)", tostring(msg), tostring(expected), tostring(actual)), 2)
    end
end

function M.runAll()
    local passed, failed = 0, 0
    local function runTest(name, fn)
        local ok, err = pcall(fn)
        if ok then
            passed = passed + 1
            print("[PASS] " .. name)
        else
            failed = failed + 1
            print("[FAIL] " .. name .. " -> " .. tostring(err))
        end
    end

    -- 1. Campaign unlocking, progression, and replayability
    runTest("Campaign unlocks levels sequentially, tracks best scores, and supports replay", function()
        local save = storage.defaultData()
        assertEq(campaign.isUnlocked(save, 1), true, "Level 1 must start unlocked")
        assertEq(campaign.isUnlocked(save, 2), false, "Level 2 must start locked")

        campaign.recordVictory(save, 1, 180)
        assertEq(campaign.isCompleted(save, 1), true, "Level 1 should be marked completed")
        assertEq(campaign.isUnlocked(save, 2), true, "Clearing Level 1 must unlock Level 2")
        assertEq(save.campaign.bestScores[1], 180, "Best score for Level 1 should be 180")

        -- Replaying Level 1 with a lower score must NOT overwrite best score
        campaign.recordVictory(save, 1, 120)
        assertEq(save.campaign.bestScores[1], 180, "Lower replay score must not overwrite higher best")
    end)

    -- 2. Campaign objective completion and failure
    runTest("Campaign objectives evaluate food, survival, and no-shield failure correctly", function()
        local lvl1 = campaign.getLevel(1)
        assertEq(campaign.evaluate(lvl1, { foodEaten = 5, elapsed = 10 }), "in_progress", "Below target food is in_progress")
        assertEq(campaign.evaluate(lvl1, { foodEaten = 8, elapsed = 12 }), "completed", "Meeting target food completes level")

        local lvl4 = campaign.getLevel(4) -- Digital Abyss: survive 45s + 8 food, noShieldAllowed
        assertEq(campaign.evaluate(lvl4, { foodEaten = 8, elapsed = 30, usedShield = false }), "in_progress", "Must meet both time and food")
        assertEq(campaign.evaluate(lvl4, { foodEaten = 8, elapsed = 46, usedShield = false }), "completed", "Meeting both completes Level 4")
        assertEq(campaign.evaluate(lvl4, { foodEaten = 2, elapsed = 10, usedShield = true }), "failed", "Using shield in noShieldAllowed level must fail")
    end)

    -- 3. Challenge-specific rules & best-score protection
    runTest("Challenge rules evaluate independently and preserve higher best scores", function()
        local ta = challenges.getById("time_attack")
        assertEq(challenges.evaluate(ta, { elapsed = 59, foodEaten = 20 }), "in_progress", "Time Attack runs full 60s")
        assertEq(challenges.evaluate(ta, { elapsed = 60, foodEaten = 12 }), "completed", "Time Attack >=12 food completes")
        assertEq(challenges.evaluate(ta, { elapsed = 60, foodEaten = 7 }), "failed", "Time Attack <12 food fails")

        local np = challenges.getById("no_powerups")
        assertEq(np.allowSpecialFood, false, "No Power-Ups must disable special food")

        local save = storage.defaultData()
        challenges.recordResult(save, "time_attack", 340, true)
        challenges.recordResult(save, "time_attack", 210, false)
        assertEq(save.challenges.completed.time_attack, true, "Completion flag must persist")
        assertEq(save.challenges.bestScores.time_attack, 340, "Higher challenge score must be preserved")
    end)

    -- 4. Boss attack patterns, telegraph safety, and phase transitions
    runTest("Boss cycles idle -> telegraph (safe) -> active (lethal) and advances phases on damage", function()
        local boss = Boss.new({ maxHp = 6, telegraphDur = 1.0, activeDur = 1.0 })
        assertEq(boss.phase, 1, "Boss starts in Phase 1")
        assertEq(boss.state, "idle", "Boss starts idle")

        -- Advance past initial grace period into telegraph
        boss:update(2.0)
        assertEq(boss.state, "telegraph", "Boss should enter telegraph warning state")
        assertTrue(#boss.activeCells > 0, "Telegraph must populate planned attack cells")
        local sample = boss.activeCells[1]
        assertEq(boss:isHazardAt(sample.x, sample.y), false, "Telegraph cells must NOT be lethal yet")

        -- Advance into active firing state
        boss:update(1.1)
        assertEq(boss.state, "active", "Boss should transition from telegraph to active")
        assertEq(boss:isHazardAt(sample.x, sample.y), true, "Active attack cells must be lethal")

        -- Damage transitions Phase 1 -> 2 -> 3 -> defeated
        boss:takeDamage(2) -- 4/6 = 0.666 -> Phase 2
        assertEq(boss.phase, 2, "Boss must enter Phase 2 at <= 67% HP")
        boss:takeDamage(2) -- 2/6 = 0.333 -> Phase 3
        assertEq(boss.phase, 3, "Boss must enter Phase 3 at <= 34% HP")
        boss:takeDamage(2) -- 0/6 -> defeated
        assertEq(boss.defeated, true, "Boss must be defeated at 0 HP")
        assertEq(boss:isHazardAt(sample.x, sample.y), false, "Defeated boss must clear all hazards")
    end)

    -- 5. Daily challenge deterministic seed & date changes
    runTest("Daily challenge is deterministic for same date, varies by date, and prevents duplicate completion counts", function()
        local d1a = daily.generateForDate("2026-12-12")
        local d1b = daily.generateForDate("2026-12-12")
        local d2  = daily.generateForDate("2026-12-13")

        assertEq(d1a.seed, d1b.seed, "Same date must yield identical seed")
        assertEq(d1a.name, d1b.name, "Same date must yield identical name")
        assertEq(d1a.targetFood, d1b.targetFood, "Same date must yield identical targetFood")
        assertTrue(d1a.seed ~= d2.seed, "Different dates must yield different seeds")

        local save = storage.defaultData()
        daily.recordAttempt(save, "2026-12-12", 260, true)
        daily.recordAttempt(save, "2026-12-12", 190, true) -- replay with lower score
        local entry = daily.getEntry(save, "2026-12-12")
        assertEq(entry.bestScore, 260, "Daily best score must not be overwritten by lower attempt")
        assertEq(save.daily.totalCompleted, 1, "Repeated completions on same date must not double-count")
    end)

    -- 6. Save migration & Classic modes remain unaffected
    runTest("Old saves migrate cleanly to schemaVersion 4 and Classic modes remain intact", function()
        local oldSave = {
            bestScore = 510,
            totalPoints = 2000,
            selectedSkin = "cyber",
            achievements = { first_bite = true, golden_hunter = true },
            settings = { mode = "endless", fullscreen = true }
        }
        local migrated = storage.mergeDefaults(oldSave, storage.defaultData())
        assertEq(migrated.schemaVersion, 4, "Schema version must upgrade to 4")
        assertEq(migrated.bestScore, 510, "Existing bestScore preserved")
        assertEq(migrated.campaign.highestUnlocked, 1, "Campaign defaults added")
        assertTrue(type(migrated.challenges.bestScores) == "table", "Challenges table added")
        assertTrue(type(migrated.daily.history) == "table", "Daily history added")

        -- Verify classic 4 modes remain intact and Limited Space does not mutate global settings
        assertEq(#settings.modeOrder, 4, "All 4 classic modes must remain intact")
        local lsSnake = Snake.new({ gridWidth = 18, gridHeight = 12, startX = 5, startY = 6 })
        assertEq(lsSnake.gridWidth, 18, "Limited Space snake uses 18x12")
        assertEq(settings.gridWidth, 26, "Global classic gridWidth must remain untouched at 26")

        -- Verify No Power-Ups food.update spawns no special food
        food.items = { { x = 2, y = 2, type = "normal", born = 0 } }
        food.specialTimer = 0.01
        food.update(0.5, 1.0, lsSnake.body, {}, nil, { allowSpecialFood = false, gridWidth = 18, gridHeight = 12 })
        assertEq(#food.items, 1, "allowSpecialFood=false must not spawn special foods")
    end)

    print(string.format("\nSNAKEVERSE Phase 4 Tests Complete: %d passed, %d failed.", passed, failed))
    return failed == 0
end

if not (love and love.load) then
    local ok = M.runAll()
    if not ok then os.exit(1) end
end

return M
