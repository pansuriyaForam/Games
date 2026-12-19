-- Reusable Fade-In / Fade-Out Screen Transition Manager
-- Prevents abrupt screen jumps by fading smoothly to dark, executing the screen swap
-- at peak opacity, and fading smoothly back in.

local transition = {
    active = false,
    phase = "idle", -- "idle" | "out" | "in"
    alpha = 0,
    duration = 0.18,
    onMidpoint = nil
}

function transition.start(onMidpoint, halfDuration)
    -- If a transition is already fading out, update its target callback cleanly
    transition.duration = halfDuration or 0.16
    transition.onMidpoint = onMidpoint
    transition.active = true
    transition.phase = "out"
end

function transition.update(dt)
    if not transition.active then return end
    local step = dt / math.max(0.01, transition.duration)

    if transition.phase == "out" then
        transition.alpha = transition.alpha + step
        if transition.alpha >= 1 then
            transition.alpha = 1
            if transition.onMidpoint then
                local cb = transition.onMidpoint
                transition.onMidpoint = nil
                cb()
            end
            transition.phase = "in"
        end
    elseif transition.phase == "in" then
        transition.alpha = transition.alpha - step
        if transition.alpha <= 0 then
            transition.alpha = 0
            transition.phase = "idle"
            transition.active = false
        end
    end
end

function transition.draw(virtW, virtH)
    if transition.alpha <= 0 then return end
    love.graphics.setColor(0.02, 0.03, 0.07, transition.alpha)
    love.graphics.rectangle("fill", 0, 0, virtW, virtH)
    love.graphics.setColor(1, 1, 1, 1)
end

function transition.reset()
    transition.active = false
    transition.phase = "idle"
    transition.alpha = 0
    transition.onMidpoint = nil
end

return transition
