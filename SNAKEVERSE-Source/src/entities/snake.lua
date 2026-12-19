-- Instantiable Snake Class (src/entities/snake.lua)
-- Refactored from a singleton module into an object-oriented Lua class using metatables.
-- Why? Both the human player and future Phase 5 AI opponent snakes can now be created via
-- Snake.new(...) and share identical movement, collision, interpolation, rendering, and abilities.
-- Notice that keyboard input is NOT hardcoded here — controllers call snake:queueDirection(dx, dy).

local settings = require("settings")
local utils    = require("src.core.utils")
local skins    = require("skins")

local Snake = {}
Snake.__index = Snake

-- Create a brand-new Snake instance
-- options (optional): { startX, startY, startLength, dir, id, gridWidth, gridHeight }
function Snake.new(options)
    local opts = options or {}
    local self = setmetatable({
        id          = opts.id or "player",
        gridWidth   = opts.gridWidth or settings.gridWidth,
        gridHeight  = opts.gridHeight or settings.gridHeight,
        startX      = opts.startX or 6,
        startY      = opts.startY or math.floor((opts.gridHeight or settings.gridHeight) / 2),
        startLength = opts.startLength or 3,
        startDir    = opts.dir or { x = 1, y = 0 },
        body        = {},
        prevBody    = {},
        dir         = { x = 1, y = 0 },
        inputQueue  = {},
        growPending = 0,
        moveTimer   = 0,
        blinkTimer  = 2.5,
        alive       = true,
        abilities   = {}
    }, Snake)

    self:reset()
    return self
end

function Snake:reset()
    self.dir = { x = self.startDir.x, y = self.startDir.y }
    self.body = {}
    self.prevBody = {}

    for i = 0, self.startLength - 1 do
        local seg = {
            x = self.startX - self.dir.x * i,
            y = self.startY - self.dir.y * i
        }
        table.insert(self.body, seg)
        table.insert(self.prevBody, { x = seg.x, y = seg.y })
    end

    self.inputQueue  = {}
    self.growPending = 0
    self.moveTimer   = 0
    self.blinkTimer  = 2.5
    self.alive       = true
    self.abilities   = {
        shield     = false,
        invuln     = 0,
        magnet     = 0,
        slowMo     = 0,
        speedBoost = 0,
        slowFood   = 0
    }
end

-- Controller-agnostic 2-slot direction queue.
-- Prevents both 180-degree self-reversal and dropped rapid turns within a single tick.
function Snake:queueDirection(dx, dy)
    -- Only accept cardinal unit vectors
    if math.abs(dx) + math.abs(dy) ~= 1 then return false end

    local last = #self.inputQueue > 0 and self.inputQueue[#self.inputQueue] or self.dir
    if (dx == last.x and dy == last.y) or (dx == -last.x and dy == -last.y) then
        return false
    end

    if #self.inputQueue < 2 then
        table.insert(self.inputQueue, { x = dx, y = dy })
    else
        self.inputQueue[2] = { x = dx, y = dy }
    end
    return true
end

function Snake:getHead()
    return self.body[1]
end

function Snake:getCurrentStepDuration(modeCfg, level)
    local step = math.max(modeCfg.minSpeed, modeCfg.baseSpeed - (level - 1) * modeCfg.speedStep)
    if self.abilities.speedBoost > 0 then step = step * 0.72 end
    if self.abilities.slowFood > 0 then step = step * 1.38 end
    if self.abilities.slowMo > 0 then step = step * 1.55 end
    return math.max(0.048, step)
end

function Snake:updateTimers(dt)
    self.blinkTimer = self.blinkTimer - dt
    if self.blinkTimer <= -0.14 then
        self.blinkTimer = 2.4 + utils.randFloat() * 2.6
    end
    for _, k in ipairs({ "invuln", "magnet", "slowMo", "speedBoost", "slowFood" }) do
        if self.abilities[k] > 0 then
            self.abilities[k] = math.max(0, self.abilities[k] - dt)
        end
    end
end

-- Check if (x, y) collides with any snake in otherSnakes
local function collidesWithOtherSnakes(x, y, selfSnake, otherSnakes)
    if not otherSnakes then return false end
    for _, other in ipairs(otherSnakes) do
        if other ~= selfSnake and other.alive and utils.checkCollision(x, y, other.body, false) then
            return true
        end
    end
    return false
end

-- Find food index at (x, y)
local function findFoodIndex(x, y, foodItems)
    for i, f in ipairs(foodItems or {}) do
        if f.x == x and f.y == y then
            return i
        end
    end
    return nil
