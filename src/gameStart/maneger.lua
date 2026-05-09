
function gameStart()
    -- moment-to-moment globals
    ScreenShake = {
        time = 0,
        duration = 0,
        amount = 0,
        -- Trigger a camera shake with strength and optional duration
        trigger = function(self, amount, duration)
            self.amount = math.max(self.amount, amount or 4)
            self.duration = duration or 0.15
            self.time = self.duration
        end,
        update = function(self, dt)
            if self.time > 0 then
                self.time = self.time - dt
                if self.time <= 0 then
                    self.amount = 0
                end
            end
        end
    }

    paused = false
    SloMo = 1
    SFX_VOLUME = 0.8
    love.graphics.setBackgroundColor(0.1, 0.1, 0.1)
    font = love.graphics.newFont(14)
    levelState = "mainMenu"
    love.graphics.setDefaultFilter("nearest", "nearest")
    love.mouse.setVisible(true)

    STI = require("libraries/sti")

    require("src/gameStart/require")
    requireAll()
    if Audio and Audio.init then Audio:init() end
end
