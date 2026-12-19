-- Automated Phase 3 Test Suite (Desktop Display, Transitions, Keyboard Focus Navigation, Save Compatibility)
-- Runs headless with `lua tests/phase3_tests.lua` or inside LÖVE2D via `love . --test`.

local display    = require("src.core.display")
local transition = require("src.core.transition")
local Components = require("src.ui.components")
local storage    = require("storage")

local M = {}

local function assertTrue(cond, msg)
    if not cond then error("ASSERTION FAILED: " .. tostring(msg), 2) end
end

local function assertEq(actual, expected, msg)
    if actual ~= expected then
        error(string.format("ASSERTION FAILED: %s (expected %s, got %s)", tostring(msg), tostring(expected), tostring(actual)), 2)
    end
end

local function assertNear(actual, expected, tol, msg)
    if math.abs(actual - expected) > (tol or 1e-3) then
        error(string.format("ASSERTION FAILED: %s (expected %.4f, got %.4f)", tostring(msg), expected, actual), 2)
    end
end

function M.runAll()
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

    -- 1. Fade transition lifecycle
    runTest("Transition fades out, invokes midpoint callback once, and fades back in", function()
        transition.reset()
        local swapped = 0
        transition.start(function() swapped = swapped + 1 end, 0.2)
        assertEq(transition.active, true, "Transition must be active")
        assertEq(transition.phase, "out", "Initial phase must be out")

        transition.update(0.1)
        assertEq(swapped, 0, "Callback must not fire before peak alpha")
        assertNear(transition.alpha, 0.5, 0.01, "Alpha should be ~0.5 halfway out")

        transition.update(0.15)
        assertEq(swapped, 1, "Midpoint callback must fire exactly once")
        assertEq(transition.phase, "in", "Phase must switch to in after midpoint")

        transition.update(0.25)
        assertEq(transition.active, false, "Transition must finish cleanly")
        assertNear(transition.alpha, 0, 0.001, "Alpha must return to 0")
    end)

    -- 2. Keyboard & mouse focus navigation
    runTest("Keyboard focus wraps cleanly and mouse hover/hitTest syncs focus", function()
        Components.beginScreen(true)
        Components.registerButton("btn_a", 10, 10, 100, 30, "A")
        Components.registerButton("btn_b", 10, 50, 100, 30, "B")
        Components.registerButton("btn_c", 10, 90, 100, 30, "C")

        assertEq(Components.getFocusedId(), "btn_a", "Initial focus must be first button")
        assertEq(Components.moveFocus(1), "btn_b", "Next focus should move to btn_b")
        assertEq(Components.moveFocus(1), "btn_c", "Next focus should move to btn_c")
        assertEq(Components.moveFocus(1), "btn_a", "Moving past last button must wrap to first")
        assertEq(Components.moveFocus(-1), "btn_c", "Moving before first button must wrap to last")

        local hit = Components.hitTest(50, 60)
        assertEq(hit, "btn_b", "hitTest inside btn_b must return btn_b")
        assertEq(Components.getFocusedId(), "btn_b", "hitTest must sync keyboard focus to clicked button")
    end)

    -- 3. Responsive viewport scaling & virtual scissor mapping across desktop resolutions
    runTest("Display viewport scaling and virtual scissor map cleanly across aspect ratios", function()
        -- 16:9 1920x1080 desktop
        display.updateViewport(1920, 1080)
        assertNear(display.scale, 1080 / 680, 0.001, "1920x1080 scale should fit height")
        assertTrue(display.offsetX > 0, "16:9 wider than 960x680 should pillarbox horizontally")
        assertNear(display.offsetY, 0, 0.001, "16:9 vertical offset should be 0")

        local sx, sy, sw, sh = display.virtualRectToScreen(100, 100, 400, 80)
        assertTrue(sx > 100 and sw > 400 and sh > 80, "Scissor rect must scale into screen pixels")

        -- Round-trip screen -> virtual conversion
        local vx, vy = display.toVirtual(display.offsetX + 200 * display.scale, display.offsetY + 150 * display.scale)
        assertNear(vx, 200, 0.01, "Virtual X round-trip")
        assertNear(vy, 150, 0.01, "Virtual Y round-trip")
    end)

    -- 4. Save schema backward compatibility (v1 save merges new desktop fields cleanly)
    runTest("Old v1 save merges desktop fullscreen, resolution, and stats defaults without data loss", function()
        local oldV1Save = {
            bestScore = 420,
            totalPoints = 1250,
            selectedSkin = "gold",
            achievements = { first_bite = true },
            settings = { mode = "hard", musicOn = false }
        }
        local merged = storage.mergeDefaults(oldV1Save, storage.defaultData())
        assertEq(merged.bestScore, 420, "Existing bestScore must be preserved")
        assertEq(merged.selectedSkin, "gold", "Existing selectedSkin must be preserved")
        assertEq(merged.settings.mode, "hard", "Existing mode must be preserved")
        assertEq(merged.settings.musicOn, false, "Existing musicOn=false must not be overwritten")
        assertEq(merged.settings.fullscreen, false, "New fullscreen default must be added")
        assertEq(merged.settings.resolutionIndex, 1, "New resolutionIndex default must be added")
        assertEq(merged.stats.gamesPlayed, 0, "New stats table must be initialized")
    end)

    print(string.format("\nSNAKEVERSE Phase 3 Tests Complete: %d passed, %d failed.", passed, failed))
    return failed == 0
end

if not (love and love.load) then
    local ok = M.runAll()
    if not ok then os.exit(1) end
end

return M
