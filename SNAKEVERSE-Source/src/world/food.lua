-- Multi-type glowing food system with safe free-cell spawning.
-- Supports optional custom grid dimensions (Limited Space challenge) and allowSpecialFood toggle.

local settings = require("settings")
local utils    = require("src.core.utils")

local food = {
    items = {},
    specialTimer = 7
}

local FOOD_STYLES = {
    normal  = { color = { 1.0, 0.23, 0.36 }, ttl = nil, symbol = nil },
    golden  = { color = { 1.0, 0.84, 0.0  }, ttl = 9,   symbol = "*" },
    speed   = { color = { 0.0, 0.90, 1.0  }, ttl = 10,  symbol = ">" },
    slow    = { color = { 0.48, 0.64, 1.0 }, ttl = 10,  symbol = "~" },
    mystery = { color = { 0.71, 0.30, 1.0 }, ttl = 11,  symbol = "?" }
}

function food.reset(snakeBody, obstacleList, extraSnakeBodies, gridW, gridH)
    food.items = {}
    food.specialTimer = 7
    food.spawn("normal", snakeBody, obstacleList, 0, extraSnakeBodies, gridW, gridH)
end

function food.spawn(foodType, snakeBody, obstacleList, elapsed, extraSnakeBodies, gridW, gridH)
    local gw = gridW or settings.gridWidth
    local gh = gridH or settings.gridHeight

    local occupied = {}
    for _, s in ipairs(snakeBody or {}) do occupied[s.x .. "," .. s.y] = true end
    for _, body in ipairs(extraSnakeBodies or {}) do
        for _, s in ipairs(body) do occupied[s.x .. "," .. s.y] = true end
    end
    for _, o in ipairs(obstacleList or {}) do occupied[o.x .. "," .. o.y] = true end
    for _, f in ipairs(food.items) do occupied[f.x .. "," .. f.y] = true end

    local free = {}
    for y = 1, gh do
        for x = 1, gw do
            if not occupied[x .. "," .. y] then
                table.insert(free, { x = x, y = y })
            end
        end
    end

    if #free == 0 then
        return false
    end

    local pick = free[utils.randInt(1, #free)]
    local style = FOOD_STYLES[foodType] or FOOD_STYLES.normal
    table.insert(food.items, {
        x = pick.x,
        y = pick.y,
        type = foodType,
        born = elapsed or 0,
        ttl = style.ttl
    })
    return true
end

function food.update(dt, elapsed, snakeBody, obstacleList, extraSnakeBodies, opts)
    opts = opts or {}
    local gw = opts.gridWidth or settings.gridWidth
    local gh = opts.gridHeight or settings.gridHeight
    local allowSpecial = (opts.allowSpecialFood ~= false)

    for i = #food.items, 1, -1 do
        local f = food.items[i]
        if f.ttl and (elapsed - f.born) >= f.ttl then
            table.remove(food.items, i)
        end
    end

    if allowSpecial then
        food.specialTimer = food.specialTimer - dt
        if food.specialTimer <= 0 then
            local hasSpecial = false
            for _, f in ipairs(food.items) do
                if f.type ~= "normal" then hasSpecial = true break end
            end
            if not hasSpecial then
                local r = utils.randFloat()
                local kind = r < 0.30 and "golden" or (r < 0.55 and "mystery" or (r < 0.78 and "speed" or "slow"))
                food.spawn(kind, snakeBody, obstacleList, elapsed, extraSnakeBodies, gw, gh)
            end
            food.specialTimer = 8 + utils.randFloat() * 5
        end
    end

    local hasNormal = false
    for _, f in ipairs(food.items) do
        if f.type == "normal" then hasNormal = true break end
    end
    if not hasNormal then
        return food.spawn("normal", snakeBody, obstacleList, elapsed, extraSnakeBodies, gw, gh)
    end
    return true
end

function food.draw(animTime, elapsed, font)
    local bx = settings.boardOffsetX
    local by = settings.boardOffsetY
    local gs = settings.gridSize

    for _, f in ipairs(food.items) do
        local style = FOOD_STYLES[f.type] or FOOD_STYLES.normal
        local col = style.color
        local cx = bx + (f.x - 0.5) * gs
        local cy = by + (f.y - 0.5) * gs
        local pulse = 1 + math.sin(animTime * 6.5 + f.x) * 0.12
        local r = gs * 0.35 * pulse

        love.graphics.setColor(col[1], col[2], col[3], 0.22)
        love.graphics.circle("fill", cx, cy, r * 1.6)

        love.graphics.setColor(col[1], col[2], col[3], 0.95)
        love.graphics.circle("fill", cx, cy, r)

        love.graphics.setColor(1, 1, 1, 0.7)
        love.graphics.circle("fill", cx - r * 0.28, cy - r * 0.28, r * 0.24)

        if style.symbol and font then
            love.graphics.setFont(font)
            love.graphics.setColor(0.03, 0.04, 0.09, 1)
            love.graphics.printf(style.symbol, cx - 12, cy - 8, 24, "center")
        end

        if f.ttl then
            local rem = math.max(0, 1 - (elapsed - f.born) / f.ttl)
            love.graphics.setColor(col[1], col[2], col[3], 0.9)
            love.graphics.setLineWidth(2)
            love.graphics.arc("line", "open", cx, cy, gs * 0.46, -math.pi / 2, -math.pi / 2 + math.pi * 2 * rem)
        end
    end
    love.graphics.setColor(1, 1, 1, 1)
end

return food
