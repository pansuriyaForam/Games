-- LÖVE2D application configuration for Echoes of the Labyrinth
function love.conf(t)
    t.identity = "echoes_of_the_labyrinth"
    t.version = "11.4"

    t.window.title = "Echoes of the Labyrinth — Phase 2 Foundation"
    t.window.width = 960
    t.window.height = 680
    t.window.minwidth = 640
    t.window.minheight = 480
    t.window.resizable = true
    t.window.vsync = 1
    t.window.highdpi = true

    -- Disable unused modules to keep startup fast and lightweight
    t.modules.joystick = false
    t.modules.physics = false
end
