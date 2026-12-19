-- Echoes of the Labyrinth — Phase 2 Foundation Entry Point
-- Orchestrates Config, Maze, Player, and Camera without global pollution.
-- Supports `love . --test` to run the automated Phase 2 test suite directly inside LÖVE2D.

local Config = require("config")
local Maze   = require("src.world.maze")
local Player = require("src.entities.player")
local Camera = require("src.core.camera")

local maze
local player
local camera
local currentPresetKey = Config.defaultPreset
local hasWon = false
local shortestSteps = 0

-- Cached fonts (fixes the per-frame love.graphics.newFont memory leak from the original code)
local fonts = {}

local function startNewRun(presetKey)
    if presetKey and Config.mazePresets[presetKey] then
        currentPresetKey = presetKey
    end

    local preset = Config.mazePresets[currentPresetKey]
    maze = Maze.new(preset.width, preset.height, Config.cellSize, preset.braidFactor)
    local _, steps = maze:isSolvable()
    shortestSteps = steps or 0

    player = Player.new(maze, Config.player)
    camera = Camera.new(Config.camera.followSpeed)

    local vw, vh = love.graphics.getDimensions()
    camera:snapTo(player.x, player.y, maze:getPixelWidth(), maze:getPixelHeight(), vw, vh)
    hasWon = false
end

function love.load(args)
    -- Optional CLI test runner: `love . --test`
    if args then
        for _, arg in ipairs(args) do
            if arg == "--test" then
                local runner = require("tests.phase2_tests")
                local passed = runner.runAll()
                love.event.quit(passed and 0 or 1)
                return
            end
        end
    end

    love.graphics.setBackgroundColor(Config.colors.background)
    fonts.hud   = love.graphics.newFont(14)
    fonts.title = love.graphics.newFont(42)
    fonts.sub   = love.graphics.newFont(18)

    startNewRun(Config.defaultPreset)
end

function love.update(dt)
    -- Clamp dt so dragging the window or lag spikes never tunnel the player through walls
    dt = math.min(dt, Config.maxDeltaTime)

    if not hasWon then
        player:update(dt, maze)
        if maze:hasReachedGoal(player.x, player.y, player.radius) then
            hasWon = true
        end
    end

    local vw, vh = love.graphics.getDimensions()
    camera:follow(player.x, player.y, dt, maze:getPixelWidth(), maze:getPixelHeight(), vw, vh)
end

function love.keypressed(key)
    if key == "r" then
        startNewRun(currentPresetKey)
    elseif key == "return" and hasWon then
        startNewRun(currentPresetKey)
    elseif key == "1" then
        startNewRun("small")
    elseif key == "2" then
        startNewRun("medium")
    elseif key == "3" then
        startNewRun("large")
    elseif key == "escape" then
        love.event.quit()
    end
end

function love.draw()
    -- 1. World space (maze + player inside camera transform)
    camera:attach()
    maze:draw(Config.colors)
    player:draw(Config.colors)
    camera:detach()

    -- 2. Minimal diagnostic status bar (full HUD comes in Phase 5)
    local vw, vh = love.graphics.getDimensions()
    local preset = Config.mazePresets[currentPresetKey]
    love.graphics.setColor(0.03, 0.04, 0.08, 0.82)
    love.graphics.rectangle("fill", 12, 12, 540, 34, 8, 8)
    love.graphics.setFont(fonts.hud)
    love.graphics.setColor(Config.colors.text)
    local status = string.format(
        "Maze: %s (%dx%d)  |  Min Path: %d steps  |  [1/2/3] Size  |  [R] New Maze",
        preset.name, maze.width, maze.height, shortestSteps
    )
    love.graphics.print(status, 24, 21)

    -- 3. Centered win overlay using cached fonts (no per-frame allocation)
    if hasWon then
        love.graphics.setColor(0.02, 0.03, 0.07, 0.72)
        love.graphics.rectangle("fill", 0, 0, vw, vh)

        love.graphics.setFont(fonts.title)
        love.graphics.setColor(Config.colors.goal)
        love.graphics.printf("Maze Cleared!", 0, vh / 2 - 48, vw, "center")

        love.graphics.setFont(fonts.sub)
        love.graphics.setColor(Config.colors.text)
        love.graphics.printf("Press ENTER or R to generate a new labyrinth", 0, vh / 2 + 12, vw, "center")
    end

    love.graphics.setColor(1, 1, 1, 1)
end
