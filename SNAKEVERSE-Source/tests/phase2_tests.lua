-- Automated Phase 2 Test Suite for SNAKEVERSE
-- Runs completely headless (no LÖVE2D window required), or via `love . --test`.

local settings  = require("settings")
local Snake     = require("src.entities.snake")
local obstacles = require("src.world.obstacles")
local food      = require("src.world.food")
local utils     = require("src.core.utils")

local M = {}

local function assertTrue(cond, msg)
    if not cond then
        error("ASSERTION FAILED: " .. tostring(msg), 2)
    end
end

local function assertEq(actual, expected, msg)
    if actual ~= expected then
        error(string.format("ASSERTION FAILED: %s (expected %s, got %s)", tostring(msg), tostring(expected), tostring(actual)), 2)
    end
end

function M.runAll()
    math.randomseed(1337)
    local passed, failed = 0, 0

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

    -- 1. Independent Snake instances (player + AI readiness)
    runTest("Snake.new creates isolated instances with independent state", function()
        local s1 = Snake.new({ id = "p1", startX = 6, startY = 6, dir = { x = 1, y = 0 } })
        local s2 = Snake.new({ id = "ai", startX = 18, startY = 12, dir = { x = -1, y = 0 } })

        s1:queueDirection(0, -1)
        s1.abilities.shield = true
        s1:step({}, {})

        assertEq(s1:getHead().y, 5, "s1 should move up")
        assertEq(s2:getHead().x, 18, "s2 must remain unaffected by s1")
        assertEq(s2.abilities.shield, false, "s2 abilities must be isolated from s1")
    end)

    -- 2. 2-slot direction input queue prevents 180-degree reversal & preserves rapid turns
    runTest("Input queue blocks 180-degree reversal and preserves rapid 2-step turns", function()
        local s = Snake.new({ startX = 8, startY = 8, dir = { x = 1, y = 0 } })
        assertEq(s:queueDirection(-1, 0), false, "Immediate reverse left while moving right must be rejected")
        assertEq(s:queueDirection(0, -1), true, "Turn up should be queued")
        assertEq(s:queueDirection(-1, 0), true, "Follow-up turn left after up should be queued")

        s:step({}, {})
        assertEq(s.dir.x, 0, "Step 1 dir.x should be 0")
        assertEq(s.dir.y, -1, "Step 1 dir.y should be -1 (up)")

        s:step({}, {})
        assertEq(s.dir.x, -1, "Step 2 dir.x should be -1 (left)")
        assertEq(s.dir.y, 0, "Step 2 dir.y should be 0")
    end)

    -- 3. Tail-safe self-collision (legal when not growing, fatal when growing)
    runTest("Tail-safe collision allows chasing vacating tail when not growing, blocks when growing", function()
        local s = Snake.new({ startX = 6, startY = 6, startLength = 4, dir = { x = 1, y = 0 } })
        -- Arrange snake in a tight 2x2 loop: head at (6,6) facing left toward tail at (5,6)
        s.body = { { x = 6, y = 6 }, { x = 6, y = 5 }, { x = 5, y = 5 }, { x = 5, y = 6 } }
        s.dir = { x = -1, y = 0 }
        s.growPending = 0

        local res = s:step({}, {})
        assertEq(res.died, false, "Moving into vacating tail cell when not growing must succeed")
        assertEq(s:getHead().x, 5, "Head should occupy vacated tail X")
        assertEq(s:getHead().y, 6, "Head should occupy vacated tail Y")

        -- Now set growPending = 1 so tail stays put -> moving into tail MUST collide
        s.body = { { x = 6, y = 6 }, { x = 6, y = 5 }, { x = 5, y = 5 }, { x = 5, y = 6 } }
        s.dir = { x = -1, y = 0 }
        s.growPending = 1
        local resGrow = s:step({}, {})
        assertEq(resGrow.died, true, "Moving into non-vacating tail when growing must collide")
    end)

    -- 4. Shield wall wrap: eats food on wrapped edge and survives obstacle on wrapped edge
    runTest("Shield wall wrap consumes edge food and survives wrapped-cell obstacles", function()
        local s = Snake.new({ startX = settings.gridWidth, startY = 5, startLength = 3, dir = { x = 1, y = 0 } })
        s.abilities.shield = true
        local foods = { { x = 1, y = 5, type = "golden" } }
        local obs   = { { x = 1, y = 5 } } -- Worst-case: obstacle AND food on wrapped destination

        local res = s:step(foods, obs)
        assertEq(res.died, false, "Shield must save snake on wall wrap even if wrapped cell has obstacle")
        assertEq(res.shieldSaved, true, "shieldSaved flag must be true")
        assertEq(res.wrapped, true, "wrapped flag must be true")
        assertTrue(res.eatenFood ~= nil and res.eatenFood.type == "golden", "Food on wrapped destination must be eaten")
        assertEq(s:getHead().x, 1, "Head X must wrap to 1")
        assertTrue(s.abilities.invuln > 0, "Post-shield invulnerability must activate")
    end)

    -- 5. Magnet pulls nearby food toward head without overlapping snake body or obstacles
    runTest("Magnet pulls food safely without overlapping snake body or obstacles", function()
        local s = Snake.new({ startX = 10, startY = 10, startLength = 4, dir = { x = 1, y = 0 } })
        -- Body occupies (10,10), (9,10), (8,10), (7,10)
        s.abilities.magnet = 5.0
        -- Food behind the snake at (6, 10): direct horizontal pull toward (7, 10) is blocked by tail!
        local foods = { { x = 6, y = 10, type = "normal" } }
        s:applyMagnet(foods, {})
        assertTrue(not utils.checkCollision(foods[1].x, foods[1].y, s.body), "Magnet must never pull food into snake body")

        -- Food in open space at (13, 10) should pull 1 step closer to (12, 10)
        local openFoods = { { x = 13, y = 10, type = "normal" } }
        s:applyMagnet(openFoods, {})
        assertEq(openFoods[1].x, 12, "Open food should be pulled 1 cell closer to head")
        assertEq(openFoods[1].y, 10, "Open food Y should remain aligned")
    end)

    -- 6. BFS obstacle connectivity across multiple boards and obstacle densities
    runTest("BFS connectivity rejects sealed pockets and guarantees 100% reachable boards", function()
        -- Explicit disconnected test: surround cell (1,1) with obstacles at (2,1) and (1,2)
        local sealed = { { x = 2, y = 1 }, { x = 1, y = 2 } }
        assertEq(obstacles.isBoardConnected(6, 6, sealed), false, "BFS must detect sealed corner pocket")

        -- Stress test obstacle generation across 25 boards and increasing densities (6 to 24 obstacles)
        local s = Snake.new({ startX = 6, startY = 9, startLength = 4, dir = { x = 1, y = 0 } })
        for trial = 1, 25 do
            obstacles.reset()
            local density = 6 + (trial % 4) * 6 -- 6, 12, 18, 24 obstacles
            obstacles.generateForLevel(10, settings.modes.hard, s.body, {}, s.dir, density)
            assertTrue(
                obstacles.isBoardConnected(settings.gridWidth, settings.gridHeight, obstacles.list),
                "Generated obstacle board #" .. trial .. " must remain 100% connected"
            )
            -- Verify no obstacle spawns on snake or within safety zone around head
            for _, o in ipairs(obstacles.list) do
                assertTrue(not utils.checkCollision(o.x, o.y, s.body), "Obstacle must never spawn on snake")
                assertTrue(math.abs(o.x - s:getHead().x) + math.abs(o.y - s:getHead().y) > 4, "Obstacle must respect head safety zone")
            end
        end
    end)

    -- 7. Food spawning handles full board cleanly (returns false instead of infinite loop)
    runTest("Food spawning avoids all occupied cells and returns false on full board", function()
        local fakeSnake = {}
        for y = 1, settings.gridHeight do
            for x = 1, settings.gridWidth do
                table.insert(fakeSnake, { x = x, y = y })
            end
        end
        -- Leave exactly 1 cell free at the end
        local lastFree = table.remove(fakeSnake)
        food.items = {}
        local spawned = food.spawn("normal", fakeSnake, {}, 0)
        assertEq(spawned, true, "Should spawn in the single remaining free cell")
        assertEq(food.items[1].x, lastFree.x, "Spawned food X must match only free cell")
        assertEq(food.items[1].y, lastFree.y, "Spawned food Y must match only free cell")

        -- Now board is 100% full -> must return false cleanly
        local fullSpawn = food.spawn("normal", fakeSnake, {}, 0)
        assertEq(fullSpawn, false, "Full board must return false without hanging")
    end)

    print(string.format("\nSNAKEVERSE Phase 2 Tests Complete: %d passed, %d failed.", passed, failed))
    return failed == 0
end

if not (love and love.load) then
    local ok = M.runAll()
    if not ok then os.exit(1) end
end

return M