end

-- Pull nearby food 1 step toward this snake's head while NEVER moving food onto
-- obstacles, other foods, out-of-bounds cells, or ANY snake body segment.
function Snake:applyMagnet(foodItems, obstacleList, otherSnakes)
    if self.abilities.magnet <= 0 or #self.body == 0 then return end
    local head = self.body[1]

    for _, f in ipairs(foodItems or {}) do
        local dx = head.x - f.x
        local dy = head.y - f.y
        local dist = math.abs(dx) + math.abs(dy)

        -- Pull food within Manhattan distance [2..5] so it glides right next to the head
        if dist > 1 and dist <= 5 then
            local candidates = {}
            if math.abs(dx) >= math.abs(dy) then
                if dx ~= 0 then table.insert(candidates, { x = f.x + (dx > 0 and 1 or -1), y = f.y }) end
                if dy ~= 0 then table.insert(candidates, { x = f.x, y = f.y + (dy > 0 and 1 or -1) }) end
            else
                if dy ~= 0 then table.insert(candidates, { x = f.x, y = f.y + (dy > 0 and 1 or -1) }) end
                if dx ~= 0 then table.insert(candidates, { x = f.x + (dx > 0 and 1 or -1), y = f.y }) end
            end

            for _, cand in ipairs(candidates) do
                local inBounds = cand.x >= 1 and cand.x <= self.gridWidth and cand.y >= 1 and cand.y <= self.gridHeight
                local blocked = (not inBounds)
                    or utils.checkCollision(cand.x, cand.y, obstacleList)
                    or utils.checkCollision(cand.x, cand.y, self.body)
                    or collidesWithOtherSnakes(cand.x, cand.y, self, otherSnakes)

                if not blocked then
                    for _, otherFood in ipairs(foodItems) do
                        if otherFood ~= f and otherFood.x == cand.x and otherFood.y == cand.y then
                            blocked = true
                            break
                        end
                    end
                end

                if not blocked then
                    f.x, f.y = cand.x, cand.y
                    break
                end
            end
        end
    end
end

-- Advance the snake by one grid cell.
-- Returns: { died = bool, shieldSaved = bool, wrapped = bool, eatenFood = table|nil }
function Snake:step(foodItems, obstacleList, otherSnakes)
    if not self.alive then
        return { died = true }
    end

    self.prevBody = {}
    for i, seg in ipairs(self.body) do
        self.prevBody[i] = { x = seg.x, y = seg.y }
    end

    if #self.inputQueue > 0 then
        self.dir = table.remove(self.inputQueue, 1)
    end

    local head = self.body[1]
    local nx = head.x + self.dir.x
    local ny = head.y + self.dir.y

    local hitWall = nx < 1 or nx > self.gridWidth or ny < 1 or ny > self.gridHeight
    local willEatIdx = (not hitWall) and findFoodIndex(nx, ny, foodItems) or nil

    -- Tail-safe self-collision: if we are NOT growing on this tick, the tail vacates its cell
    local ignoreTail = (willEatIdx == nil) and (self.growPending == 0)
    local hitSelf   = (not hitWall) and utils.checkCollision(nx, ny, self.body, ignoreTail)
    local hitObs    = (not hitWall) and utils.checkCollision(nx, ny, obstacleList)
    local hitOther  = (not hitWall) and collidesWithOtherSnakes(nx, ny, self, otherSnakes)

    local shieldSaved = false
    local wrapped = false

    if hitWall or hitSelf or hitObs or hitOther then
        if self.abilities.invuln > 0 and not hitWall then
            -- Phase safely through obstacles/bodies during post-shield invulnerability
        elseif self.abilities.shield then
            self.abilities.shield = false
            self.abilities.invuln = 1.6
            shieldSaved = true

            if hitWall then
                wrapped = true
                if nx < 1 then nx = self.gridWidth
                elseif nx > self.gridWidth then nx = 1 end
                if ny < 1 then ny = self.gridHeight
                elseif ny > self.gridHeight then ny = 1 end

                -- Re-check food on the wrapped destination cell so edge food is never skipped!
                willEatIdx = findFoodIndex(nx, ny, foodItems)
                -- Note: invuln = 1.6 also protects the snake if the wrapped cell holds an obstacle or body
            end
        else
            self.alive = false
            return { died = true }
        end
    end

    table.insert(self.body, 1, { x = nx, y = ny })

    local eatenFood = nil
    if willEatIdx then
        eatenFood = table.remove(foodItems, willEatIdx)
    end

    if self.growPending > 0 then
        self.growPending = self.growPending - 1
    else
        table.remove(self.body)
    end

    self:applyMagnet(foodItems, obstacleList, otherSnakes)

    return {
        died        = false,
        shieldSaved = shieldSaved,
        wrapped     = wrapped,
        eatenFood   = eatenFood
    }
