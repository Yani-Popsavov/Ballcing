Player = {}
Player.__index = Player

function Player:new(x, y)
    local self = setmetatable({}, Player)

    -- ===== TUNING =====
    self.maxSpeed = 2000
    self.accelSmooth = 20
    self.surfaceFriction = 0.98
    self.baseFriction = self.surfaceFriction
    self.maxSubsteps = 8
    self.radius = 20
    self.launchMultiplier = 15
    self.maxDragDistance = 140

    -- ===== STATE =====
    self.x, self.y = x, y
    self.xOriginal, self.yOriginal = self.x, self.y
    self.vx, self.vy = 0, 0
    self.desiredVx, self.desiredVy = 0, 0

    self.isDragging = false
    self.stuck = false
    self.stuckTimer = 0
    self.stickyCooldown = 0
    self.lastStickNx, self.lastStickNy = 0, 0
    self.portalCooldown = 0
    self.invulnTimer = 0
    self.stickyContact = false
    self.hit = false
    self.isOnPlatform = false
    self.platformOn = nil
    self.platformOffsetX, self.platformOffsetY = 0, 0
    self.currentPortal = nil
    self.squashX, self.squashY = 1, 1
    self.squashTimer = 0
    self.squashTargetX, self.squashTargetY = 1, 1
    self.angle = 0
    self.trail = {}
    self.trailTimer = 0
    self.breakerTimer = 0
    self.breakerActive = false

    -- slow-mo resource (used while dragging)
    self.slowmoEnergy = 1       -- 0..1
    self.slowmoDrain = 0.65      -- per real second while dragging
    self.slowmoRegen = 0.55     -- per real second while not dragging

    return self
end

-- ================= UPDATE =================
function Player:update(dt)
    if self.portalCooldown > 0 then
        self.portalCooldown = math.max(0, self.portalCooldown - dt)
    end
    if self.invulnTimer > 0 then
        self.invulnTimer = math.max(0, self.invulnTimer - dt)
    end
   

    -- squash relax
    if self.squashTimer > 0 then
        self.squashTimer = math.max(0, self.squashTimer - dt)
        local t = 1 - (self.squashTimer / 0.18)
        self.squashX = self.squashX + (1 - self.squashX) * t
        self.squashY = self.squashY + (1 - self.squashY) * t
    end

     -- visuals
    if math.abs(self.vx) + math.abs(self.vy) > 0.01 then
        self.angle = math.atan2(self.vy, self.vx)
    end
    self.trailTimer = self.trailTimer - dt
    if self.trailTimer <= 0 then
        self.trailTimer = 0.02
        table.insert(self.trail, { x = self.x, y = self.y, a = 1 })
    end
    for i = #self.trail, 1, -1 do
        self.trail[i].a = self.trail[i].a - dt * 2
        if self.trail[i].a <= 0 then table.remove(self.trail, i) end
    end

    -- Drag handling 
    if self.isDragging then
        local mx, my = love.mouse.getPosition()
        local dx, dy = mx - (self.x - Camera.x), my - (self.y - Camera.y)
        local dist = math.sqrt(dx * dx + dy * dy)
        if dist > self.maxDragDistance then
            local s = self.maxDragDistance / dist
            dx, dy = dx * s, dy * s
            dist = self.maxDragDistance
        end
        local stretch = 1 + math.min(dist / self.maxDragDistance, 0.35)
        self.angle = math.atan2(-dy, -dx)
        self.squashX, self.squashY = stretch, 1 / stretch
        if not love.window.hasMouseFocus() then
            self:release(mx, my)
        end
    end

    -- follow platform while stuck
    if self.stuck and self.platformOn then
        self.x = (self.platformOn.x or 0) + (self.platformOffsetX or 0)
        self.y = (self.platformOn.y or 0) + (self.platformOffsetY or 0)
        self.vx = self.platformOn.vx or 0
        self.vy = self.platformOn.vy or 0
        return
    end

    -- carry with platform if flagged
    if self.isOnPlatform and self.platformOn then
        self.x = (self.platformOn.x or 0) + (self.platformOffsetX or 0)
        self.y = (self.platformOn.y or 0) + (self.platformOffsetY or 0)
        self.vx = self.platformOn.vx or self.vx
        self.vy = self.platformOn.vy or self.vy
    end

    -- intent and damping
    self.desiredVx, self.desiredVy = self:clampVelocity(self.desiredVx, self.desiredVy)
    local speedNow = math.sqrt(self.vx * self.vx + self.vy * self.vy)
    local accelFactor = 1 + math.min(speedNow / 800, 1) * 0.6
    self.vx = self.vx + (self.desiredVx - self.vx) * self.accelSmooth * accelFactor * dt
    self.vy = self.vy + (self.desiredVy - self.vy) * self.accelSmooth * accelFactor * dt

    self.vx, self.vy = self:clampVelocity(self.vx, self.vy)

    if math.abs(self.desiredVx) < 1 and math.abs(self.desiredVy) < 1 then
        self.vx, self.vy = self.vx * self.surfaceFriction, self.vy * self.surfaceFriction
    end

    -- substeps + collisions
    local speed = math.sqrt(self.vx * self.vx + self.vy * self.vy)
    local steps = math.max(1, math.ceil(speed * dt / (self.radius * 0.6)))
    steps = math.min(steps, self.maxSubsteps)
    local subdt = dt / steps
    for _ = 1, steps do
        self.x = self.x + self.vx * subdt
        self.y = self.y + self.vy * subdt
        if Collisions and Collisions.resolvePlayer then
            Collisions.resolvePlayer(self, Walls.list, subdt)
            if self.stuck then
                self.desiredVx, self.desiredVy = 0, 0
                break
            end
        end
    end

   
