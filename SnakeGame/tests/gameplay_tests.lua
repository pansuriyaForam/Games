-- Regression tests for SnakeGame gameplay edge cases.
-- Run with: love . --test

local settings = require("settings")
local food = require("food")
local snake = require("snake")
local ui = require("ui")
local utils = require("utils")

local M = {}

local function assertEqual(actual, expected, message)
    assert(actual == expected, string.format("%s (expected %s, got %s)", message, tostring(expected), tostring(actual)))
end

function M.runAll()
    local passed, failed = 0, 0
    local function test(name, callback)
        local ok, err = pcall(callback)
        if ok then
            passed = passed + 1
            print("[PASS] " .. name)
        else
            failed = failed + 1
            print("[FAIL] " .. name .. ": " .. tostring(err))
        end
    end

    test("food spawns on an unoccupied cell", function()
        local body = { { x = 1, y = 1 }, { x = 2, y = 1 } }
        assertEqual(food.spawn(body), true, "spawn should succeed")
        assertEqual(utils.checkCollision(food.x, food.y, body), false, "food must not overlap snake")
    end)

    test("food reports a full board instead of looping forever", function()
        local body = {}
        for y = 1, settings.gridHeight do
            for x = 1, settings.gridWidth do
                body[#body + 1] = { x = x, y = y }
            end
        end
        assertEqual(food.spawn(body), false, "full board must reject spawn")
        assertEqual(food.x, nil, "food X should be cleared")
        assertEqual(food.y, nil, "food Y should be cleared")
    end)

    test("collision helper can ignore a vacating tail", function()
        local body = {
            { x = 5, y = 5 },
            { x = 4, y = 5 },
            { x = 4, y = 6 },
            { x = 5, y = 6 }
        }
        assertEqual(utils.checkCollision(5, 6, body, false), true, "tail is occupied by default")
        assertEqual(utils.checkCollision(5, 6, body, true), false, "vacating tail should be ignored")
        assertEqual(utils.checkCollision(4, 5, body, true), true, "non-tail segments remain occupied")
    end)

    test("snake may move into its vacating tail without growing", function()
        snake.reset()
        snake.body = {
            { x = 5, y = 5 },
            { x = 4, y = 5 },
            { x = 4, y = 6 },
            { x = 5, y = 6 }
        }
        food.x, food.y = 10, 10
        ui.gameState = "playing"
        snake.handleInput("down")
        snake.move()
        assertEqual(snake.body[1].x, 5, "head X")
        assertEqual(snake.body[1].y, 6, "head should enter old tail cell")
        assertEqual(#snake.body, 4, "length should remain unchanged")
    end)

    test("fixed-step movement retains leftover frame time", function()
        snake.reset()
        food.x, food.y = 20, 20
        ui.gameState = "playing"
        snake.update(0.31)
        assertEqual(snake.body[1].x, 7, "two movement ticks should be processed")
        snake.update(0.14)
        assertEqual(snake.body[1].x, 8, "retained time should trigger the next tick")
    end)

    test("reverse input is rejected", function()
        snake.reset()
        snake.handleInput("left")
        snake.move()
        assertEqual(snake.body[1].x, 6, "snake should continue moving right")
        assertEqual(snake.body[1].y, 5, "snake should not reverse")
    end)


    test("eating food grows the snake by one segment", function()
        snake.reset()
        ui.reset()
        ui.gameState = "playing"
        food.x, food.y = 6, 5
        snake.move()
        assertEqual(ui.score, 1, "score should increase")
        assertEqual(#snake.body, 4, "snake should grow by one segment")
        assertEqual(utils.checkCollision(food.x, food.y, snake.body), false, "new food should not overlap snake")
    end)

    test("filling the final board cell triggers victory", function()
        snake.reset()
        ui.reset()
        ui.gameState = "playing"
        snake.body = {}
        for y = 1, settings.gridHeight do
            for x = 1, settings.gridWidth do
                if not ((x == settings.gridWidth - 1 or x == settings.gridWidth) and y == settings.gridHeight) then
                    snake.body[#snake.body + 1] = { x = x, y = y }
                end
            end
        end
        table.insert(snake.body, 1, { x = settings.gridWidth - 1, y = settings.gridHeight })
        food.x, food.y = settings.gridWidth, settings.gridHeight
        snake.move()
        assertEqual(ui.gameState, "victory", "full board should finish as a win")
        assertEqual(#snake.body, settings.gridWidth * settings.gridHeight, "snake should occupy every board cell")
    end)

    print(string.format("\nSnakeGame tests: %d passed, %d failed.", passed, failed))
    return failed == 0
end

return M
