-- Reusable UI Component Library + Keyboard & Mouse Focus Manager
-- Separates interactive focus state from rendering and caches hover animation values
-- without allocating fonts or heavy tables inside love.draw().

local utils = require("src.core.utils")

local Components = {
    items = {},        -- Ordered focusable buttons for the active screen
    focusIndex = 1,    -- Currently focused button index for keyboard navigation
    hoverAnim = {},    -- Smoothed [0..1] hover/focus glow per button id
    lastMouseX = -1,
    lastMouseY = -1
}

function Components.beginScreen(newScreenFlag)
    Components.items = {}
    if newScreenFlag then
        Components.focusIndex = 1
    end
end

function Components.registerButton(id, x, y, w, h, label, style, opts)
    opts = opts or {}
    local item = {
        id       = id,
        x        = x,
        y        = y,
        w        = w,
        h        = h,
        label    = label,
        sublabel = opts.sublabel,
        style    = style or "secondary", -- primary | secondary | pill | danger
        active   = opts.active or false,
        disabled = opts.disabled or false
    }
    table.insert(Components.items, item)
    return item
end

function Components.clampFocus()
    local n = #Components.items
    if n == 0 then
        Components.focusIndex = 1
        return
    end
    if Components.focusIndex < 1 then Components.focusIndex = n end
    if Components.focusIndex > n then Components.focusIndex = 1 end
end

-- Move keyboard focus forward (+1) or backward (-1), wrapping cleanly around
function Components.moveFocus(delta)
    local n = #Components.items
    if n == 0 then return nil end
    Components.focusIndex = ((Components.focusIndex - 1 + delta) % n) + 1
    return Components.items[Components.focusIndex].id
end

function Components.getFocusedId()
    local item = Components.items[Components.focusIndex]
    if item and not item.disabled then
        return item.id
    end
    return nil
end

-- Sync focus when the mouse moves over a button (without fighting keyboard focus when mouse is still)
function Components.updateMouseHover(mx, my, dt)
    local mouseMoved = (mx ~= Components.lastMouseX) or (my ~= Components.lastMouseY)
    Components.lastMouseX, Components.lastMouseY = mx, my

    for i, b in ipairs(Components.items) do
        local isHover = utils.pointInRect(mx, my, b)
        if mouseMoved and isHover and not b.disabled then
            Components.focusIndex = i
        end
        local target = (isHover or Components.focusIndex == i) and 1 or 0
        local cur = Components.hoverAnim[b.id] or 0
        Components.hoverAnim[b.id] = cur + (target - cur) * math.min(1, (dt or 0.016) * 14)
    end
end

function Components.hitTest(mx, my)
    for i = #Components.items, 1, -1 do
        local b = Components.items[i]
        if not b.disabled and utils.pointInRect(mx, my, b) then
            Components.focusIndex = i
            return b.id
        end
    end
    return nil
end

function Components.drawCard(x, y, w, h)
    love.graphics.setColor(0.035, 0.055, 0.14, 0.95)
    love.graphics.rectangle("fill", x, y, w, h, 20, 20)
    love.graphics.setColor(0.0, 0.90, 1.0, 0.14)
    love.graphics.setLineWidth(4)
    love.graphics.rectangle("line", x - 1, y - 1, w + 2, h + 2, 21, 21)
    love.graphics.setColor(0.0, 0.90, 1.0, 0.42)
    love.graphics.setLineWidth(1.5)
    love.graphics.rectangle("line", x, y, w, h, 20, 20)
    love.graphics.setLineWidth(1)
    love.graphics.setColor(1, 1, 1, 1)
end

