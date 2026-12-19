-- Procedural Maze Generator & Grid Query Module
-- Refactored from the original iterative DFS recursive-backtracker in maze.lua.
-- Fixes:
--   1. Enforces odd dimensions so outer walls are always 1 tile thick on all four sides.
--   2. Uses Breadth-First Search (BFS) from spawn to guarantee solvability and place the exit
--      at a meaningful distance (never on top of or adjacent to the player).
--   3. Removes global dependencies on Player and removes per-frame font allocation.

local Maze = {}
Maze.__index = Maze

-- Tile constants (preserving original 1 = wall, 0 = open floor convention)
Maze.FLOOR = 0
Maze.WALL  = 1

local CARDINAL_DIRS = {
    { dx =  1, dy =  0 },
    { dx = -1, dy =  0 },
    { dx =  0, dy =  1 },
    { dx =  0, dy = -1 }
}

-- Helper: returns a random integer in [minVal, maxVal], working both inside LÖVE2D and standalone Lua tests
local function randInt(minVal, maxVal)
    if love and love.math and love.math.random then
        return love.math.random(minVal, maxVal)
    end
    return math.random(minVal, maxVal)
end

-- Helper: guarantees an odd dimension >= 5 so DFS carving with step 2 keeps clean 1-tile outer walls
local function ensureOddDimension(n)
    n = math.max(5, math.floor(n))
    if n % 2 == 0 then
        n = n + 1
    end
    return n
end

-- Create and immediately generate a new Maze instance
function Maze.new(width, height, cellSize, braidFactor)
    local self = setmetatable({
        width       = ensureOddDimension(width or 21),
        height      = ensureOddDimension(height or 15),
        cellSize    = cellSize or 40,
        braidFactor = braidFactor or 0.0,
        grid        = {},
        spawn       = { x = 2, y = 2 },
        goal        = { x = 2, y = 2 },
        distanceMap = {} -- Shortest BFS step count from spawn to every reachable cell
    }, Maze)

    self:generate()
    return self
end

-- Check whether a grid coordinate (x, y) is within the maze bounds
function Maze:isInside(x, y)
    return x >= 1 and x <= self.width and y >= 1 and y <= self.height
end

-- Check whether a grid coordinate (x, y) is walkable floor
function Maze:isWalkable(x, y)
    if not self:isInside(x, y) then
        return false
    end
    return self.grid[y][x] == Maze.FLOOR
end

-- Convert grid cell (x, y) to the pixel center of that tile
function Maze:cellToWorldCenter(gridX, gridY)
    return (gridX - 0.5) * self.cellSize, (gridY - 0.5) * self.cellSize
end

-- Convert pixel position (px, py) to 1-based grid cell coordinates
function Maze:worldToCell(px, py)
    return math.floor(px / self.cellSize) + 1, math.floor(py / self.cellSize) + 1
end

function Maze:getPixelWidth()
    return self.width * self.cellSize
end

function Maze:getPixelHeight()
    return self.height * self.cellSize
end

