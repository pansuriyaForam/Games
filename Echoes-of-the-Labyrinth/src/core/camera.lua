-- Simple 2D follow camera that centers small mazes and smoothly tracks the player in large mazes.
-- Keeping camera logic separate from maze/player rendering makes both easier to test and maintain.

local Camera = {}
Camera.__index = Camera

function Camera.new(followSpeed)
    return setmetatable({
        x = 0,
        y = 0,
        followSpeed = followSpeed or 10
    }, Camera)
end

-- Snap immediately to a target (useful right after spawning or restarting a maze)
function Camera:snapTo(targetX, targetY, worldWidth, worldHeight, viewWidth, viewHeight)
    self.x, self.y = self:computeClampedPosition(targetX, targetY, worldWidth, worldHeight, viewWidth, viewHeight)
end

-- Smoothly move toward the target using exponential interpolation (frame-rate independent)
function Camera:follow(targetX, targetY, dt, worldWidth, worldHeight, viewWidth, viewHeight)
    local desiredX, desiredY = self:computeClampedPosition(targetX, targetY, worldWidth, worldHeight, viewWidth, viewHeight)
    local blend = 1 - math.exp(-self.followSpeed * dt)
    self.x = self.x + (desiredX - self.x) * blend
    self.y = self.y + (desiredY - self.y) * blend
end

-- Clamp camera so it never shows empty void past the maze walls; center the maze if smaller than the window
function Camera:computeClampedPosition(targetX, targetY, worldWidth, worldHeight, viewWidth, viewHeight)
    local camX, camY

    if worldWidth <= viewWidth then
        camX = (worldWidth - viewWidth) / 2
    else
        camX = targetX - viewWidth / 2
        if camX < 0 then camX = 0 end
        if camX > worldWidth - viewWidth then camX = worldWidth - viewWidth end
    end

    if worldHeight <= viewHeight then
        camY = (worldHeight - viewHeight) / 2
    else
        camY = targetY - viewHeight / 2
        if camY < 0 then camY = 0 end
        if camY > worldHeight - viewHeight then camY = worldHeight - viewHeight end
    end

    return camX, camY
end

function Camera:attach()
    love.graphics.push()
    love.graphics.translate(-math.floor(self.x + 0.5), -math.floor(self.y + 0.5))
end

function Camera:detach()
    love.graphics.pop()
end

return Camera
