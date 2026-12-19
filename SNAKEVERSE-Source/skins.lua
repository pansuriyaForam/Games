local utils = require("src.core.utils")

local skins = {}

skins.list = {
    {
        id = "classic",
        name = "Classic Green",
        reqText = "Unlocked by default",
        c1 = { 0.0, 1.0, 0.53 },
        c2 = { 0.0, 0.72, 0.42 },
        glow = { 0.0, 1.0, 0.53 },
        eye = { 0.02, 0.08, 0.05 },
        isUnlocked = function() return true end
    },
    {
        id = "cyan",
        name = "Neon Cyan",
        reqText = "Earn 100 total points",
        c1 = { 0.0, 0.90, 1.0 },
        c2 = { 0.0, 0.46, 1.0 },
        glow = { 0.0, 0.90, 1.0 },
        eye = { 0.01, 0.07, 0.12 },
        isUnlocked = function(d) return (d.totalPoints or 0) >= 100 end
    },
    {
        id = "purple",
        name = "Electric Purple",
        reqText = "Earn 250 total points",
        c1 = { 0.82, 0.42, 1.0 },
        c2 = { 0.48, 0.17, 1.0 },
        glow = { 0.71, 0.30, 1.0 },
        eye = { 0.08, 0.02, 0.14 },
        isUnlocked = function(d) return (d.totalPoints or 0) >= 250 end
    },
    {
        id = "gold",
        name = "Golden Snake",
        reqText = "Collect 3 Golden Foods",
        c1 = { 1.0, 0.90, 0.37 },
        c2 = { 1.0, 0.60, 0.0 },
        glow = { 1.0, 0.84, 0.0 },
        eye = { 0.15, 0.08, 0.0 },
        isUnlocked = function(d) return (d.goldenCollected or 0) >= 3 end
    },
    {
        id = "fire",
        name = "Fire Snake",
        reqText = "Reach Level 5",
        c1 = { 1.0, 0.87, 0.27 },
        c2 = { 1.0, 0.23, 0.19 },
        glow = { 1.0, 0.42, 0.0 },
        eye = { 0.14, 0.02, 0.0 },
        isUnlocked = function(d) return (d.highestLevel or 1) >= 5 end
    },
    {
        id = "rainbow",
        name = "Rainbow Snake",
        reqText = "Score 300 in one run",
        rainbow = true,
        glow = { 0.0, 0.90, 1.0 },
        eye = { 0.03, 0.03, 0.08 },
        isUnlocked = function(d) return (d.bestScore or 0) >= 300 end
    },
    {
        id = "cyber",
        name = "Cyber Snake",
        reqText = "Unlock 4 Achievements",
        c1 = { 0.0, 1.0, 0.73 },
        c2 = { 0.0, 0.90, 1.0 },
        glow = { 0.0, 1.0, 0.73 },
        eye = { 0.0, 0.10, 0.08 },
        circuit = true,
        isUnlocked = function(d)
            local count = 0
            for _ in pairs(d.achievements or {}) do count = count + 1 end
            return count >= 4
        end
    }
}

function skins.getById(id, saveData)
    for _, s in ipairs(skins.list) do
        if s.id == id then
            if not saveData or s.isUnlocked(saveData) then
                return s
            end
        end
    end
    return skins.list[1]
end

function skins.getSegmentColor(skin, index, total, animTime)
    if skin.rainbow then
        local hue = ((index * 20) - animTime * 120) % 360
        return utils.hsvToRgb(hue, 0.92, 0.98)
    end
    local t = total > 1 and ((index - 1) / (total - 1)) or 0
    return utils.lerpColor(skin.c1, skin.c2, t)
end

return skins