end

function Snake:draw(skin, animTime, interp, animIntensity)
    local bx = settings.boardOffsetX
    local by = settings.boardOffsetY
    local gs = settings.gridSize
    local n = #self.body
    if n == 0 then return end

    if self.abilities.magnet > 0 then
        local hx = bx + (self.body[1].x - 0.5) * gs
        local hy = by + (self.body[1].y - 0.5) * gs
        love.graphics.setColor(1.0, 0.55, 0.14, 0.25 + math.sin(animTime * 8) * 0.1)
        love.graphics.setLineWidth(1.8)
        love.graphics.circle("line", hx, hy, gs * 3.1)
    end

    local invulnBlink = self.abilities.invuln > 0 and (math.floor(animTime * 16) % 2 == 0)
    local alpha = invulnBlink and 0.55 or 1.0

    for i = n, 1, -1 do
        local cur = self.body[i]
        local prev = self.prevBody[math.min(i, #self.prevBody)] or cur
        local wrapJump = math.abs(cur.x - prev.x) > 1 or math.abs(cur.y - prev.y) > 1
        local ix = wrapJump and cur.x or utils.lerp(prev.x, cur.x, interp)
        local iy = wrapJump and cur.y or utils.lerp(prev.y, cur.y, interp)

        local pad = (i == 1) and 1.5 or ((i == n) and 4.0 or 2.4)
        local x = bx + (ix - 1) * gs + pad
        local y = by + (iy - 1) * gs + pad
        local s = gs - pad * 2
        local col = skins.getSegmentColor(skin, i, n, animTime)

        if animIntensity ~= "low" then
            love.graphics.setColor(skin.glow[1], skin.glow[2], skin.glow[3], (i == 1 and 0.28 or 0.14) * alpha)
            love.graphics.rectangle("fill", x - 3, y - 3, s + 6, s + 6, 8, 8)
        end

        love.graphics.setColor(col[1], col[2], col[3], alpha)
        local rad = (i == 1) and (s * 0.36) or (s * 0.30)
        love.graphics.rectangle("fill", x, y, s, s, rad, rad)

        if skin.circuit and i > 1 then
            love.graphics.setColor(0.02, 0.06, 0.10, 0.55 * alpha)
            love.graphics.setLineWidth(1.2)
            love.graphics.rectangle("line", x + s * 0.28, y + s * 0.28, s * 0.44, s * 0.44)
        end

        if i == 1 and self.abilities.shield then
            local cx = bx + (ix - 0.5) * gs
            local cy = by + (iy - 0.5) * gs
            love.graphics.setColor(0.0, 0.90, 1.0, 0.9)
            love.graphics.setLineWidth(2.2)
            love.graphics.circle("line", cx, cy, gs * 0.62)
        end

        if i == 1 then
            local cx = bx + (ix - 0.5) * gs
            local cy = by + (iy - 0.5) * gs
            local fwd = gs * 0.16
            local side = gs * 0.21
            local e1x = cx + self.dir.x * fwd - self.dir.y * side
            local e1y = cy + self.dir.y * fwd + self.dir.x * side
            local e2x = cx + self.dir.x * fwd + self.dir.y * side
            local e2y = cy + self.dir.y * fwd - self.dir.x * side
            local eyeR = gs * 0.12

            love.graphics.setColor(1, 1, 1, alpha)
            if self.blinkTimer < 0 then
                love.graphics.rectangle("fill", e1x - eyeR, e1y - 1, eyeR * 2, 2)
                love.graphics.rectangle("fill", e2x - eyeR, e2y - 1, eyeR * 2, 2)
            else
                love.graphics.circle("fill", e1x, e1y, eyeR)
                love.graphics.circle("fill", e2x, e2y, eyeR)
                love.graphics.setColor(skin.eye[1], skin.eye[2], skin.eye[3], alpha)
                local pOff = eyeR * 0.35
                love.graphics.circle("fill", e1x + self.dir.x * pOff, e1y + self.dir.y * pOff, eyeR * 0.52)
                love.graphics.circle("fill", e2x + self.dir.x * pOff, e2y + self.dir.y * pOff, eyeR * 0.52)
            end
        end
    end

    love.graphics.setColor(1, 1, 1, 1)
end

return Snake
