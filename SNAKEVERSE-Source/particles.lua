-- Fixed particle module: separates particle/text arrays from module functions, dt-normalized fade
local settings = require "settings"

local particles = {
    list = {},
    texts = {}
}

function particles.reset()
    particles.list = {}
    particles.texts = {}
end

function particles.createFoodParticles(gx, gy, color, count, animIntensity)
    local mult = animIntensity == "low" and 0.35 or (animIntensity == "medium" and 0.65 or 1.0)
    local n = math.max(4, math.floor((count or 18) * mult))
    local cx = settings.boardOffsetX + (gx - 0.5) * settings.gridSize
    local cy = settings.boardOffsetY + (gy - 0.5) * settings.gridSize
    local col = color or { 1.0, 0.25, 0.35 }

    for _ = 1, n do
        local ang = love.math.random() * math.pi * 2
        local spd = love.math.random(50, 175)
        table.insert(particles.list, {
            x = cx,
            y = cy,
            vx = math.cos(ang) * spd,
            vy = math.sin(ang) * spd,
            r = love.math.random(20, 42) / 10,
            life = 0.55 + love.math.random() * 0.3,
            maxLife = 0.85,
            color = col
        })
    end
end

function particles.addFloatText(gx, gy, text, color)
    local cx = settings.boardOffsetX + (gx - 0.5) * settings.gridSize
    local cy = settings.boardOffsetY + (gy - 0.6) * settings.gridSize
    table.insert(particles.texts, {
        x = cx,
        y = cy,
        text = text,
        color = color or { 0.0, 1.0, 0.53 },
        life = 0.95,
        maxLife = 0.95
    })
end

function particles.update(dt)
    for i = #particles.list, 1, -1 do
        local p = particles.list[i]
        p.x = p.x + p.vx * dt
        p.y = p.y + p.vy * dt
        local drag = math.pow(0.08, dt)
        p.vx = p.vx * drag
        p.vy = p.vy * drag
        p.life = p.life - dt
        if p.life <= 0 then
            table.remove(particles.list, i)
        end
    end

    for i = #particles.texts, 1, -1 do
        local ft = particles.texts[i]
        ft.y = ft.y - 36 * dt
        ft.life = ft.life - dt
        if ft.life <= 0 then
            table.remove(particles.texts, i)
        end
    end
end

function particles.draw(font)
    for _, p in ipairs(particles.list) do
        local a = math.max(0, p.life / p.maxLife)
        love.graphics.setColor(p.color[1], p.color[2], p.color[3], a * 0.35)
        love.graphics.circle("fill", p.x, p.y, p.r * 1.9)
        love.graphics.setColor(p.color[1], p.color[2], p.color[3], a)
        love.graphics.circle("fill", p.x, p.y, p.r)
    end

    if font then love.graphics.setFont(font) end
    for _, ft in ipairs(particles.texts) do
        local a = math.max(0, ft.life / ft.maxLife)
        love.graphics.setColor(ft.color[1], ft.color[2], ft.color[3], a)
        love.graphics.printf(ft.text, ft.x - 80, ft.y, 160, "center")
    end
    love.graphics.setColor(1, 1, 1, 1)
end

return particles
