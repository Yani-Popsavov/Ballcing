local Audio = {}

local function tone(freq, duration, volume)
    local rate = 44100
    local samples = math.floor(duration * rate)
    local sd = love.sound.newSoundData(samples, rate, 16, 1)
    for i = 0, samples - 1 do
        local t = i / rate
        local s = math.sin(2 * math.pi * freq * t) * volume
        sd:setSample(i, s)
    end
    return love.audio.newSource(sd)
end

function Audio:init()
    self.sfx = {
        launch = tone(420, 0.10, 0.35),
        bounce = tone(180, 0.08, 0.4),
        stick  = tone(320, 0.12, 0.3),
        crack  = tone(120, 0.18, 0.45),
    }
end

function Audio:play(name)
    local src = self.sfx and self.sfx[name]
    if not src then return end
    src:setVolume(SFX_VOLUME or 1)
    src:stop()
    src:play()
end

function Audio:volume(delta)
    SFX_VOLUME = math.min(1, math.max(0, (SFX_VOLUME or 1) + delta))
end

return Audio