end

-- ================= INPUT =================
function Player:mousePressed(mx, my, button)
    if button ~= 1 then return end
    self.isDragging = true
    if Audio and Audio.play then Audio:play("grab") end
end

function Player:mouseReleased(mx, my, button)
    if button ~= 1 or not self.isDragging then return end
    self:release(mx, my)
end

function Player:release(mx, my)
    self.isDragging = false
    self.stuck = false
    local dx, dy = mx - (self.x - Camera.x), my - (self.y - Camera.y)
    local dist = math.sqrt(dx * dx + dy * dy)
    if dist > self.maxDragDistance then
        local s = self.maxDragDistance / dist
        dx, dy = dx * s, dy * s
    end
    self.desiredVx = -dx * self.launchMultiplier
    self.desiredVy = -dy * self.launchMultiplier
    if Audio and Audio.play then Audio:play("launch") end
end

-- ================= HELPERS =================
function Player:clampVelocity(vx, vy, maxMul)
    local maxSpeed = self.maxSpeed * (maxMul or 1)
    local speed = math.sqrt(vx * vx + vy * vy)
    if speed > maxSpeed then
        local k = maxSpeed / speed
        return vx * k, vy * k
    end
    return vx, vy
end

function Player:activateBreaker(t)
    self.breakerTimer = math.max(t or 2, 0)
    self.breakerActive = self.breakerTimer > 0
    self.breakerBreakAll = self.breakerBreakAll or false
end

function Player:stop()
    self.desiredVx, self.desiredVy = 0, 0
    self.vx, self.vy = 0, 0
    self.squashX, self.squashY = 1, 1
    self.squashTimer = 0
end

function Player:updateSlowmo(rawDt)
    if not self.slowmoEnergy then
        self.slowmoEnergy = 1
    end
    if self.isDragging then
        self.slowmoEnergy = math.max(0, self.slowmoEnergy - rawDt * self.slowmoDrain)
    else
        self.slowmoEnergy = math.min(1, self.slowmoEnergy + rawDt * self.slowmoRegen)
    end
end

function Player:getSlowmoPct()
    return math.max(0, math.min(1, self.slowmoEnergy or 0))
end

function Player:setStuck(t)
    self.stuck = true
    self.stuckTimer = math.min(t or 0.35, 0.45)
    self:stop()
end

function Player:respawn(x, y)
    Camera:resetOffset()
    self.x, self.y = x, y
    self.vx, self.vy = 0, 0
    self.desiredVx, self.desiredVy = 0, 0
    self.stuck, self.stuckTimer, self.stickyCooldown = false, 0, 0
    self.portalCooldown = 0
    self.invulnTimer = 0.5
    self.isOnPlatform = false
    self.platformOn = nil
    self.lastStickNx, self.lastStickNy = 0, 0
    self.squashX, self.squashY = 1, 1
    self.trail = {}
    self.trailTimer = 0
    self.hit = false
    self.squashTimer = 0
    self.slowmoEnergy = 1
    self.breakerTimer = 0
    self.breakerActive = false
    
end


function Player:teleport(x, y)
    self.x, self.y = x, y
    self.isOnPlatform, self.platformOn = false, nil
end


