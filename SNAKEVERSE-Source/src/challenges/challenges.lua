-- Challenge Mode (src/challenges/challenges.lua)
-- 5 self-contained, rule-isolated gameplay scenarios that never affect Easy/Normal/Hard/Endless.

local challenges = {}

challenges.list = {
    {
        id = "time_attack",
        name = "Time Attack",
        tagline = "60-second feeding frenzy",
        rulesText = "Eat at least 12 food items within 60 seconds to clear. Higher scores set your record!",
        theme = "midnight",
        baseSpeed = 0.125,
        minSpeed = 0.090,
        obstacleCount = 4,
        allowSpecialFood = true,
        timeLimit = 60,
        targetFood = 12,
        ruleType = "time_attack"
    },
    {
        id = "survival",
        name = "Endurance Survival",
        tagline = "Outlast accelerating speed",
        rulesText = "Survive for 60 seconds as speed climbs steadily across an 8-obstacle arena.",
        theme = "cyber",
        baseSpeed = 0.130,
        minSpeed = 0.068,
        obstacleCount = 8,
        allowSpecialFood = true,
        targetTime = 60,
        ruleType = "survival"
    },
    {
        id = "limited_space",
        name = "Limited Space",
        tagline = "Compact 18x12 claustrophobic grid",
        rulesText = "Play inside a tight 18x12 arena (no outer escape) and collect 12 food items.",
        theme = "cosmos",
        baseSpeed = 0.138,
        minSpeed = 0.095,
        gridWidth = 18,
        gridHeight = 12,
        obstacleCount = 3,
        allowSpecialFood = true,
        targetFood = 12,
        ruleType = "food_target"
    },
    {
        id = "obstacle_rush",
        name = "Obstacle Rush",
        tagline = "18-obstacle neon labyrinth",
        rulesText = "Navigate a dense, BFS-verified 18-obstacle board and collect 10 food items.",
        theme = "cyber",
        baseSpeed = 0.126,
        minSpeed = 0.092,
        obstacleCount = 18,
        allowSpecialFood = true,
        targetFood = 10,
        ruleType = "food_target"
    },
    {
        id = "no_powerups",
        name = "Pure Arcade (No Power-Ups)",
        tagline = "Classic skill only — zero abilities",
        rulesText = "No special foods, shields, or slow-mo. Collect 15 normal food items at brisk speed.",
        theme = "midnight",
        baseSpeed = 0.108,
        minSpeed = 0.082,
        obstacleCount = 6,
        allowSpecialFood = false,
        targetFood = 15,
        ruleType = "food_target"
    }
}

function challenges.getById(id)
    for _, ch in ipairs(challenges.list) do
        if ch.id == id then return ch end
    end
    return nil
end

-- Returns "in_progress" | "completed" | "failed"
function challenges.evaluate(ch, runState)
    if ch.ruleType == "time_attack" then
        if runState.elapsed >= ch.timeLimit then
            return (runState.foodEaten >= ch.targetFood) and "completed" or "failed"
        end
    elseif ch.ruleType == "survival" then
        if runState.elapsed >= ch.targetTime then
            return "completed"
        end
    elseif ch.ruleType == "food_target" then
        if runState.foodEaten >= ch.targetFood then
            return "completed"
        end
    end
    return "in_progress"
end

-- Persist challenge completion and best score (never overwrites a higher score)
function challenges.recordResult(saveData, chId, score, completed)
    saveData.challenges = saveData.challenges or { completed = {}, bestScores = {} }
    saveData.challenges.completed = saveData.challenges.completed or {}
    saveData.challenges.bestScores = saveData.challenges.bestScores or {}

    if completed then
        saveData.challenges.completed[chId] = true
    end
    local prev = saveData.challenges.bestScores[chId] or 0
    if score > prev then
        saveData.challenges.bestScores[chId] = score
    end
end

function challenges.getProgressText(ch, runState)
    if ch.ruleType == "time_attack" then
        local rem = math.max(0, math.ceil(ch.timeLimit - runState.elapsed))
        return string.format("TIME ATTACK: %ds left  |  Food %d / %d", rem, runState.foodEaten, ch.targetFood)
    elseif ch.ruleType == "survival" then
        return string.format("SURVIVAL: %ds / %ds", math.floor(runState.elapsed), ch.targetTime)
    else
        return string.format("%s: Food %d / %d", string.upper(ch.name), runState.foodEaten, ch.targetFood)
    end
end

return challenges
