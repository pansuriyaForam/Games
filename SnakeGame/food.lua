local settings = require "settings"
local utils = require "utils"

local food = {}

function food.reset(snakeBody)
    return food.spawn(snakeBody)
end

-- Select from available cells instead of retrying random coordinates forever.
-- Returns false when the snake has filled the entire board.
function food.spawn(snakeBody)
    local freeCells = {}

    for y = 1, settings.gridHeight do
        for x = 1, settings.gridWidth do
            if not utils.checkCollision(x, y, snakeBody) then
                freeCells[#freeCells + 1] = { x = x, y = y }
            end
        end
    end

    if #freeCells == 0 then
        food.x, food.y = nil, nil
        return false
    end

    local pick = freeCells[math.random(1, #freeCells)]
    food.x, food.y = pick.x, pick.y
    return true
end

function food.draw()
    if not food.x or not food.y then
        return
    end

    local cx = (food.x - 0.5) * settings.gridSize
    local cy = (food.y - 0.5) * settings.gridSize

    love.graphics.setColor(1, 0.2, 0.2, 0.2)
    love.graphics.circle("fill", cx, cy, settings.gridSize * 0.6)

    love.graphics.setColor(1, 0.2, 0.2, 0.8)
    love.graphics.circle("fill", cx, cy, settings.gridSize * 0.4)

    love.graphics.setColor(1, 0.5, 0.5, 1)
    love.graphics.circle(
        "fill",
        cx - settings.gridSize * 0.05,
        cy - settings.gridSize * 0.05,
        settings.gridSize * 0.15
    )

    love.graphics.setColor(1, 1, 1, 1)
end

return food
