local settings = require("settings")

local background = {
    stars = {},
    time = 0
}

function background.generateBackgroundStars()
    background.stars = {}
    local palette = {
        { 0.0, 1.0, 0.53 },
        { 0.0, 0.90, 1.0 },
        { 0.71, 0.30, 1.0 }
    }
    for i = 1, 70 do
        local col = palette[(i % 3) + 1]
        table.insert(background.stars, {
            x = love.math.random(0, settings.virtualWidth),
            y = love.math.random(0, settings.virtualHeight),
            size = love.math.random(10, 26) / 10,
            vx = love.math.random(-12, 12),
            vy = -love.math.random(8, 22),
            alpha = love.math.random(15, 45) / 100,
            color = col
        })
    end
end

function background.update(dt)
    background.time = background.time + dt
    for _, star in ipairs(background.stars) do
        star.x = star.x + star.vx * dt
        star.y = star.y + star.vy * dt
        if star.y < -8 then
            star.y = settings.virtualHeight + 8
            star.x = love.math.random(0, settings.virtualWidth)
        end
        if star.x < -8 then star.x = settings.virtualWidth + 8 end
        if star.x > settings.virtualWidth + 8 then star.x = -8 end
    end
end

function background.draw(theme, animIntensity)
    local bg = theme.bg
    love.graphics.setColor(bg[1], bg[2], bg[3], 1)
    love.graphics.rectangle("fill", 0, 0, settings.virtualWidth, settings.virtualHeight)

    if animIntensity ~= "low" then
        for _, star in ipairs(background.stars) do
            love.graphics.setColor(star.color[1], star.color[2], star.color[3], star.alpha)
            love.graphics.circle("fill", star.x, star.y, star.size)
        end
    end
    love.graphics.setColor(1, 1, 1, 1)
end

function background.drawBoard(theme, gridW, gridH)
    local gw = gridW or settings.gridWidth
    local gh = gridH or settings.gridHeight
    local bx = settings.boardOffsetX
    local by = settings.boardOffsetY
    local bw = gw * settings.gridSize
    local bh = gh * settings.gridSize

    love.graphics.setColor(theme.board[1], theme.board[2], theme.board[3], 0.96)
    love.graphics.rectangle("fill", bx, by, bw, bh, 12, 12)

    love.graphics.setColor(theme.grid[1], theme.grid[2], theme.grid[3], theme.grid[4])
    love.graphics.setLineWidth(1)
    for c = 1, gw - 1 do
        local x = bx + c * settings.gridSize
        love.graphics.line(x, by, x, by + bh)
    end
    for r = 1, gh - 1 do
        local y = by + r * settings.gridSize
        love.graphics.line(bx, y, bx + bw, y)
    end

    love.graphics.setColor(theme.border[1], theme.border[2], theme.border[3], theme.border[4] * 0.35)
    love.graphics.setLineWidth(6)
    love.graphics.rectangle("line", bx - 2, by - 2, bw + 4, bh + 4, 14, 14)

    love.graphics.setColor(theme.border[1], theme.border[2], theme.border[3], theme.border[4])
    love.graphics.setLineWidth(2)
    love.graphics.rectangle("line", bx, by, bw, bh, 12, 12)
    love.graphics.setLineWidth(1)
    love.graphics.setColor(1, 1, 1, 1)
end

return background
