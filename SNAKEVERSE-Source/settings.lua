-- SNAKEVERSE configuration, modes, and themes
local settings = {
    virtualWidth = 960,
    virtualHeight = 680,
    hudHeight = 96,
    gridSize = 30,
    gridWidth = 26,
    gridHeight = 18,
    boardOffsetX = 90,
    boardOffsetY = 112,

    modes = {
        easy = {
            id = "easy",
            label = "EASY",
            baseSpeed = 0.165,
            minSpeed = 0.095,
            speedStep = 0.006,
            obstacleStart = 3,
            victoryLevel = 10
        },
        normal = {
            id = "normal",
            label = "NORMAL",
            baseSpeed = 0.130,
            minSpeed = 0.072,
            speedStep = 0.006,
            obstacleStart = 2,
            victoryLevel = 10
        },
        hard = {
            id = "hard",
            label = "HARD",
            baseSpeed = 0.098,
            minSpeed = 0.056,
            speedStep = 0.005,
            obstacleStart = 1,
            victoryLevel = 10
        },
        endless = {
            id = "endless",
            label = "ENDLESS",
            baseSpeed = 0.128,
            minSpeed = 0.054,
            speedStep = 0.005,
            obstacleStart = 2,
            victoryLevel = 9999
        }
    },

    modeOrder = { "easy", "normal", "hard", "endless" },

    themes = {
        midnight = {
            name = "Midnight Neon",
            bg = { 0.02, 0.03, 0.07 },
            board = { 0.025, 0.04, 0.095 },
            grid = { 0.0, 0.9, 1.0, 0.07 },
            border = { 0.0, 0.9, 1.0, 0.55 }
        },
        cyber = {
            name = "Cyber Grid",
            bg = { 0.03, 0.02, 0.08 },
            board = { 0.045, 0.025, 0.11 },
            grid = { 0.71, 0.30, 1.0, 0.09 },
            border = { 0.71, 0.30, 1.0, 0.6 }
        },
        cosmos = {
            name = "Deep Space",
            bg = { 0.015, 0.035, 0.065 },
            board = { 0.02, 0.045, 0.085 },
            grid = { 0.0, 1.0, 0.53, 0.06 },
            border = { 0.0, 1.0, 0.53, 0.5 }
        }
    },

    themeOrder = { "midnight", "cyber", "cosmos" }
}

return settings
