-- Shared math, color, and collision helpers
-- Designed to work both inside LÖVE2D and in headless Lua unit tests.

local utils = {}

function utils.clamp(val, minVal, maxVal)
    if val < minVal then return minVal end
    if val > maxVal then return maxVal end
    return val
end

function utils.lerp(a, b, t)
    return a + (b - a) * t
end

function utils.lerpColor(c1, c2, t)
    return {
        utils.lerp(c1[1], c2[1], t),
        utils.lerp(c1[2], c2[2], t),
        utils.lerp(c1[3], c2[3], t),
        utils.lerp(c1[4] or 1, c2[4] or 1, t)
    }
end

function utils.hsvToRgb(h, s, v)
    local c = v * s
    local x = c * (1 - math.abs((h / 60) % 2 - 1))
    local m = v - c
    local r, g, b = 0, 0, 0
    if h < 60 then r, g, b = c, x, 0
    elseif h < 120 then r, g, b = x, c, 0
    elseif h < 180 then r, g, b = 0, c, x
    elseif h < 240 then r, g, b = 0, x, c
    elseif h < 300 then r, g, b = x, 0, c
    else r, g, b = c, 0, x end
    return { r + m, g + m, b + m, 1 }
end

-- Check if grid coordinate (x, y) appears in a list of {x, y} cells.
-- When ignoreLast is true, the final element (e.g., a vacating snake tail) is skipped.
function utils.checkCollision(x, y, list, ignoreLast)
    if not list then return false end
    local count = #list
    if ignoreLast and count > 0 then
        count = count - 1
    end
    for i = 1, count do
        if list[i].x == x and list[i].y == y then
            return true
        end
    end
    return false
end

function utils.pointInRect(px, py, rect)
    return px >= rect.x and px <= rect.x + rect.w and py >= rect.y and py <= rect.y + rect.h
end

-- Random helpers that work seamlessly in LÖVE2D and standalone Lua unit tests
function utils.randInt(minVal, maxVal)
    if love and love.math and love.math.random then
        return love.math.random(minVal, maxVal)
    end
    return math.random(minVal, maxVal)
end

function utils.randFloat()
    if love and love.math and love.math.random then
        return love.math.random()
    end
    return math.random()
end

return utils
