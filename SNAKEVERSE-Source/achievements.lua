-- Achievement definitions and live toast notification queue
-- Preserves all 7 original achievements and adds 5 Phase 4 milestones (zero duplicates).
local achievements = {}

achievements.list = {
    { id = "first_bite",       name = "First Bite",        desc = "Eat your very first food." },
    { id = "growing_snake",    name = "Growing Snake",     desc = "Reach a snake length of 15." },
    { id = "golden_hunter",    name = "Golden Hunter",     desc = "Collect a rare Golden Food." },
    { id = "speed_demon",      name = "Speed Demon",       desc = "Reach Level 5 or score 100+ on Hard." },
    { id = "high_scorer",      name = "High Scorer",       desc = "Score 500+ points in a single run." },
    { id = "survival_master",  name = "Survival Master",   desc = "Survive for 120 seconds in one run." },
    { id = "shield_bearer",    name = "Shield Bearer",     desc = "Survive a fatal collision with a Shield." },
    -- Phase 4 milestones
    { id = "campaign_pioneer", name = "Campaign Pioneer",  desc = "Clear your first Campaign world." },
    { id = "boss_slayer",      name = "Boss Slayer",       desc = "Defeat a Campaign Boss encounter." },
    { id = "campaign_victor",  name = "Labyrinth Legend",  desc = "Complete all 5 Campaign worlds." },
    { id = "challenger",       name = "Arcade Challenger", desc = "Complete any Challenge Mode scenario." },
    { id = "daily_champion",   name = "Daily Champion",    desc = "Complete a Daily Challenge." }
}

achievements.toasts = {}

function achievements.pushToast(kicker, title, desc)
    table.insert(achievements.toasts, {
        kicker = kicker,
        title = title,
        desc = desc,
        life = 3.6,
        maxLife = 3.6
    })
end

function achievements.unlock(saveData, id, audio, storage)
    if saveData.achievements[id] then return false end
    for _, a in ipairs(achievements.list) do
        if a.id == id then
            saveData.achievements[id] = true
            if storage then storage.save(saveData) end
            achievements.pushToast("ACHIEVEMENT UNLOCKED", a.name, a.desc)
            if audio then audio.play("golden") end
            return true
        end
    end
    return false
end

function achievements.check(saveData, gameState, audio, storage)
    if gameState.foodEaten >= 1 then
        achievements.unlock(saveData, "first_bite", audio, storage)
    end
    if #gameState.snakeBody >= 15 then
        achievements.unlock(saveData, "growing_snake", audio, storage)
    end
    if gameState.level >= 5 or (gameState.mode == "hard" and gameState.score >= 100) then
        achievements.unlock(saveData, "speed_demon", audio, storage)
    end
    if gameState.score >= 500 then
        achievements.unlock(saveData, "high_scorer", audio, storage)
    end
    if gameState.elapsed >= 120 then
        achievements.unlock(saveData, "survival_master", audio, storage)
    end
end

function achievements.update(dt)
    for i = #achievements.toasts, 1, -1 do
        local t = achievements.toasts[i]
        t.life = t.life - dt
        if t.life <= 0 then
            table.remove(achievements.toasts, i)
        end
    end
end

function achievements.draw(fonts, virtualWidth)
    local y = 16
    for _, t in ipairs(achievements.toasts) do
        local alpha = math.min(1, t.life * 2.5, (t.maxLife - t.life) * 5 + 0.2)
        local w, h = 290, 62
        local x = virtualWidth - w - 16
        love.graphics.setColor(0.05, 0.08, 0.18, 0.95 * alpha)
        love.graphics.rectangle("fill", x, y, w, h, 10, 10)
        love.graphics.setColor(1.0, 0.84, 0.0, alpha)
        love.graphics.setLineWidth(1.5)
        love.graphics.rectangle("line", x, y, w, h, 10, 10)
        love.graphics.rectangle("fill", x, y + 6, 4, h - 12, 2, 2)

        love.graphics.setFont(fonts.tiny)
        love.graphics.setColor(1.0, 0.84, 0.0, alpha)
        love.graphics.print(t.kicker, x + 14, y + 7)
        love.graphics.setFont(fonts.smallBold)
        love.graphics.setColor(0.96, 0.97, 1.0, alpha)
        love.graphics.print(t.title, x + 14, y + 21)
        love.graphics.setFont(fonts.tiny)
        love.graphics.setColor(0.65, 0.72, 0.85, alpha)
        love.graphics.print(t.desc, x + 14, y + 40)

        y = y + h + 8
    end
    love.graphics.setColor(1, 1, 1, 1)
end

return achievements
