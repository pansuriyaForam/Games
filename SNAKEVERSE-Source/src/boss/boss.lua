-- Separate Boss Encounter System (src/boss/boss.lua)
-- Implements predictable, readable, phase-based boss encounters with clear telegraph warnings.
-- Boss hazard zones are kept separate from static obstacles via boss:isHazardAt(x, y).

local settings = require("settings")

local Boss = {}
Boss.__index = Boss

function Boss.new(config)
    local cfg = config or {}
    local maxHp = cfg.maxHp or 4
    return setmetatable({
        id             = cfg.id or "prism_warden",
        name           = cfg.name or "PRISM WARDEN",
        subtitle       = cfg.subtitle or "Guardian of the Crystal Cavern",
        gridWidth      = cfg.gridWidth or settings.gridWidth,
        gridHeight     = cfg.gridHeight or settings.gridHeight,
        maxHp          = maxHp,
        hp             = maxHp,
        phase          = 1,
        defeated       = false,
        state          = "idle", -- "idle" | "telegraph" | "active"
        timer          = 1.8,    -- Initial grace period before first attack
        telegraphDur   = cfg.telegraphDur or 1.35,
        activeDur      = cfg.activeDur or 1.10,
        patternIndex   = 0,
        patterns       = cfg.patterns or { "row_sweep", "col_sweep", "cross_beam", "perimeter_pulse" },
        currentPattern = "row_sweep",
        activeCells    = {},     -- List of {x, y}
        activeLookup   = {},     -- Map ["x,y"] = true for O(1) collision check
        hitFlash       = 0
    }, Boss)
end

-- Determine current phase from remaining HP ratio (1 -> 2 -> 3)
function Boss:computePhase()
    local ratio = self.hp / math.max(1, self.maxHp)
    if ratio <= 0.34 then return 3
    elseif ratio <= 0.67 then return 2
    else return 1 end
end

function Boss:getCooldownDuration()
    if self.phase == 3 then return 1.45
    elseif self.phase == 2 then return 1.85
    else return 2.35 end
end

-- Deal damage to the boss (e.g., when player collects food/energy cores).
-- Returns true if the boss transitioned into a new phase.
function Boss:takeDamage(amount)
    if self.defeated then return false end
    local oldPhase = self.phase
    self.hp = math.max(0, self.hp - (amount or 1))
    self.hitFlash = 0.35

    if self.hp <= 0 then
        self.defeated = true
        self.state = "idle"
        self.activeCells = {}
        self.activeLookup = {}
        return false
    end

    self.phase = self:computePhase()
    return self.phase > oldPhase
end

-- Deterministically build cells for a given named attack pattern (fair, readable, testable)
function Boss:buildPatternCells(patternName, cycleIndex)
    local cells = {}
    local lookup = {}
    local gw, gh = self.gridWidth, self.gridHeight

    local function add(x, y)
        if x >= 1 and x <= gw and y >= 1 and y <= gh then
            local k = x .. "," .. y
            if not lookup[k] then
                lookup[k] = true
                table.insert(cells, { x = x, y = y })
            end
        end
    end

    if patternName == "row_sweep" then
        local offset = (cycleIndex % 2 == 0) and 0 or 3
        local r1 = math.max(2, math.min(gh - 1, math.floor(gh * 0.28) + offset))
        local r2 = math.max(2, math.min(gh - 1, math.floor(gh * 0.72) - offset))
        for x = 1, gw do
            add(x, r1)
            if r2 ~= r1 then add(x, r2) end
        end
    elseif patternName == "col_sweep" then
        local offset = (cycleIndex % 2 == 0) and 0 or 4
        local c1 = math.max(2, math.min(gw - 1, math.floor(gw * 0.25) + offset))
        local c2 = math.max(2, math.min(gw - 1, math.floor(gw * 0.75) - offset))
        for y = 1, gh do
            add(c1, y)
            if c2 ~= c1 then add(c2, y) end
        end
    elseif patternName == "cross_beam" then
        local midX = math.floor(gw / 2) + ((cycleIndex % 2 == 0) and 0 or 2)
        local midY = math.floor(gh / 2) + ((cycleIndex % 2 == 0) and 0 or -2)
        for x = 1, gw do add(x, midY) end
        for y = 1, gh do add(midX, y) end
    elseif patternName == "perimeter_pulse" then
        for x = 1, gw do
            add(x, 1)
            add(x, gh)
        end
        for y = 1, gh do
            add(1, y)
            add(gw, y)
        end
    end

    return cells, lookup
end

function Boss:update(dt)
    if self.defeated then return end
    if self.hitFlash > 0 then
        self.hitFlash = math.max(0, self.hitFlash - dt)
    end

    self.timer = self.timer - dt
    if self.timer > 0 then return end

    if self.state == "idle" then
        -- Pick next predictable pattern allowed in current phase
        self.patternIndex = self.patternIndex + 1
        local availableCount = math.min(#self.patterns, self.phase + 1)
        local idx = ((self.patternIndex - 1) % availableCount) + 1
        self.currentPattern = self.patterns[idx]
        self.activeCells, self.activeLookup = self:buildPatternCells(self.currentPattern, self.patternIndex)
        self.state = "telegraph"
        self.timer = self.telegraphDur
    elseif self.state == "telegraph" then
        self.state = "active"
        self.timer = self.activeDur
    elseif self.state == "active" then
        self.state = "idle"
        self.activeCells = {}
        self.activeLookup = {}
        self.timer = self:getCooldownDuration()
    end
end

-- Returns true ONLY when the hazard beam is actively firing (never during telegraph warning)
function Boss:isHazardAt(x, y)
    if self.defeated or self.state ~= "active" then
        return false
    end
    return self.activeLookup[x .. "," .. y] == true
end

function Boss:draw(animTime)
    if self.defeated then return end
    local bx = settings.boardOffsetX
    local by = settings.boardOffsetY
    local gs = settings.gridSize

    if self.state == "telegraph" then
        local pulse = 0.22 + 0.22 * math.abs(math.sin(animTime * 14))
        for _, c in ipairs(self.activeCells) do
            local x = bx + (c.x - 1) * gs
            local y = by + (c.y - 1) * gs
            love.graphics.setColor(1.0, 0.72, 0.0, pulse)
            love.graphics.rectangle("fill", x + 2, y + 2, gs - 4, gs - 4, 4, 4)
            love.graphics.setColor(1.0, 0.82, 0.15, 0.75)
            love.graphics.setLineWidth(1.2)
            love.graphics.rectangle("line", x + 3, y + 3, gs - 6, gs - 6, 4, 4)
        end
    elseif self.state == "active" then
        for _, c in ipairs(self.activeCells) do
            local x = bx + (c.x - 1) * gs
            local y = by + (c.y - 1) * gs
            love.graphics.setColor(1.0, 0.16, 0.34, 0.72)
            love.graphics.rectangle("fill", x + 1, y + 1, gs - 2, gs - 2, 4, 4)
            love.graphics.setColor(1.0, 0.75, 0.82, 0.90)
            love.graphics.rectangle("fill", x + 7, y + 7, gs - 14, gs - 14, 3, 3)
        end
    end
    love.graphics.setLineWidth(1)
    love.graphics.setColor(1, 1, 1, 1)
end

return Boss