-- ================= DRAW =================
function Player:draw()
    -- Trail
    for _, t in ipairs(self.trail) do
        love.graphics.setColor(0.2, 0.8, 1, t.a)
        love.graphics.circle("fill", t.x, t.y, self.radius * 0.6)
    end

    -- Velocity-based halo
    local speed = math.sqrt(self.vx * self.vx + self.vy * self.vy)
    if speed > 120 then
        local glow = math.min(1, speed / 1800)
        love.graphics.setColor(0.4, 0.9, 1, 0.25 * glow)
        love.graphics.circle("fill", self.x, self.y, self.radius * (1.3 + glow * 0.9))
        love.graphics.setColor(0.9, 1, 1, 0.12 * glow)
        love.graphics.circle("line", self.x, self.y, self.radius * (1.5 + glow * 1.4))
    end

    -- Player body
    love.graphics.push()
    love.graphics.translate(self.x, self.y)
    love.graphics.rotate(self.angle)
    love.graphics.scale(self.squashX, self.squashY)
    local color = self.hit and {1,1,0} or {0.2, 0.8, 1}
    love.graphics.setColor(color)
    love.graphics.circle("fill", 0, 0, self.radius)
    love.graphics.pop()

    -- Respawn flash
    if self.invulnTimer > 0 then
        local alpha = 0.2 + 0.3 * (self.invulnTimer / 0.5)
        love.graphics.setColor(1,1,1,alpha)
        love.graphics.circle("line", self.x, self.y, self.radius + 4)
    end

    -- Drag visuals
    if self.isDragging then
        local mx, my = love.mouse.getPosition()
        local dx, dy = mx - (self.x - Camera.x), my - (self.y - Camera.y)
        local dist = math.sqrt(dx * dx + dy * dy)
        if dist > self.maxDragDistance then
            local s = self.maxDragDistance / dist
            dx, dy = dx * s, dy * s
            dist = self.maxDragDistance
        end
        love.graphics.setColor(1, 1, 1)
        love.graphics.line(self.x, self.y, self.x + dx, self.y + dy)
        local pct = dist / self.maxDragDistance
        love.graphics.setColor(0.4, 0.9, 1, 0.2 + pct * 0.3)
        love.graphics.circle("fill", self.x, self.y, self.radius + pct * 25)

        -- Power bar near the ball
        local barW, barH = 120, 12
        local bx = self.x - barW / 2
        local by = self.y - self.radius - 26
        love.graphics.setColor(0, 0, 0, 0.45)
        love.graphics.rectangle("fill", bx, by, barW, barH, 6, 6)
        love.graphics.setColor(0.2, 0.8, 1, 0.9)
        love.graphics.rectangle("fill", bx + 2, by + 2, (barW - 4) * pct, barH - 4, 4, 4)
        love.graphics.setColor(1,1,1,0.9)
        love.graphics.print(string.format("%d%%", math.floor(pct * 100)), bx + barW/2 - 12, by - 12)

        -- Charge shimmer rings
        local t = love.timer.getTime()
        for i = 1, 2 do
            local phase = (t * 2 + i * 0.4) % 1
            local r = self.radius + 18 + pct * 30 + phase * 10
            love.graphics.setColor(0.4, 0.9, 1, 0.15 * (1 - phase))
            love.graphics.circle("line", self.x, self.y, r)
        end
        -- Small sparkles around the ball
        love.graphics.setColor(0.8, 1, 1, 0.4)
        for i = 1, 10 do
            local a = t * 5 + i * 0.6
            local rr = self.radius + 12 + pct * 18
            local sx = self.x + math.cos(a) * rr
            local sy = self.y + math.sin(a) * rr
            love.graphics.circle("fill", sx, sy, 2)
        end

        -- Trajectory preview (simple frictional forecast)
        self:drawTrajectoryPreview(dx, dy)
    end

    -- Speed lines when moving fast (tighter and snappier)
    if speed > 650 then
        local t = love.timer.getTime()
        local dirx, diry = -self.vx / speed, -self.vy / speed
        local px, py = diry, -dirx -- perpendicular
        local streaks = math.min(8, 3 + math.floor(speed / 420))
        local lenBase = 55 + (speed - 650) * 0.16
        local lenMax = 180
        love.graphics.setLineWidth(3)
        for i = 1, streaks do
            local norm = (i - (streaks + 1) / 2) / streaks
            local wobble = math.sin(t * 11 + i * 2.3) * 0.55
            local off = (norm * 7 + wobble) * 6
            local sx = self.x + px * off
            local sy = self.y + py * off
            local len = math.min(lenMax, lenBase * (1 - math.abs(norm) * 0.4))
            local alpha = 0.1 + math.min(0.26, (speed - 650) / 1700) * (1 - math.abs(norm) * 0.45)
            love.graphics.setColor(0.3, 1, 1, alpha)
            love.graphics.line(sx, sy, sx + dirx * len, sy + diry * len)
            love.graphics.setColor(0.8, 1, 1, alpha * 0.55)
            love.graphics.setLineWidth(2)
            love.graphics.line(sx + px * 2, sy + py * 2, sx + px * 2 + dirx * (len * 0.65), sy + py * 2 + diry * (len * 0.65))
            love.graphics.setLineWidth(3)
        end
        love.graphics.setLineWidth(1)
    end
end

-- Predict and draw a dotted path based on current drag vector
function Player:drawTrajectoryPreview(dx, dy)
    local launchX, launchY = -dx * self.launchMultiplier, -dy * self.launchMultiplier
    local px, py = self.x, self.y
    local vx, vy = launchX, launchY
    local friction = 0.985
    local dt = 0.016

    love.graphics.setColor(1, 1, 1, 0.5)
    for i = 1, 28 do
        px = px + vx * dt
        py = py + vy * dt
        vx = vx * friction
        vy = vy * friction

        if i % 2 == 0 then
            local alpha = 0.6 * (1 - i / 28) + 0.1
            love.graphics.setColor(0.9, 1, 1, alpha)
            love.graphics.circle("fill", px, py, 4)
        end
    end
end

return Player
