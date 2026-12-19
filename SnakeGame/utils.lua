local utils = {}

-- Check whether a grid cell is occupied by a body.
-- ignoreLast is used when the snake tail will move away on this tick.
function utils.checkCollision(x, y, body, ignoreLast)
    if not body then
        return false
    end

    local count = #body
    if ignoreLast and count > 0 then
        count = count - 1
    end

    for i = 1, count do
        if body[i].x == x and body[i].y == y then
            return true
        end
    end

    return false
end

return utils
