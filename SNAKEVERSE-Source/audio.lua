-- Audio manager: preserves original eat_food.mp3 & game_over.wav + procedural synth SFX & ambient music
local audio = {
    sfx = {},
    music = nil,
    muted = false,
    saveRef = nil
}

local SAMPLE_RATE = 44100

local function synthTone(notes, waveType)
    local totalDur = 0
    for _, n in ipairs(notes) do
        totalDur = math.max(totalDur, (n.start or 0) + n.dur)
    end
    local samples = math.max(1, math.floor(totalDur * SAMPLE_RATE))
    local sd = love.sound.newSoundData(samples, SAMPLE_RATE, 16, 1)

    for i = 0, samples - 1 do
        local t = i / SAMPLE_RATE
        local val = 0
        for _, n in ipairs(notes) do
            local st = n.start or 0
            if t >= st and t <= st + n.dur then
                local lt = t - st
                local prog = lt / n.dur
                local freq = n.freq + ((n.slideTo or n.freq) - n.freq) * prog
                local phase = 2 * math.pi * freq * lt
                local sample = 0
                if waveType == "triangle" then
                    sample = (2 / math.pi) * math.asin(math.sin(phase))
                elseif waveType == "saw" then
                    sample = 2 * ((freq * lt) % 1) - 1
                else
                    sample = math.sin(phase)
                end
                local env = math.min(1, lt / 0.01) * (1 - prog)
                val = val + sample * env * (n.vol or 0.35)
            end
        end
        if val > 1 then val = 1 elseif val < -1 then val = -1 end
        sd:setSample(i, val)
    end
    return love.audio.newSource(sd, "static")
end

local function buildAmbientLoop()
    local stepDur = 0.25
    local bass = { 110, 110, 130.81, 146.83, 110, 110, 98.0, 130.81 }
    local arp  = { 220, 261.63, 329.63, 392.0, 440, 392.0, 329.63, 261.63 }
    local totalSteps = 16
    local totalDur = totalSteps * stepDur
    local samples = math.floor(totalDur * SAMPLE_RATE)
    local sd = love.sound.newSoundData(samples, SAMPLE_RATE, 16, 1)

    for i = 0, samples - 1 do
        local t = i / SAMPLE_RATE
        local stepIdx = math.floor(t / stepDur)
        local lt = t - stepIdx * stepDur
        local env = math.min(1, lt / 0.02) * math.exp(-lt * 4.5)

        local bFreq = bass[(stepIdx % #bass) + 1]
        local aFreq = arp[((stepIdx * 2) % #arp) + 1]
        local bVal = (2 / math.pi) * math.asin(math.sin(2 * math.pi * bFreq * t)) * 0.16 * env
        local aVal = math.sin(2 * math.pi * aFreq * t) * 0.09 * env
        local s = bVal + aVal
        if s > 1 then s = 1 elseif s < -1 then s = -1 end
        sd:setSample(i, s)
    end

    local src = love.audio.newSource(sd, "static")
    src:setLooping(true)
    return src
end

function audio.init(saveData)
    audio.saveRef = saveData

    -- Load original project audio files if present, with procedural fallback
    if love.filesystem.getInfo("eat_food.mp3") then
        local ok, src = pcall(love.audio.newSource, "eat_food.mp3", "static")
        if ok then audio.sfx.eat = src end
    end
    if not audio.sfx.eat then
        audio.sfx.eat = synthTone({
            { freq = 440, slideTo = 720, dur = 0.10, vol = 0.35 }
        }, "sine")
    end

    if love.filesystem.getInfo("game_over.wav") then
        local ok, src = pcall(love.audio.newSource, "game_over.wav", "static")
        if ok then audio.sfx.gameOver = src end
    end
    if not audio.sfx.gameOver then
        audio.sfx.gameOver = synthTone({
            { freq = 320, slideTo = 160, dur = 0.22, start = 0, vol = 0.35 },
            { freq = 160, slideTo = 75,  dur = 0.34, start = 0.18, vol = 0.35 }
        }, "saw")
    end

    audio.sfx.golden = synthTone({
        { freq = 587.33, dur = 0.12, start = 0.00, vol = 0.30 },
        { freq = 783.99, dur = 0.12, start = 0.06, vol = 0.30 },
        { freq = 1046.5, dur = 0.18, start = 0.12, vol = 0.32 }
    }, "triangle")

    audio.sfx.powerup = synthTone({
        { freq = 320, slideTo = 880, dur = 0.18, start = 0.0, vol = 0.28 },
        { freq = 640, slideTo = 1120, dur = 0.18, start = 0.08, vol = 0.28 }
    }, "sine")

    audio.sfx.shield = synthTone({
        { freq = 520, slideTo = 140, dur = 0.22, start = 0.0, vol = 0.32 }
    }, "saw")

    audio.sfx.levelUp = synthTone({
        { freq = 440, dur = 0.14, start = 0.00, vol = 0.28 },
        { freq = 554.37, dur = 0.14, start = 0.07, vol = 0.28 },
        { freq = 659.25, dur = 0.14, start = 0.14, vol = 0.28 },
        { freq = 880, dur = 0.22, start = 0.21, vol = 0.32 }
    }, "triangle")

    audio.sfx.highScore = synthTone({
        { freq = 523.25, dur = 0.14, start = 0.00, vol = 0.28 },
        { freq = 659.25, dur = 0.14, start = 0.08, vol = 0.28 },
        { freq = 783.99, dur = 0.14, start = 0.16, vol = 0.28 },
        { freq = 1046.5, dur = 0.26, start = 0.24, vol = 0.34 }
    }, "sine")

    audio.sfx.click = synthTone({
        { freq = 540, slideTo = 680, dur = 0.06, start = 0.0, vol = 0.20 }
    }, "triangle")

    audio.music = buildAmbientLoop()
    audio.applySettings()
end

function audio.applySettings()
    if not audio.saveRef then return end
    local s = audio.saveRef.settings
    if audio.music then
        audio.music:setVolume(audio.muted and 0 or (s.musicOn and s.musicVol or 0))
        if s.musicOn and not audio.muted then
            if not audio.music:isPlaying() then audio.music:play() end
        else
            if audio.music:isPlaying() then audio.music:pause() end
        end
    end
end

function audio.play(name)
    if audio.muted or not audio.saveRef or not audio.saveRef.settings.sfxOn then return end
    local src = audio.sfx[name]
    if not src then return end
    local inst = src:clone()
    inst:setVolume(audio.saveRef.settings.sfxVol or 0.75)
    inst:play()
end

function audio.toggleMute()
    audio.muted = not audio.muted
    audio.applySettings()
    return audio.muted
end

return audio
