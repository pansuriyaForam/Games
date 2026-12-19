-- Offline Deterministic Daily Challenge Generator (src/daily/daily.lua)
-- Produces identical daily challenge configurations for any player on the same YYYY-MM-DD date
-- using a pure Lua deterministic PRNG (zero online dependencies).

local daily = {}

-- Deterministic string hash -> positive 31-bit integer seed
-- Splits 16777619 = 256 * 65536 + 403 to avoid IEEE 754 53-bit float overflow in Lua 5.1 / LuaJIT,
-- matching the exact BigInt result of the HTML5 Web Edition.
function daily.seedFromDate(dateStr)
    local h = 2166136261
    local mod = 2147483647
    for i = 1, #dateStr do
        local hi = (h * 65536) % mod
        h = (hi * 256 + h * 403 + string.byte(dateStr, i)) % mod
    end
    return math.max(1, h)
end

-- Simple, reproducible Linear Congruential Generator (LCG)
local function makeRng(seed)
    local state = seed % 2147483647
    if state <= 0 then state = 1 end
    return function(minVal, maxVal)
        state = (state * 48271) % 2147483647
        local r = state / 2147483647
        if minVal and maxVal then
            return minVal + math.floor(r * (maxVal - minVal + 1))
        end
        return r
    end
end

function daily.getTodayDate()
    return os.date("%Y-%m-%d")
end

local THEMES = { "midnight", "cyber", "cosmos" }
local ADJECTIVES = { "Neon", "Quantum", "Hyper", "Prism", "Cyber", "Void", "Solar" }
local NOUNS = { "Sprint", "Gauntlet", "Circuit", "Pulse", "Trial", "Matrix", "Vortex" }

-- Generate a deterministic Daily Challenge configuration for the supplied YYYY-MM-DD string
function daily.generateForDate(dateStr)
    dateStr = dateStr or daily.getTodayDate()
    local seed = daily.seedFromDate(dateStr)
    local rng = makeRng(seed)

    local adj = ADJECTIVES[rng(1, #ADJECTIVES)]
    local noun = NOUNS[rng(1, #NOUNS)]
    local theme = THEMES[rng(1, #THEMES)]
    local targetFood = rng(10, 16)
    local timeLimit = rng(65, 95)
    local obstacleCount = rng(6, 14)
    local allowSpecial = rng(1, 3) ~= 1 -- 2/3 chance special foods enabled
    local baseSpeed = 0.112 + (rng(0, 4) * 0.006)

    return {
        date = dateStr,
        seed = seed,
        name = adj .. " " .. noun,
        theme = theme,
        targetFood = targetFood,
        timeLimit = timeLimit,
        obstacleCount = obstacleCount,
        allowSpecialFood = allowSpecial,
        baseSpeed = baseSpeed,
        minSpeed = 0.080,
        rulesText = string.format(
            "Collect %d food within %ds across %d obstacles (%s).",
            targetFood, timeLimit, obstacleCount,
            allowSpecial and "Special Foods ON" or "Pure Mode — No Power-Ups"
        )
    }
end

-- Returns "in_progress" | "completed" | "failed"
function daily.evaluate(cfg, runState)
    if runState.foodEaten >= cfg.targetFood then
        return "completed"
    end
    if runState.elapsed >= cfg.timeLimit then
        return "failed"
    end
    return "in_progress"
end

-- Record attempt safely: never overwrites a higher score for the same date, and never double-counts completions
function daily.recordAttempt(saveData, dateStr, score, completed)
    saveData.daily = saveData.daily or { history = {}, totalCompleted = 0 }
    saveData.daily.history = saveData.daily.history or {}

    local entry = saveData.daily.history[dateStr]
    if not entry then
        entry = { completed = false, bestScore = 0, attempts = 0 }
        saveData.daily.history[dateStr] = entry
    end

    entry.attempts = (entry.attempts or 0) + 1
    if score > (entry.bestScore or 0) then
        entry.bestScore = score
    end
    if completed and not entry.completed then
        entry.completed = true
        saveData.daily.totalCompleted = (saveData.daily.totalCompleted or 0) + 1
    end
    return entry
end

function daily.getEntry(saveData, dateStr)
    if saveData.daily and saveData.daily.history and saveData.daily.history[dateStr] then
        return saveData.daily.history[dateStr]
    end
    return { completed = false, bestScore = 0, attempts = 0 }
end

return daily
