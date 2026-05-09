Particles = {
    rings = {}
}

function Particles:burst(x, y, amount, speed, isBounce, color)
    for i = 1, amount do
        local angle = math.random() * math.pi * 2
        local spd = speed * (0.5 + math.random())

        table.insert(self, {
            x = x,
            y = y,
            vx = math.cos(angle) * spd,
            vy = math.sin(angle) * spd,
            a = 1,
            r = 4,
            color = color or (isBounce and {0.2, 0.8, 1} or {1,1,1})
        })
    end
end


function Particles:reset()
    for i = #self, 1, -1 do
        table.remove(self, i)
    end
    for i = #self.rings, 1, -1 do
        table.remove(self.rings, i)
    end
end

function Particles:update(dt)
    for i=#self,1,-1 do
        local p = self[i]
        p.x = p.x + p.vx * dt
        p.y = p.y + p.vy * dt
        p.a = p.a - dt * 1.5
        p.r = p.r - dt * 3
        if p.a <= 0 or p.r <= 0 then
            table.remove(self, i)
        end
    end

    for i = #self.rings, 1, -1 do
        local r = self.rings[i]
        r.t = r.t + dt
        local f = r.t / r.duration
        if f >= 1 then
            table.remove(self.rings, i)
        else
            r.curr = r.max * f
            r.alpha = r.startAlpha * (1 - f)
            r.width = r.startWidth * (1 - f * 0.4)
        end
    end
end


function Particles:draw()
    -- rings first so burst particles sit on top
    for _, r in ipairs(self.rings) do
        love.graphics.setColor(0.6, 0.9, 1, r.alpha)
        love.graphics.setLineWidth(r.width)
        love.graphics.circle("line", r.x, r.y, r.curr)
    end

    for _, p in ipairs(self) do
        love.graphics.setColor(p.color[1], p.color[2], p.color[3], p.a)
        if p.shape == "tri" then
            local s = p.r
            local a = p.angle or 0
            local ca, sa = math.cos(a), math.sin(a)
            local x1, y1 = p.x + ca * s, p.y + sa * s
            local x2, y2 = p.x + math.cos(a + 2.5) * s * 0.8, p.y + math.sin(a + 2.5) * s * 0.8
            local x3, y3 = p.x + math.cos(a - 2.5) * s * 0.8, p.y + math.sin(a - 2.5) * s * 0.8
            love.graphics.polygon("fill", x1, y1, x2, y2, x3, y3)
        else
            love.graphics.circle("fill", p.x, p.y, p.r)
        end
    end
end

function Particles:ring(x, y, strength)
    local s = strength or 800
    local maxR = 60 + math.min(140, s * 0.12)
    local duration = 0.28 + math.min(0.1, s / 5000)
    table.insert(self.rings, {
        x = x, y = y,
        max = maxR,
        curr = 0,
        duration = duration,
        t = 0,
        startAlpha = 0.35 + math.min(0.25, s / 4000),
        alpha = 0.4,
        startWidth = 7 + math.min(6, s / 800)
    })
end

function Particles:thump() end

function Particles:shatter(x, y, count, speed, color)
    count = count or 14
    speed = speed or 260
    color = color or {1, 0.9, 0.55}
    for i = 1, count do
        local angle = love.math.random() * math.pi * 2
        local spd = speed * (0.6 + love.math.random() * 0.9)
        local size = 3 + love.math.random() * 4
        table.insert(self, {
            x = x,
            y = y,
            vx = math.cos(angle) * spd,
            vy = math.sin(angle) * spd,
            a = 1,
            r = size,
            color = color
        })
    end
end
function Particles:chunks(x, y, count, speed, color)
    count = count or 18
    speed = speed or 320
    color = color or {1, 0.9, 0.55}
    for i = 1, count do
        local angle = love.math.random() * math.pi * 2
        local spd = speed * (0.6 + love.math.random() * 0.9)
        local size = 3.5 + love.math.random() * 5
        table.insert(self, {
            x = x,
            y = y,
            vx = math.cos(angle) * spd,
            vy = math.sin(angle) * spd,
            a = 1,
            r = size,
            color = color,
            shape = "tri",
            angle = love.math.random() * math.pi * 2
        })
    end
end
