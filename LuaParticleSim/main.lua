local particles = {}
local emissionTimer = 0

local WINDOW_WIDTH = 600
local WINDOW_HEIGHT = 800
local EMISSION_INTERVAL = 0.025 -- 40 particles per second while the mouse is held
local MAX_PARTICLES = 1200

local function spawnParticle(x, y)
    local speed = love.math.random(100, 150) / 100
    local directionX = love.math.random(-150, 150) * speed * love.math.random(1, 3)
    local directionY = love.math.random(-150, 150) * speed * love.math.random(1, 3)

    particles[#particles + 1] = {
        x = x,
        y = y,
        size = love.math.random(2, 6),
        alpha = 1,
        lifespan = love.math.random(1, 3),
        speedX = directionX,
        speedY = directionY,
        r = love.math.random(0, 255) / 255,
        g = love.math.random(0, 255) / 255,
        b = love.math.random(0, 255) / 255
    }
end

function love.load()
    love.window.setTitle("Cosmic Particles")
    love.window.setMode(WINDOW_WIDTH, WINDOW_HEIGHT, { resizable = false })
    love.graphics.setBackgroundColor(0, 0, 0)
end

function love.update(dt)
    if love.mouse.isDown(1) and #particles < MAX_PARTICLES then
        emissionTimer = emissionTimer + dt
        local x, y = love.mouse.getPosition()

        while emissionTimer >= EMISSION_INTERVAL and #particles < MAX_PARTICLES do
            emissionTimer = emissionTimer - EMISSION_INTERVAL
            spawnParticle(x, y)
        end
    else
        -- Do not accumulate a burst while the mouse is released or the cap is reached.
        emissionTimer = 0
    end

    local width, height = love.graphics.getDimensions()
    for i = #particles, 1, -1 do
        local particle = particles[i]

        -- Velocities are expressed in pixels per second.
        particle.x = particle.x + particle.speedX * dt
        particle.y = particle.y + particle.speedY * dt
        particle.alpha = math.max(0, particle.alpha - dt / particle.lifespan)

        if particle.x < particle.size then
            particle.x = particle.size
            particle.speedX = math.abs(particle.speedX)
        elseif particle.x > width - particle.size then
            particle.x = width - particle.size
            particle.speedX = -math.abs(particle.speedX)
        end

        if particle.y < particle.size then
            particle.y = particle.size
            particle.speedY = math.abs(particle.speedY)
        elseif particle.y > height - particle.size then
            particle.y = height - particle.size
            particle.speedY = -math.abs(particle.speedY)
        end

        if particle.alpha <= 0 then
            table.remove(particles, i)
        end
    end
end

function love.draw()
    love.graphics.setColor(0, 0, 0, 0.05)
    love.graphics.rectangle("fill", 0, 0, love.graphics.getDimensions())

    love.graphics.setBlendMode("add")
    for _, particle in ipairs(particles) do
        love.graphics.setColor(
            particle.r,
            particle.g,
            particle.b,
            particle.alpha
        )
        love.graphics.circle("fill", particle.x, particle.y, particle.size)
    end
    love.graphics.setBlendMode("alpha")

    love.graphics.setColor(1, 1, 1, 1)
end