-- Generate a solvable maze using iterative DFS (recursive backtracker) + optional braiding + BFS goal placement
function Maze:generate()
    -- 1. Fill the entire grid with walls
    self.grid = {}
    for y = 1, self.height do
        self.grid[y] = {}
        for x = 1, self.width do
            self.grid[y][x] = Maze.WALL
        end
    end

    -- 2. Start carving from top-left interior cell (2, 2), leaving a 1-tile outer wall border
    self.spawn = { x = 2, y = 2 }
    self.grid[self.spawn.y][self.spawn.x] = Maze.FLOOR

    local stack = { { x = self.spawn.x, y = self.spawn.y } }
    local dirs = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }

    while #stack > 0 do
        local current = stack[#stack]
        local cx, cy = current.x, current.y

        -- Fisher-Yates shuffle of carving directions for unbiased maze randomness
        for i = #dirs, 2, -1 do
            local j = randInt(1, i)
            dirs[i], dirs[j] = dirs[j], dirs[i]
        end

        local carved = false
        for _, d in ipairs(dirs) do
            local nx, ny = cx + d[1] * 2, cy + d[2] * 2
            -- Keep carving strictly inside [2 .. width-1] x [2 .. height-1] so the border stays sealed
            if nx >= 2 and nx <= self.width - 1 and ny >= 2 and ny <= self.height - 1 and self.grid[ny][nx] == Maze.WALL then
                self.grid[cy + d[2]][cx + d[1]] = Maze.FLOOR
                self.grid[ny][nx] = Maze.FLOOR
                table.insert(stack, { x = nx, y = ny })
                carved = true
                break
            end
        end

        if not carved then
            table.remove(stack)
        end
    end

    -- 3. Optional braiding: open a small fraction of dead-end walls to create tactical loops
    if self.braidFactor > 0 then
        self:applyBraiding(self.braidFactor)
    end

    -- 4. Compute exact shortest-path distances from spawn using BFS and place the goal far away
    self.distanceMap = self:computeBFSDistances(self.spawn.x, self.spawn.y)
    self:placeDistantGoal()
end

-- Opens a percentage of dead-ends by removing one interior wall adjacent to another floor cell
function Maze:applyBraiding(factor)
    for y = 2, self.height - 1, 2 do
        for x = 2, self.width - 1, 2 do
            if self.grid[y][x] == Maze.FLOOR then
                local openNeighbors = 0
                local closedCandidates = {}
                for _, d in ipairs(CARDINAL_DIRS) do
                    local wx, wy = x + d.dx, y + d.dy
                    local nx, ny = x + d.dx * 2, y + d.dy * 2
                    if self:isWalkable(wx, wy) then
                        openNeighbors = openNeighbors + 1
                    elseif nx >= 2 and nx <= self.width - 1 and ny >= 2 and ny <= self.height - 1 then
                        table.insert(closedCandidates, { x = wx, y = wy })
                    end
                end
                -- A cell with only 1 open neighbor is a dead end
                if openNeighbors == 1 and #closedCandidates > 0 and (randInt(1, 100) / 100) <= factor then
                    local pick = closedCandidates[randInt(1, #closedCandidates)]
                    self.grid[pick.y][pick.x] = Maze.FLOOR
                end
            end
        end
    end
end

-- Breadth-First Search (BFS) from (startX, startY) returning a 2D table of shortest step counts
function Maze:computeBFSDistances(startX, startY)
    local dist = {}
    for y = 1, self.height do
        dist[y] = {}
    end

    if not self:isWalkable(startX, startY) then
        return dist
    end

    local queue = { { x = startX, y = startY } }
    local head = 1
    dist[startY][startX] = 0

    while head <= #queue do
        local curr = queue[head]
        head = head + 1
        local nextDist = dist[curr.y][curr.x] + 1

        for _, d in ipairs(CARDINAL_DIRS) do
            local nx, ny = curr.x + d.dx, curr.y + d.dy
            if self:isWalkable(nx, ny) and dist[ny][nx] == nil then
                dist[ny][nx] = nextDist
                table.insert(queue, { x = nx, y = ny })
            end
        end
    end

    return dist
end

-- Select the exit cell from the farthest 15% of reachable tiles so the goal is always meaningful & solvable
function Maze:placeDistantGoal()
    local maxDist = 0
    for y = 1, self.height do
        for x = 1, self.width do
            local d = self.distanceMap[y][x]
            if d and d > maxDist then
                maxDist = d
            end
        end
    end

    local threshold = math.max(1, math.floor(maxDist * 0.85))
    local candidates = {}
    for y = 1, self.height do
        for x = 1, self.width do
            local d = self.distanceMap[y][x]
            if d and d >= threshold and not (x == self.spawn.x and y == self.spawn.y) then
                table.insert(candidates, { x = x, y = y, dist = d })
            end
        end
    end

    if #candidates > 0 then
        local pick = candidates[randInt(1, #candidates)]
        self.goal = { x = pick.x, y = pick.y }
    else
        self.goal = { x = self.spawn.x, y = self.spawn.y }
    end
end

-- Explicit solvability check: returns (isSolvable, shortestSteps)
function Maze:isSolvable()
    local d = self.distanceMap[self.goal.y] and self.distanceMap[self.goal.y][self.goal.x]
    if d ~= nil and d > 0 then
        return true, d
    end
    return false, nil
end

-- Check if a circular entity at (px, py) with radius has reached the goal cell
function Maze:hasReachedGoal(px, py, radius)
    local gx, gy = self:cellToWorldCenter(self.goal.x, self.goal.y)
    local dx = px - gx
    local dy = py - gy
    local triggerRadius = (radius or 12) + self.cellSize * 0.25
    return (dx * dx + dy * dy) <= (triggerRadius * triggerRadius)
end

-- Clean, readable Phase 2 rendering (visual polish, lighting, and particles come in Phase 6)
function Maze:draw(colors)
    local cs = self.cellSize

    for y = 1, self.height do
        for x = 1, self.width do
            local px = (x - 1) * cs
            local py = (y - 1) * cs
            if self.grid[y][x] == Maze.WALL then
                love.graphics.setColor(colors.wall)
                love.graphics.rectangle("fill", px, py, cs, cs)
                love.graphics.setColor(colors.wallBorder)
                love.graphics.rectangle("line", px + 0.5, py + 0.5, cs - 1, cs - 1)
            else
                love.graphics.setColor(colors.floor)
                love.graphics.rectangle("fill", px, py, cs, cs)
            end
        end
    end

    -- Spawn marker
    local sx, sy = self:cellToWorldCenter(self.spawn.x, self.spawn.y)
    love.graphics.setColor(colors.spawn[1], colors.spawn[2], colors.spawn[3], 0.35)
    love.graphics.circle("fill", sx, sy, cs * 0.28)

    -- Exit / Goal tile
    local gx = (self.goal.x - 1) * cs
    local gy = (self.goal.y - 1) * cs
    love.graphics.setColor(colors.goal[1], colors.goal[2], colors.goal[3], 0.25)
    love.graphics.rectangle("fill", gx + 4, gy + 4, cs - 8, cs - 8, 6, 6)
    love.graphics.setColor(colors.goal)
    love.graphics.setLineWidth(3)
    love.graphics.rectangle("line", gx + 4, gy + 4, cs - 8, cs - 8, 6, 6)
    love.graphics.setLineWidth(1)

    love.graphics.setColor(1, 1, 1, 1)
end

return Maze
