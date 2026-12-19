-- Central configuration for Echoes of the Labyrinth
-- Keeping all tunable constants in one place eliminates hardcoded values across modules.

local Config = {
    -- Tile size in pixels (used consistently by maze, player, and camera)
    cellSize = 40,

    -- Maximum delta-time step (seconds) to prevent wall tunneling during window drags or lag spikes
    maxDeltaTime = 0.05,

    -- Maze presets (odd width & height ensure symmetric 1-tile outer walls with DFS step-2 carving)
    mazePresets = {
        small  = { name = "Small",  width = 15, height = 11, braidFactor = 0.00 },
        medium = { name = "Medium", width = 21, height = 15, braidFactor = 0.05 },
        large  = { name = "Large",  width = 31, height = 21, braidFactor = 0.10 }
    },
    defaultPreset = "medium",

    -- Player movement and hitbox configuration
    player = {
        speed = 210,        -- Pixels per second (same in cardinal and diagonal directions)
        radius = 12         -- Half-width of the player's collision box (must be < cellSize / 2)
    },

    -- Camera smoothing factor (higher = snappier follow)
    camera = {
        followSpeed = 10
    },

    -- Minimal readable palette for Phase 2 (visual polish comes in Phase 6)
    colors = {
        background = { 0.06, 0.07, 0.11 },
        wall       = { 0.16, 0.19, 0.28 },
        wallBorder = { 0.24, 0.29, 0.42 },
        floor      = { 0.10, 0.12, 0.18 },
        spawn      = { 0.20, 0.55, 0.90 },
        goal       = { 0.18, 0.85, 0.55 },
        player     = { 0.92, 0.30, 0.38 },
        text       = { 0.94, 0.96, 1.00 },
        textMuted  = { 0.64, 0.70, 0.82 }
    }
}

return Config
