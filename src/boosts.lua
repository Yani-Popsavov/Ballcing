Boosts = {
    list = {}
}

function Boosts:reset()
    self.list = {}
end

function Boosts:new(obj)
    local isCircle = obj.shape == "ellipse"
    local dirX = obj.properties.dirX or obj.properties.dx or 1
    local dirY = obj.properties.dirY or obj.properties.dy or 0
    local len = math.sqrt(dirX * dirX + dirY * dirY)
    if len == 0 then len = 1 end
    dirX, dirY = dirX / len, dirY / len

    local power = obj.properties.power or obj.properties.boostPower or 1400
    local cooldown = obj.properties.cooldown or 0.25
    local breakDuration = obj.properties.breakDuration or obj.properties.breakerDuration or obj.properties.destroyTime or 2
    local breakAll = obj.properties.breakAllWalls or obj.properties.breakAll or false

    local boost = {
        x = obj.x + obj.width / 2,
        y = obj.y + obj.height / 2,
        dirX = dirX,
        dirY = dirY,
        power = power,
        triggerCooldown = cooldown,
        cooldown = 0,
        color = obj.properties.color or {1, 0.82, 0.3},
        phase = love.math.random() * math.pi * 2,
        spin = obj.properties.spin or 2.4,
        breakDuration = breakDuration,
        breakAllWalls = breakAll
    }

    if isCircle then
        boost.r = (obj.properties.radius or math.max(obj.width, obj.height) / 2)
    else
        boost.hw = obj.width / 2
        boost.hh = obj.height / 2
    end

    table.insert(self.list, boost)
end

function Boosts:update(dt)
    for _, b in ipairs(self.list) do
        if b.cooldown and b.cooldown > 0 then
            b.cooldown = math.max(0, b.cooldown - dt)
        end
        b.phase = (b.phase or 0) + dt * b.spin
    end
end

function Boosts:draw()
    for _, b in ipairs(self.list) do
        local r, g, bl = b.color[1] or 1, b.color[2] or 0.8, b.color[3] or 0.2
        local t = love.timer.getTime()
        local pulse = 0.65 + 0.18 * math.sin((b.phase or 0) * 1.7 + t * 5.2)

        -- soft dual-layer glow
        local baseSize = b.r and b.r or math.min(b.hw, b.hh)
        love.graphics.setColor(r, g, bl, 0.18 * pulse)
        if b.r then
            love.graphics.circle("fill", b.x, b.y, baseSize * 1.35)
        else
            love.graphics.rectangle("fill", b.x - b.hw * 1.2, b.y - b.hh * 1.2, b.hw * 2.4, b.hh * 2.4, 10, 10)
        end
        love.graphics.setColor(r, g, bl, 0.28 * pulse)
        if b.r then
            love.graphics.circle("fill", b.x, b.y, baseSize * 1.05)
        else
            love.graphics.rectangle("fill", b.x - b.hw, b.y - b.hh, b.hw * 2, b.hh * 2, 8, 8)
        end

        -- animated rings
        love.graphics.setLineWidth(2)
        love.graphics.setColor(r, g, bl, 0.6 * pulse)
        love.graphics.circle("line", b.x, b.y, baseSize * (0.65 + 0.08 * math.sin(t * 3 + b.phase)))
        love.graphics.setColor(r, g, bl, 0.3 * pulse)
        love.graphics.circle("line", b.x, b.y, baseSize * (1.05 + 0.04 * math.cos(t * 2.4 + b.phase)))

        -- marching chevrons
        local dx, dy = b.dirX, b.dirY
        local len = math.sqrt(dx * dx + dy * dy)
        dx, dy = dx / len, dy / len
        local px, py = -dy, dx
        local spacing = (b.r and b.r * 0.9) or math.min(b.hw, b.hh) * 0.9
        local travel = (t * 120 + (b.phase or 0) * 60) % spacing
        love.graphics.setColor(r, g, bl, 0.95)
        love.graphics.setLineWidth(3.5)
        for i = -1, 2 do
            local offset = travel + i * spacing
            local cx = b.x - dx * offset
            local cy = b.y - dy * offset
            local arrowSize = spacing * 0.45
            local tipx = cx + dx * arrowSize
            local tipy = cy + dy * arrowSize
            local bx = cx - dx * arrowSize * 0.55
            local by = cy - dy * arrowSize * 0.55
            local head = arrowSize * 0.55
            love.graphics.line(bx, by, tipx, tipy)
            love.graphics.line(tipx, tipy, tipx - dx * head + px * head * 0.55, tipy - dy * head + py * head * 0.55)
            love.graphics.line(tipx, tipy, tipx - dx * head - px * head * 0.55, tipy - dy * head - py * head * 0.55)
        end
        love.graphics.setLineWidth(1)

        -- core ember
        love.graphics.setColor(1, 1, 1, 0.65 * pulse)
        love.graphics.circle("fill", b.x, b.y, baseSize * 0.25)

        -- cooldown veil
        if b.cooldown and b.cooldown > 0 then
            local pct = b.cooldown / (b.triggerCooldown or 0.25)
            love.graphics.setColor(0, 0, 0, 0.28 + 0.35 * pct)
            if b.r then
                love.graphics.circle("fill", b.x, b.y, baseSize * 1.05)
            else
                love.graphics.rectangle("fill", b.x - b.hw, b.y - b.hh, b.hw * 2, b.hh * 2, 8, 8)
            end
        end
    end
end

return Boosts
