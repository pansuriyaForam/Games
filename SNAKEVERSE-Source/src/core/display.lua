-- Desktop Display, Fullscreen, Resolution & Virtual Viewport Manager
-- Handles crisp letterboxed scaling across any desktop aspect ratio and provides
-- safe scissor clipping in virtual coordinates so UI components never leak graphics state.

local settings = require("settings")

local display = {
    scale = 1,
    offsetX = 0,
    offsetY = 0,
    windowW = settings.virtualWidth,
    windowH = settings.virtualHeight
}

display.resolutions = {
    { label = "960 x 680",   w = 960,  h = 680  },
    { label = "1280 x 720",  w = 1280, h = 720  },
    { label = "1600 x 900",  w = 1600, h = 900  },
    { label = "1920 x 1080", w = 1920, h = 1080 }
}

-- Pure math viewport computation (100% unit-testable headless)
function display.computeViewport(winW, winH, virtW, virtH)
    virtW = virtW or settings.virtualWidth
    virtH = virtH or settings.virtualHeight
    local scale = math.min(winW / virtW, winH / virtH)
    local offsetX = (winW - virtW * scale) / 2
    local offsetY = (winH - virtH * scale) / 2
    return scale, offsetX, offsetY
end

function display.updateViewport(winW, winH)
    if not winW or not winH then
        winW, winH = love.graphics.getDimensions()
    end
    display.windowW = winW
    display.windowH = winH
    display.scale, display.offsetX, display.offsetY = display.computeViewport(winW, winH)
end

-- Convert screen/window coordinates to virtual 960x680 coordinates
function display.toVirtual(px, py)
    return (px - display.offsetX) / display.scale, (py - display.offsetY) / display.scale
end

-- Convert a virtual rectangle into clamped screen-pixel coordinates for love.graphics.setScissor
function display.virtualRectToScreen(vx, vy, vw, vh)
    local sx = math.floor(display.offsetX + vx * display.scale)
    local sy = math.floor(display.offsetY + vy * display.scale)
    local sw = math.max(0, math.floor(vw * display.scale))
    local sh = math.max(0, math.floor(vh * display.scale))
    return sx, sy, sw, sh
end

-- Safely set scissor in virtual coordinates (fixes the old full-window scissor leak)
function display.setVirtualScissor(vx, vy, vw, vh)
    local sx, sy, sw, sh = display.virtualRectToScreen(vx, vy, vw, vh)
    love.graphics.setScissor(sx, sy, sw, sh)
end

function display.clearScissor()
    love.graphics.setScissor()
end

-- Apply saved fullscreen / resolution preferences safely on desktop
function display.applySettings(s)
    if not (love and love.window) then return end
    local idx = s.resolutionIndex or 1
    if idx < 1 or idx > #display.resolutions then idx = 1 end
    local res = display.resolutions[idx]

    if s.fullscreen then
        love.window.setFullscreen(true, "desktop")
    else
        love.window.setFullscreen(false)
        love.window.setMode(res.w, res.h, {
            resizable = true,
            minwidth = 640,
            minheight = 480,
            vsync = 1,
            highdpi = true
        })
    end
    display.updateViewport()
end

function display.getResolutionLabel(idx)
    local r = display.resolutions[idx or 1] or display.resolutions[1]
    return r.label
end

return display
