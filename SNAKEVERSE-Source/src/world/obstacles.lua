-- Safe level-based obstacle generator with BFS connectivity verification.
-- Supports optional custom gridW / gridH for restricted-space challenges.

local settings = require("settings")
local utils    = require("src.core.utils")

local obstacles = {
    list = {}
}

local CARDINAL_DIRS = {
    { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 }
}

function obstacles.reset()
    obstacles.list = {}
end

function obstacles.isBoardConnected(gridW, gridH, obstacleList)
    local blocked = {}
    local obstacleCount = 0
    for _, o in ipairs(obstacleList or {}) do
        local key = o.x .. "," .. o.y
        if not blocked[key] then
            blocked[key] = true
            obstacleCount = obstacleCount + 1
        end
    end

    local totalOpen = (gridW * gridH) - obstacleCount
    if totalOpen <= 1 then return true end

    local startX, startY = nil, nil
    for y = 1, gridH do
        for x = 1, gridW do
            if not blocked[x .. "," .. y] then
                startX, startY = x, y
                break
            end
        end
        if startX then break end
    end

    if not startX then return false end

    local queue = { { x = startX, y = startY } }
    local head = 1
    local visited = { [startX .. "," .. startY] = true }
    local visitedCount = 1

    while head <= #queue do
        local curr = queue[head]
        head = head + 1

        for _, d in ipairs(CARDINAL_DIRS) do
            local nx, ny = curr.x + d[1], curr.y + d[2]
            if nx >= 1 and nx <= gridW and ny >= 1 and ny <= gridH then
                local key = nx .. "," .. ny
                if not blocked[key] and not visited[key] then
                    visited[key] = true
                    visitedCount = visitedCount + 1
                    table.insert(queue, { x = nx, y = ny })
                end
            end
        end
    end

    return visitedCount == totalOpen
end

local function isInForwardCorridor(x, y, snakeHead, snakeDir, length)
    if not snakeHead or not snakeDir then return false end
    for step = 1, length do
        if snakeHead.x + snakeDir.x * step == x and snakeHead.y + snakeDir.y * step == y then
            return true
        end
    end
    return false
end

function obstacles.generateForLevel(level, modeCfg, snakeBody, foods, snakeDir, maxOverride, gridW, gridH)
    if not maxOverride and level < modeCfg.obstacleStart then return end

    local perLevel = (modeCfg and modeCfg.id == "hard") and 3 or 2
    local target = maxOverride or math.min(18, (level - modeCfg.obstacleStart + 1) * perLevel)
    if target <= 0 then return end

    local head = snakeBody and snakeBody[1] or nil
    local gw = gridW or settings.gridWidth
    local gh = gridH or settings.gridHeight

    local attempts = 0
    local maxAttempts = math.max(160, target * 20)

    while #obstacles.list < target and attempts < maxAttempts do
        attempts = attempts + 1
        local x = utils.randInt(2, gw - 1)
        local y = utils.randInt(2, gh - 1)

        local isBlocked = utils.checkCollision(x, y, snakeBody)
            or utils.checkCollision(x, y, obstacles.list)
            or utils.checkCollision(x, y, foods)

        if not isBlocked and head then
            local manhattan = math.abs(x - head.x) + math.abs(y - head.y)
            if manhattan <= 4 or isInForwardCorridor(x, y, head, snakeDir, 5) then
                isBlocked = true
            end
        end

        if not isBlocked then
            local adj = 0
            for _, o in ipairs(obstacles.list) do
                if math.abs(o.x - x) + math.abs(o.y - y) == 1 then
                    adj = adj + 1
                end
            end

            if adj < 2 then
                local candidate = { x = x, y = y }
                table.insert(obstacles.list, candidate)
                if not obstacles.isBoardConnected(gw, gh, obstacles.list) then
                    table.remove(obstacles.list)
                end
            end
        end
    end
end

function obstacles.draw()
    local bx = settings.boardOffsetX
    local by = settings.boardOffsetY
    local gs = settings.gridSize

    for _, o in ipairs(obstacles.list) do
        local x = bx + (o.x - 1) * gs + 2
        local y = by + (o.y - 1) * gs + 2
        local s = gs - 4
        love.graphics.setColor(0.09, 0.12, 0.23, 1)
        love.graphics.rectangle("fill", x, y, s, s, 5, 5)
        love.graphics.setColor(0.71, 0.30, 1.0, 0.78)
        love.graphics.setLineWidth(1.6)
        love.graphics.rectangle("line", x, y, s, s, 5, 5)
        love.graphics.setColor(0.71, 0.30, 1.0, 0.24)
        love.graphics.rectangle("fill", x + 4, y + 4, s - 8, s - 8, 3, 3)
    end
    love.graphics.setColor(1, 1, 1, 1)
end

return obstacles
