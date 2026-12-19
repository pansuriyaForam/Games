function love.conf(t)
    t.identity = "snakeverse"
    t.version = "11.4"
    t.window.title = "SNAKEVERSE — A Neon Arcade Adventure"
    t.window.width = 960
    t.window.height = 680
    t.window.minwidth = 480
    t.window.minheight = 360
    t.window.resizable = true
    t.window.vsync = 1
    t.window.highdpi = true
    t.modules.joystick = false
    t.modules.physics = false
end
