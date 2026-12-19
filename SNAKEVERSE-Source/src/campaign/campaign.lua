-- Campaign Mode (src/campaign/campaign.lua)
-- 5 progressively challenging themed worlds with configurable objectives and boss encounters.

local campaign = {}

campaign.levels = {
    {
        index = 1,
        id = "neon_city",
        name = "World 1: Neon City",
        subtitle = "Learn the flow of the grid",
        theme = "midnight",
        baseSpeed = 0.155,
        minSpeed = 0.115,
        obstacleCount = 0,
        allowSpecialFood = true,
        objectiveType = "food_count",
        targetFood = 8,
        objectiveText = "Collect 8 food items to unlock Cyber Forest."
    },
    {
        index = 2,
        id = "cyber_forest",
        name = "World 2: Cyber Forest",
        subtitle = "Weave through living neon barriers",
        theme = "cosmos",
        baseSpeed = 0.135,
        minSpeed = 0.095,
        obstacleCount = 8,
        allowSpecialFood = true,
        objectiveType = "food_count",
        targetFood = 10,
        objectiveText = "Navigate 8 obstacles and collect 10 food items."
    },
    {
        index = 3,
        id = "crystal_cavern",
        name = "World 3: Crystal Cavern",
        subtitle = "Boss Encounter — Prism Warden",
        theme = "cyber",
        baseSpeed = 0.132,
        minSpeed = 0.105,
        obstacleCount = 4,
        allowSpecialFood = true,
        objectiveType = "boss_defeat",
        objectiveText = "Collect energy orbs to strike Prism Warden (4 HP) while dodging telegraphed beams.",
        boss = {
            id = "prism_warden",
            name = "PRISM WARDEN",
            subtitle = "Guardian of the Crystal Cavern",
            maxHp = 4,
            patterns = { "row_sweep", "col_sweep", "cross_beam" }
        }
    },
    {
        index = 4,
        id = "digital_abyss",
        name = "World 4: Digital Abyss",
        subtitle = "Endurance under pressure",
        theme = "midnight",
        baseSpeed = 0.118,
        minSpeed = 0.082,
        obstacleCount = 12,
        allowSpecialFood = true,
        noShieldAllowed = true,
        objectiveType = "survive_and_food",
        targetTime = 45,
        targetFood = 8,
        objectiveText = "Survive 45s and collect 8 food items without using a Shield."
    },
    {
        index = 5,
        id = "final_arena",
        name = "World 5: Final Arena",
        subtitle = "Final Boss — Neon Overlord",
        theme = "cyber",
        baseSpeed = 0.114,
        minSpeed = 0.088,
        obstacleCount = 6,
        allowSpecialFood = true,
        objectiveType = "boss_defeat",
        objectiveText = "Defeat Neon Overlord (6 HP, 3 Phases) to conquer SNAKEVERSE Campaign!",
        boss = {
            id = "neon_overlord",
            name = "NEON OVERLORD",
            subtitle = "Sovereign of the Final Arena",
            maxHp = 6,
            patterns = { "row_sweep", "col_sweep", "cross_beam", "perimeter_pulse" }
        }
    }
}

function campaign.getLevel(index)
    return campaign.levels[index]
end

function campaign.isUnlocked(saveData, index)
    if index <= 1 then return true end
    local unlocked = (saveData.campaign and saveData.campaign.highestUnlocked) or 1
    return index <= unlocked
end

function campaign.isCompleted(saveData, index)
    return saveData.campaign and saveData.campaign.completed and saveData.campaign.completed[index] == true
end

-- Evaluate configurable level objective. Returns "in_progress" | "completed" | "failed"
function campaign.evaluate(level, runState, bossInstance)
    if level.noShieldAllowed and runState.usedShield then
        return "failed"
    end

    if level.objectiveType == "food_count" then
        if runState.foodEaten >= level.targetFood then
            return "completed"
        end
    elseif level.objectiveType == "survive_and_food" then
        if runState.elapsed >= level.targetTime and runState.foodEaten >= level.targetFood then
            return "completed"
        end
    elseif level.objectiveType == "boss_defeat" then
        if bossInstance and bossInstance.defeated then
            return "completed"
        end
    end

    return "in_progress"
end

-- Persist campaign victory, unlock next world, and keep best score per level
function campaign.recordVictory(saveData, levelIndex, score)
    saveData.campaign = saveData.campaign or { highestUnlocked = 1, completed = {}, bestScores = {} }
    saveData.campaign.completed = saveData.campaign.completed or {}
    saveData.campaign.bestScores = saveData.campaign.bestScores or {}

    saveData.campaign.completed[levelIndex] = true
    local prev = saveData.campaign.bestScores[levelIndex] or 0
    if score > prev then
        saveData.campaign.bestScores[levelIndex] = score
    end
    if levelIndex < #campaign.levels and saveData.campaign.highestUnlocked <= levelIndex then
        saveData.campaign.highestUnlocked = levelIndex + 1
    end
end

function campaign.getProgressText(level, runState, bossInstance)
    if level.objectiveType == "food_count" then
        return string.format("Objective: Food %d / %d", runState.foodEaten, level.targetFood)
    elseif level.objectiveType == "survive_and_food" then
        return string.format("Objective: %ds/%ds  |  Food %d/%d (No Shield)", math.floor(runState.elapsed), level.targetTime, runState.foodEaten, level.targetFood)
    elseif level.objectiveType == "boss_defeat" and bossInstance then
        return string.format("BOSS %s  |  HP %d/%d  |  Phase %d", bossInstance.name, bossInstance.hp, bossInstance.maxHp, bossInstance.phase)
    end
    return level.objectiveText
end

return campaign