function Components.drawButton(b, index, fonts)
    local focused = (index == Components.focusIndex)
    local hAmt = Components.hoverAnim[b.id] or (focused and 1 or 0)
    local lift = hAmt * 1.5
    local y = b.y - lift

    if b.style == "primary" then
        -- Subtle outer neon halo when focused/hovered
        if hAmt > 0.05 then
            love.graphics.setColor(0.0, 1.0, 0.65, 0.22 * hAmt)
            love.graphics.rectangle("fill", b.x - 4, y - 4, b.w + 8, b.h + 8, 15, 15)
        end
        love.graphics.setColor(0.0, 0.92 + 0.08 * hAmt, 0.58 + 0.14 * hAmt, 1)
        love.graphics.rectangle("fill", b.x, y, b.w, b.h, 12, 12)
        if focused then
            love.graphics.setColor(1, 1, 1, 0.85)
            love.graphics.setLineWidth(2)
            love.graphics.rectangle("line", b.x - 2, y - 2, b.w + 4, b.h + 4, 14, 14)
        end
        love.graphics.setFont(fonts.medium)
        love.graphics.setColor(0.02, 0.06, 0.10, 1)
        love.graphics.printf(b.label, b.x, y + (b.h - 22) / 2, b.w, "center")
    elseif b.style == "danger" then
        love.graphics.setColor(1.0, 0.23, 0.36, 0.14 + 0.20 * hAmt)
        love.graphics.rectangle("fill", b.x, y, b.w, b.h, 10, 10)
        love.graphics.setColor(1.0, 0.28, 0.42, focused and 1.0 or 0.65)
        love.graphics.setLineWidth(focused and 2 or 1.4)
        love.graphics.rectangle("line", b.x, y, b.w, b.h, 10, 10)
        love.graphics.setFont(fonts.smallBold)
        love.graphics.setColor(1.0, 0.72, 0.78, 1)
        love.graphics.printf(b.label, b.x, y + (b.h - 16) / 2, b.w, "center")
    elseif b.style == "pill" then
        local on = b.active
        love.graphics.setColor(on and 0.0 or 1.0, on and 0.90 or 1.0, on and 1.0 or 1.0, on and (0.20 + 0.10 * hAmt) or (0.05 + 0.08 * hAmt))
        love.graphics.rectangle("fill", b.x, y, b.w, b.h, 9, 9)
        love.graphics.setColor(focused and 0.0 or (on and 0.0 or 1.0), focused and 1.0 or (on and 0.90 or 1.0), focused and 0.65 or (on and 1.0 or 1.0), (focused or on) and 0.95 or 0.22)
        love.graphics.setLineWidth(focused and 2 or 1.3)
        love.graphics.rectangle("line", b.x, y, b.w, b.h, 9, 9)
        love.graphics.setFont(fonts.tiny)
        love.graphics.setColor(on and 0.0 or 0.86, on and 0.96 or 0.90, on and 1.0 or 0.98, 1)
        love.graphics.printf(b.label, b.x, y + (b.h - 14) / 2, b.w, "center")
    else
        love.graphics.setColor(0.55 * hAmt + 0.12, 0.25 * hAmt + 0.14, 0.85 * hAmt + 0.22, 0.10 + 0.14 * hAmt)
        love.graphics.rectangle("fill", b.x, y, b.w, b.h, 11, 11)
        love.graphics.setColor(focused and 0.0 or (0.71 * hAmt + 0.45), focused and 0.95 or (0.30 * hAmt + 0.52), focused and 1.0 or (1.0 * hAmt + 0.65), focused and 0.98 or (0.24 + 0.45 * hAmt))
        love.graphics.setLineWidth(focused and 2 or 1.3)
        love.graphics.rectangle("line", b.x, y, b.w, b.h, 11, 11)
        love.graphics.setFont(fonts.smallBold)
        love.graphics.setColor(0.95, 0.97, 1.0, b.disabled and 0.45 or 1.0)
        if b.sublabel then
            love.graphics.printf(b.label, b.x + 12, y + 8, b.w - 24, "left")
            love.graphics.setFont(fonts.tiny)
            love.graphics.setColor(0.62, 0.70, 0.84, 1)
            love.graphics.printf(b.sublabel, b.x + 12, y + 26, b.w - 24, "left")
        else
            love.graphics.printf(b.label, b.x, y + (b.h - 16) / 2, b.w, "center")
        end
    end

    -- Subtle left focus chevron so keyboard focus is unmistakable
    if focused and b.style ~= "pill" and b.w >= 110 then
        love.graphics.setFont(fonts.smallBold)
        love.graphics.setColor(b.style == "primary" and 0.02 or 0.0, b.style == "primary" and 0.06 or 1.0, b.style == "primary" and 0.10 or 0.65, 1)
        love.graphics.print(">", b.x + 12, y + (b.h - 16) / 2)
    end

    love.graphics.setLineWidth(1)
    love.graphics.setColor(1, 1, 1, 1)
end

function Components.drawProgressBar(x, y, w, h, frac, fillColor)
    love.graphics.setColor(1, 1, 1, 0.10)
    love.graphics.rectangle("fill", x, y, w, h, h / 2, h / 2)
    local clamped = utils.clamp(frac or 0, 0, 1)
    if clamped > 0 then
        love.graphics.setColor(fillColor[1], fillColor[2], fillColor[3], 1)
        love.graphics.rectangle("fill", x, y, math.max(h, w * clamped), h, h / 2, h / 2)
    end
    love.graphics.setColor(1, 1, 1, 1)
end

return Components
