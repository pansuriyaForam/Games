local settings = require "settings"
local snake = require "snake"
local food = require "food"
local particles = require "particles"
local background = require "background"
local ui = require "ui"

local sounds

function love.load(args)
    if args then
        for _, arg in ipairs(args) do
            if arg == "--test" then
                local passed = require("tests.gameplay_tests").runAll()
                love.event.quit(passed and 0 or 1)
                return
            end
        end
    end
    love.window.setTitle("Cosmic Snake")
    love.window.setMode(
        settings.gridSize * settings.gridWidth,
        settings.gridSize * settings.gridHeight,
        { resizable = false }
    )

    sounds = {
        eatFood = love.audio.newSource("eat_food.mp3", "static"),
        gameOver = love.audio.newSource("game_over.wav", "static")
    }
    snake.setSounds(sounds)

    love.graphics.setBackgroundColor(0.05, 0.05, 0.1)
    background.generateBackgroundStars()
    ui.loadHighScore()
    ui.gameState = "start"
end

local function resetGame()
    snake.reset()
    food.reset(snake.body)
    particles.reset()
    ui.reset()
    ui.gameState = "playing"
end

function love.update(dt)
    background.update(dt)
    particles.update(dt)
    ui.updateScreenShake(dt)

    if ui.gameState == "playing" then
        snake.update(dt)
    end
end

function love.keypressed(key)
    if ui.gameState == "start" and key == "return" then
        resetGame()
    elseif ui.gameState == "playing" then
        snake.handleInput(key)
    elseif (ui.gameState == "gameOver" or ui.gameState == "victory") and key == "r" then
        resetGame()
    end
end

function love.draw()
    love.graphics.push()
    love.graphics.translate(ui.screenShake.x, ui.screenShake.y)

    background.draw()

    if ui.gameState == "start" then
        ui.drawStartScreen()
    elseif ui.gameState == "playing" then
        food.draw()
        snake.draw()
        particles.draw()
        ui.draw()
    elseif ui.gameState == "gameOver" then
        snake.draw()
        particles.draw()
        ui.drawGameOverScreen()
    elseif ui.gameState == "victory" then
        snake.draw()
        particles.draw()
        ui.drawVictoryScreen()
    end

    love.graphics.pop()
end
