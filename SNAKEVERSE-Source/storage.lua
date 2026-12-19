-- Persistent local storage via love.filesystem (backward compatible with v1/v2/v3 saves & highscore.txt)
local storage = {}

local SAVE_FILE = "snakeverse_save.lua"

function storage.defaultData()
    return {
        schemaVersion = 4,
        bestScore = 0,
        totalPoints = 0,
        goldenCollected = 0,
        highestLevel = 1,
        selectedSkin = "classic",
        achievements = {},
        stats = {
            gamesPlayed = 0,
            totalFood = 0,
            bestByMode = { easy = 0, normal = 0, hard = 0, endless = 0 }
        },
        campaign = {
            highestUnlocked = 1,
            completed = {},
            bestScores = {}
        },
        challenges = {
            completed = {},
            bestScores = {}
        },
        daily = {
            totalCompleted = 0,
            history = {}
        },
        settings = {
            mode = "normal",
            musicOn = true,
            sfxOn = true,
            musicVol = 0.45,
            sfxVol = 0.75,
            animIntensity = "high", -- low | medium | high
            theme = "midnight",
            showDpad = false,
            fullscreen = false,
            resolutionIndex = 1
        }
    }
end

local function serialize(val, indent)
    indent = indent or ""
    local t = type(val)
    if t == "number" or t == "boolean" then
        return tostring(val)
    elseif t == "string" then
        return string.format("%q", val)
    elseif t == "table" then
        local lines = { "{" }
        for k, v in pairs(val) do
            local keyStr = type(k) == "string" and string.format("[%q]", k) or ("[" .. tostring(k) .. "]")
            table.insert(lines, indent .. "  " .. keyStr .. " = " .. serialize(v, indent .. "  ") .. ",")
        end
        table.insert(lines, indent .. "}")
        return table.concat(lines, "\n")
    end
    return "nil"
end

function storage.mergeDefaults(target, defaults)
    for k, v in pairs(defaults) do
        if type(v) == "table" then
            if type(target[k]) ~= "table" then target[k] = {} end
            storage.mergeDefaults(target[k], v)
        elseif target[k] == nil then
            target[k] = v
        end
    end
    target.schemaVersion = defaults.schemaVersion
    return target
end

function storage.load()
    local defaults = storage.defaultData()
    if love and love.filesystem and love.filesystem.getInfo(SAVE_FILE) then
        local content = love.filesystem.read(SAVE_FILE)
        if content then
            local ok, chunk = pcall(load, content, SAVE_FILE, "t", {})
            if ok and type(chunk) == "function" then
                local runOk, parsed = pcall(chunk)
                if runOk and type(parsed) == "table" then
                    return storage.mergeDefaults(parsed, defaults)
                end
            end
        end
    end

    if love and love.filesystem and love.filesystem.getInfo("highscore.txt") then
        local legacy = tonumber(love.filesystem.read("highscore.txt"))
        if legacy and legacy > defaults.bestScore then
            defaults.bestScore = legacy
        end
    end
    return defaults
end

function storage.save(data)
    if not (love and love.filesystem) then return end
    local payload = "return " .. serialize(data) .. "\n"
    love.filesystem.write(SAVE_FILE, payload)
    love.filesystem.write("highscore.txt", tostring(data.bestScore or 0))
end

function storage.reset()
    local fresh = storage.defaultData()
    storage.save(fresh)
    return fresh
end

return storage
