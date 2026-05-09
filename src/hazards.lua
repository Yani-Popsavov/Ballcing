Hazards = {
    list = {}
}

function Hazards:reset()
    self.list = {}
end

function Hazards:new(obj)
    local name = obj.name ~= "" and obj.name or (obj.properties.id or ("p" .. tostring(#self.list + 1)))
    local isMoving = obj.properties.moving == true
    local r = obj.properties.radius or math.max(obj.width, obj.height) / 2
    local hazard = {
        name = name,
        x = obj.x + obj.width / 2,
        y = obj.y + obj.height / 2,
        r = r,
        isMoving = isMoving,
        rangeX = obj.properties.rangeX or 0,
        rangeY = obj.properties.rangeY or 0,
        speed = obj.properties.speed or 1,
        t = (obj.properties.phase or 0) + love.math.random() * math.pi * 2,
        startX = obj.x + obj.width / 2,
        startY = obj.y + obj.height / 2,
        prevX = obj.x + obj.width / 2,
        prevY = obj.y + obj.height / 2,
        vx = 0,
        vy = 0
    }
    table.insert(self.list, hazard)
end

function Hazards:update(dt)
    for _, h in ipairs(self.list) do
        if h.isMoving then
        h.t = h.t + dt * h.speed
        local ox = math.sin(h.t) * h.rangeX
        local oy = math.sin(h.t) * h.rangeY

        local targetX = h.startX + ox
        local targetY = h.startY + oy

        local dx = targetX - h.prevX
        local dy = targetY - h.prevY
        h.vx = dx / dt
        h.vy = dy / dt

        h.x = targetX
        h.y = targetY
        h.prevX = targetX
        h.prevY = targetY
        end
    end
end

local function starPoints(cx, cy, rOuter, rInner, spikes, rot)
    local pts = {}
    local step = math.pi / spikes
    for i = 0, spikes * 2 - 1 do
        local r = (i % 2 == 0) and rOuter or rInner
        local a = i * step - math.pi / 2 + (rot or 0)
        table.insert(pts, cx + math.cos(a) * r)
        table.insert(pts, cy + math.sin(a) * r)
    end
    return pts
end

function Hazards:draw()
    local t = love.timer.getTime()
    for _, h in ipairs(self.list) do
        local pulse = 1 + 0.06 * math.sin(t * 6 + h.x * 0.015)
        local rot = t * 1.4
        local outer = h.r * pulse
        local inner = h.r * 0.45
        local spikes = 10
        local step = math.pi * 2 / spikes

        -- draw each spike as its own convex triangle to avoid fill artifacts
        love.graphics.setColor(1, 0.16, 0.78, 0.95) -- hot pink
        for i = 0, spikes - 1 do
            local mid = rot + i * step
            local a1 = mid - step * 0.45
            local a2 = mid + step * 0.45
            local tipX = h.x + math.cos(mid) * outer
            local tipY = h.y + math.sin(mid) * outer
            local b1x = h.x + math.cos(a1) * inner
            local b1y = h.y + math.sin(a1) * inner
            local b2x = h.x + math.cos(a2) * inner
            local b2y = h.y + math.sin(a2) * inner
            love.graphics.polygon("fill", h.x, h.y, b1x, b1y, tipX, tipY, b2x, b2y)
        end

        -- core disc (mint)
        love.graphics.setColor(0.7, 1, 0.55, 0.95)
        love.graphics.circle("fill", h.x, h.y, h.r * 0.35)
    end
    love.graphics.setLineWidth(1)
end

return Hazards
