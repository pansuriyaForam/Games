local settings = require "settings"
local food = require "food"
local ui = require "ui"
local utils = require "utils"
local particles = require "particles"

local snake = {}
local direction, nextDirection
local moveTimer = 0
local sounds = {}

function snake.setSounds(soundEffects)
    sounds = soundEffects or {}
end

function snake.reset()
    snake.body = {
        { x = 5, y = 5 },
        { x = 4, y = 5 },
        { x = 3, y = 5 }
    }
    direction = "right"
    nextDirection = "right"
    moveTimer = 0
end

function snake.update(dt)
    moveTimer = moveTimer + dt

    -- Fixed-step movement preserves leftover time and avoids frame-rate drift.
    while moveTimer >= settings.moveSpeed and ui.gameState == "playing" do
        moveTimer = moveTimer - settings.moveSpeed
        snake.move()
    end
end

function snake.move()
    direction = nextDirection

    local head = { x = snake.body[1].x, y = snake.body[1].y }
    if direction == "up" then
        head.y = head.y - 1
    elseif direction == "down" then
        head.y = head.y + 1
    elseif direction == "left" then
        head.x = head.x - 1
    elseif direction == "right" then
        head.x = head.x + 1
    end

    local ateFood = head.x == food.x and head.y == food.y
    local hitWall = head.x < 1 or head.x > settings.gridWidth
        or head.y < 1 or head.y > settings.gridHeight
    local hitSelf = utils.checkCollision(head.x, head.y, snake.body, not ateFood)

    if hitWall or hitSelf then
        ui.gameOver = true
        ui.gameState = "gameOver"
        if sounds.gameOver then sounds.gameOver:play() end
        ui.triggerScreenShake(5)
        return
    end

    table.insert(snake.body, 1, head)

    if ateFood then
        ui.score = ui.score + 1

        if sounds.eatFood then sounds.eatFood:play() end
        particles.createFoodParticles(food.x, food.y)
        ui.triggerScreenShake(2)

        if ui.score > ui.highscore then
            ui.highscore = ui.score
            love.filesystem.write("highscore.txt", tostring(ui.highscore))
        end

        if not food.spawn(snake.body) then
            -- Filling every cell is a completed run, not a game-over condition.
            ui.gameState = "victory"
            return
        end
    else
        table.remove(snake.body)
    end
end

function snake.handleInput(key)
    if key == "up" and direction ~= "down" then
        nextDirection = "up"
    elseif key == "down" and direction ~= "up" then
        nextDirection = "down"
    elseif key == "left" and direction ~= "right" then
        nextDirection = "left"
    elseif key == "right" and direction ~= "left" then
        nextDirection = "right"
    end
end

function snake.draw()
    for i, segment in ipairs(snake.body) do
        local r = 0.1 + (i * 0.02)
        local g = 0.9 - (i * 0.02)
        local b = 0.1
        local x = (segment.x - 1) * settings.gridSize
        local y = (segment.y - 1) * settings.gridSize

        love.graphics.setColor(r, g, b, 0.3)
        love.graphics.rectangle("fill", x - 2, y - 2, settings.gridSize, settings.gridSize, 6, 6)

        love.graphics.setColor(r, g, b, 1)
        love.graphics.rectangle("fill", x, y, settings.gridSize - 2, settings.gridSize - 2, 4, 4)

        love.graphics.setColor(r + 0.1, g + 0.1, b + 0.1, 0.8)
        love.graphics.rectangle("fill", x + 2, y + 2, settings.gridSize - 6, settings.gridSize - 6, 4, 4)
    end

    love.graphics.setColor(1, 1, 1, 1)
end

return snake
