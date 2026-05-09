Victory = {
    active = false,
    waitingForClick = false,
    timer = 0,
    duration = 3.0,
    onFinish = nil
}

function Victory:trigger(onFinish)
    self.active = true
    self.waitingForClick = true
    self.timer = self.duration
    self.onFinish = onFinish
    if Audio and Audio.play then Audio:play("launch") end
end

function Victory:finish()
    self.active = false
    self.waitingForClick = false
    if self.onFinish then
        local cb = self.onFinish
        self.onFinish = nil
        cb()
    end
end

function Victory:update(dt)
    if not self.active then return end
    self.timer = math.max(0, self.timer - dt)
end

function Victory:draw()
    if not self.active then return end
    local w, h = love.graphics.getWidth(), love.graphics.getHeight()
    local pulse = 0.7 + 0.3 * math.sin(love.timer.getTime() * 5)

    love.graphics.push()
    love.graphics.setColor(0, 0, 0, 0.6)
    love.graphics.rectangle("fill", 0, 0, w, h)

    love.graphics.setColor(0.2, 1, 0.6, 0.95)
    love.graphics.printf("LEVEL COMPLETE!",0, (h * 0.32) + 100, w - 480, "center", 0, 1.6 + 0.12 * pulse, 1.6 + 0.12 * pulse)
    --love.graphics.printf(text,x,y,limit,align)
    love.graphics.setColor(1, 1, 1, 0.9)
    love.graphics.printf("Click to continue", 0, h * 0.52, w - 140, "center", 0, 1.15 + 0.06 * pulse, 1.15 + 0.06 * pulse)
    love.graphics.pop()
end

return Victory
