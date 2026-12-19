-- Player Entity & Movement/Collision Module
-- Refactored from the original player.lua.
-- Fixes:
--   1. Normalizes diagonal input vectors so diagonal speed equals cardinal speed.
--   2. Resolves X and Y movement independently so pressing diagonally against a wall
--      slides smoothly along the open axis instead of stopping dead.
--   3. Removes global coupling to Maze (Maze is passed in explicitly) and derives spawn
--      directly from maze:cellToWorldCenter(maze.spawn.x, maze.spawn.y).

local Player = {}
Player.__index = Player

function Player.new(maze, playerConfig)
    local cfg = playerConfig or {}
    local startX, startY = maze:cellToWorldCenter(maze.spawn.x, maze.spawn.y)

    return setmetatable({
        x      = startX,
        y      = startY,
        speed  = cfg.speed or 210,
        radius = cfg.radius or 12,
        facing = { x = 1, y = 0 }
    }, Player)
end

function Player:resetToSpawn(maze)
    self.x, self.y = maze:cellToWorldCenter(maze.spawn.x, maze.spawn.y)
    self.facing = { x = 1, y = 0 }
end

-- Check whether all 4 corners of the player's square hitbox at (testX, testY) lie on walkable tiles
function Player:canOccupy(testX, testY, maze)
    local r = self.radius
    -- Small epsilon prevents floating-point rounding right on a tile edge from false-colliding
    local eps = 0.001

    local leftCol   = math.floor((testX - r + eps) / maze.cellSize) + 1
    local rightCol  = math.floor((testX + r - eps) / maze.cellSize) + 1
    local topRow    = math.floor((testY - r + eps) / maze.cellSize) + 1
    local bottomRow = math.floor((testY + r - eps) / maze.cellSize) + 1

    return maze:isWalkable(leftCol, topRow)
       and maze:isWalkable(rightCol, topRow)
       and maze:isWalkable(leftCol, bottomRow)
       and maze:isWalkable(rightCol, bottomRow)
end

-- Pure movement function (accepts input vector dx, dy so it is 100% unit-testable without keyboard state)
function Player:moveByInput(dx, dy, dt, maze)
    if dx == 0 and dy == 0 then
        return
    end

    -- Normalize diagonal movement so moving diagonally is not sqrt(2) times faster
    local len = math.sqrt(dx * dx + dy * dy)
    local nx = dx / len
    local ny = dy / len
    self.facing.x = nx
    self.facing.y = ny

    local stepX = nx * self.speed * dt
    local stepY = ny * self.speed * dt

    -- Resolve X axis first, then Y axis independently -> enables smooth wall sliding!
    local candidateX = self.x + stepX
    if self:canOccupy(candidateX, self.y, maze) then
        self.x = candidateX
    end

    local candidateY = self.y + stepY
    if self:canOccupy(self.x, candidateY, maze) then
        self.y = candidateY
    end
end

-- Read LÖVE2D keyboard state and forward to moveByInput
function Player:update(dt, maze)
    local dx, dy = 0, 0
    if love.keyboard.isDown("up", "w")    then dy = dy - 1 end
    if love.keyboard.isDown("down", "s")  then dy = dy + 1 end
    if love.keyboard.isDown("left", "a")  then dx = dx - 1 end
    if love.keyboard.isDown("right", "d") then dx = dx + 1 end

    self:moveByInput(dx, dy, dt, maze)
end

-- Clean Phase 2 player rendering
function Player:draw(colors)
    -- Soft outer ring
    love.graphics.setColor(colors.player[1], colors.player[2], colors.player[3], 0.22)
    love.graphics.circle("fill", self.x, self.y, self.radius + 4)

    -- Main body
    love.graphics.setColor(colors.player)
    love.graphics.circle("fill", self.x, self.y, self.radius)

    -- Small facing indicator dot so movement direction is clear
    love.graphics.setColor(1, 1, 1, 0.85)
    love.graphics.circle("fill", self.x + self.facing.x * (self.radius * 0.48), self.y + self.facing.y * (self.radius * 0.48), 2.8)

    love.graphics.setColor(1, 1, 1, 1)
end

return Player
