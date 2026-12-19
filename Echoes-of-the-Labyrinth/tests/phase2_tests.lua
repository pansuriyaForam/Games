-- Automated Phase 2 Verification Suite
-- Run with either:
--   love . --test
--   lua tests/phase2_tests.lua

local Config = require("config")
local Maze   = require("src.world.maze")
local Player = require("src.entities.player")
local Camera = require("src.core.camera")

local M = {}

local function assertTrue(condition, message)
    if not condition then
        error("ASSERTION FAILED: " .. tostring(message), 2)
    end
end

local function assertNear(actual, expected, tolerance, message)
    if math.abs(actual - expected) > (tolerance or 1e-4) then
        error(string.format("ASSERTION FAILED: %s (expected %.4f, got %.4f)", tostring(message), expected, actual), 2)
    end
end

function M.runAll()
    math.randomseed(42)
    local passed = 0
    local failed = 0

    local function runTest(name, fn)
        local ok, err = pcall(fn)
        if ok then
            passed = passed + 1
            print("[PASS] " .. name)
        else
            failed = failed + 1
            print("[FAIL] " .. name .. " -> " .. tostring(err))
        end
    end

    -- Test 1: Odd dimension enforcement & sealed 1-tile outer walls
    runTest("Odd dimensions and sealed outer wall border", function()
        local m = Maze.new(20, 20, Config.cellSize, 0.1)
        assertTrue(m.width == 21 and m.height == 21, "Even 20x20 should normalize to 21x21")
        for x = 1, m.width do
            assertTrue(m.grid[1][x] == Maze.WALL, "Top border must be wall")
            assertTrue(m.grid[m.height][x] == Maze.WALL, "Bottom border must be wall")
        end
        for y = 1, m.height do
            assertTrue(m.grid[y][1] == Maze.WALL, "Left border must be wall")
            assertTrue(m.grid[y][m.width] == Maze.WALL, "Right border must be wall")
        end
    end)

    -- Test 2: Solvability & distant goal across 20 generated mazes of all presets
    runTest("Solvability and distant goal placement across presets", function()
        for _, key in ipairs({ "small", "medium", "large" }) do
            local p = Config.mazePresets[key]
            for _ = 1, 10 do
                local m = Maze.new(p.width, p.height, Config.cellSize, p.braidFactor)
                local solvable, steps = m:isSolvable()
                assertTrue(solvable, "Maze must be solvable for preset " .. key)
                assertTrue(steps >= 4, "Goal must be placed meaningfully far from spawn")
                assertTrue(not (m.goal.x == m.spawn.x and m.goal.y == m.spawn.y), "Goal must never equal spawn")
            end
        end
    end)

    -- Test 3: Diagonal movement normalization
    runTest("Diagonal movement speed equals cardinal movement speed", function()
        -- Build an open 5x5 interior room for clean speed measurement
        local m = Maze.new(7, 7, 40, 0)
        for y = 2, 6 do
            for x = 2, 6 do m.grid[y][x] = Maze.FLOOR end
        end
        m.spawn = { x = 4, y = 4 }

        local p1 = Player.new(m, { speed = 200, radius = 10 })
        local sx1, sy1 = p1.x, p1.y
        p1:moveByInput(1, 0, 0.1, m)
        local distCardinal = math.sqrt((p1.x - sx1)^2 + (p1.y - sy1)^2)

        local p2 = Player.new(m, { speed = 200, radius = 10 })
        local sx2, sy2 = p2.x, p2.y
        p2:moveByInput(1, 1, 0.1, m)
        local distDiagonal = math.sqrt((p2.x - sx2)^2 + (p2.y - sy2)^2)

        assertNear(distCardinal, 20.0, 0.01, "Cardinal distance should be 20px")
        assertNear(distDiagonal, 20.0, 0.01, "Diagonal distance should also be 20px")
    end)

    -- Test 4: Wall collision & smooth axis-separated wall sliding
    runTest("Axis-separated wall collision allows smooth wall sliding", function()
        local m = Maze.new(7, 7, 40, 0)
        for y = 2, 6 do
            for x = 2, 6 do m.grid[y][x] = Maze.FLOOR end
        end
        -- Place a wall immediately to the right of (3, 3) at (4, 3), leaving (3, 4) open below
        m.grid[3][4] = Maze.WALL
        m.spawn = { x = 3, y = 3 }

        local p = Player.new(m, { speed = 200, radius = 12 })
        -- Position player right against the right wall edge of cell (3, 3): x = 3*40 - 12 = 108
        p.x = 3 * 40 - p.radius
        local startX, startY = p.x, p.y

        -- Press down-right diagonally: X should stay blocked by wall, Y should slide downward cleanly!
        p:moveByInput(1, 1, 0.05, m)
        assertNear(p.x, startX, 0.01, "Player X must not penetrate right wall")
        assertTrue(p.y > startY + 5, "Player Y must slide downward along wall")
    end)

    -- Test 5: Goal detection & restart reset behavior
    runTest("Goal detection and spawn reset", function()
        local m = Maze.new(15, 11, 40, 0)
        local p = Player.new(m, Config.player)
        assertTrue(not m:hasReachedGoal(p.x, p.y, p.radius), "Player should not win at spawn")

        local gx, gy = m:cellToWorldCenter(m.goal.x, m.goal.y)
        p.x, p.y = gx, gy
        assertTrue(m:hasReachedGoal(p.x, p.y, p.radius), "Player at goal center must trigger win")

        p:resetToSpawn(m)
        local sx, sy = m:cellToWorldCenter(m.spawn.x, m.spawn.y)
        assertNear(p.x, sx, 0.01, "Reset must return player X to spawn")
        assertNear(p.y, sy, 0.01, "Reset must return player Y to spawn")
    end)

    -- Test 6: Camera clamping
    runTest("Camera centers small worlds and clamps large worlds", function()
        local cam = Camera.new(10)
        local cx, cy = cam:computeClampedPosition(100, 100, 600, 440, 960, 680)
        assertNear(cx, -180, 0.01, "Small world X should be centered")
        assertNear(cy, -120, 0.01, "Small world Y should be centered")

        local lx, ly = cam:computeClampedPosition(0, 0, 1240, 840, 960, 680)
        assertNear(lx, 0, 0.01, "Large world camera X must clamp at 0")
        assertNear(ly, 0, 0.01, "Large world camera Y must clamp at 0")
    end)

    print(string.format("\nPhase 2 Tests Complete: %d passed, %d failed.", passed, failed))
    return failed == 0
end

-- Allow direct execution via `lua tests/phase2_tests.lua`
if not (love and love.load) then
    local ok = M.runAll()
    if not ok then os.exit(1) end
end

return M
