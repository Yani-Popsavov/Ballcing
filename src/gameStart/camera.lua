Camera = {}
Camera.__index = Camera

function Camera:new()
    local self = setmetatable({}, Camera)
    self.x = 0
    self.y = 0
    self.tx = 0 -- smoothed target
    self.ty = 0
    self.smooth = 8
    self.zoom = 1
    self.zoomTarget = 1
    self.zoomFx = nil
    self.tilt = 0
    self.kickTime = 0
    self.kickDuration = 0.001
    self.kickRoll = 0
    self.kickOffsetX = 0
    self.kickOffsetY = 0
    self.lookX = 0
    self.lookY = 0
    self.cameraOffsetX = 300
    self.cameraOffsetY = 0
    self.zoomFx = nil

    self.bounds = { x1 = 0, y1 = 0, x2 = 1, y2 = 1 }
    return self
end

function Camera:setBounds(x1, y1, x2, y2)
    self.bounds.x1 = x1 or self.bounds.x1
    self.bounds.y1 = y1 or self.bounds.y1
    self.bounds.x2 = x2 or self.bounds.x2
    self.bounds.y2 = y2 or self.bounds.y2
end

local function clamp(v, a, b)
    if v < a then return a end
    if v > b then return b end
    return v
end

function Camera:update(dt, targetX, targetY)
    local w, h = love.graphics.getWidth(), love.graphics.getHeight()
    local targetZoom = self.zoom or 1
    local targetTilt = 0

    -- Desired camera centers on target with look-ahead
    if Player.platformOn then 
        self.cameraOffsetX = Player.platformOn.cameraOffsetX or 0
        self.cameraOffsetY = Player.platformOn.cameraOffsetY or 0
        self.zoom = Player.platformOn.cameraZoom or targetZoom
    elseif Player.currentPortal then
        self.cameraOffsetX = Player.currentPortal.cameraOffsetX or 0
        self.cameraOffsetY = Player.currentPortal.cameraOffsetY or 0
        self.zoom = Player.currentPortal.cameraZoom or targetZoom
    end
    -- Look-ahead based on velocity if available
    local lookX, lookY = 0, 0
    if Player and Player.vx and Player.vy then
        local speed = math.sqrt(Player.vx * Player.vx + Player.vy * Player.vy)
        local desiredLookX = clamp(Player.vx * 0.08, -140, 140)
        local desiredLookY = clamp(Player.vy * 0.05, -90, 90)
        local snap = 8 + math.min(10, speed / 120)
        self.lookX = self.lookX + (desiredLookX - self.lookX) * math.min(1, snap * dt)
        self.lookY = self.lookY + (desiredLookY - self.lookY) * math.min(1, (snap * 0.85) * dt)
        lookX, lookY = self.lookX, self.lookY

    -- Dynamic zoom/tilt: zoom in while aiming, zoom out when fast; tilt with x-velocity
    if Player.isDragging then
        targetZoom = 1.12
    else
        local zoomOut = math.min(speed / 2400, 0.08)
        targetZoom = 1.02 - zoomOut
        end

        targetTilt = math.max(-0.05, math.min(0.05, Player.vx / 3200))
    end

    -- Apply temporary zoom FX if active
    if self.zoomFx and self.zoomFx.t > 0 then
        self.zoomFx.t = self.zoomFx.t - dt
        local k = math.max(0, self.zoomFx.t) / (self.zoomFx.dur or 0.001)
        targetZoom = targetZoom + (self.zoomFx.z - 1) * k
        if self.zoomFx.t <= 0 then self.zoomFx = nil end
    end

    -- Apply temporary zoom FX if active
    if self.zoomFx and self.zoomFx.t > 0 then
        self.zoomFx.t = self.zoomFx.t - dt
        local k = math.max(0, self.zoomFx.t) / (self.zoomFx.dur or 0.001)
        targetZoom = targetZoom + (self.zoomFx.z - 1) * (1 - k)
        if self.zoomFx.t <= 0 then self.zoomFx = nil end
    end

    -- Softer easing to avoid motion sickness
    local zoomSmooth = (self.smooth or 8) * 0.35
    local tiltSmooth = (self.smooth or 8) * 0.3
    self.zoom = self.zoom + (targetZoom - self.zoom) * math.min(1, zoomSmooth * dt)
    self.tilt = self.tilt + (targetTilt - self.tilt) * math.min(1, tiltSmooth * dt)

    if self.kickTime > 0 then
        self.kickTime = math.max(0, self.kickTime - dt)
    end

    local viewW = w / (self.zoom or 1)
    local viewH = h / (self.zoom or 1)
    
    local desiredX = (targetX + lookX + self.cameraOffsetX) - viewW / 2
    local desiredY = (targetY + lookY + self.cameraOffsetY) - viewH / 2

    -- pre-smooth desired to reduce jitter at higher zoom
    self.tx = self.tx + (desiredX - self.tx) * math.min(1, (self.smooth * 1.1) * dt)
    self.ty = self.ty + (desiredY - self.ty) * math.min(1, (self.smooth * 1.1) * dt)

    -- Smooth follow
    self.x = self.x + (self.tx - self.x) * math.min(1, (self.smooth * 0.9) * dt)
    self.y = self.y + (self.ty - self.y) * math.min(1, (self.smooth * 0.9) * dt)

    -- Clamp to bounds
    self.x = clamp(self.x, self.bounds.x1, math.max(self.bounds.x2 - viewW, self.bounds.x1))
    self.y = clamp(self.y, self.bounds.y1, math.max(self.bounds.y2 - viewH, self.bounds.y1))
end

function Camera:attach()
    love.graphics.push()
    local w, h = love.graphics.getWidth(), love.graphics.getHeight()
    local kickFactor = (self.kickDuration > 0) and (self.kickTime / self.kickDuration) or 0
    local kickRoll = (self.kickRoll or 0) * kickFactor
    local kickX = (self.kickOffsetX or 0) * kickFactor
    local kickY = (self.kickOffsetY or 0) * kickFactor
    -- Center-based rotate/zoom so world feels anchored on screen center
    love.graphics.translate(w / 2, h / 2)
    love.graphics.rotate((self.tilt or 0) + kickRoll)
    love.graphics.scale(self.zoom or 1, self.zoom or 1)
    love.graphics.translate(-w / 2, -h / 2)
    love.graphics.translate(-(self.x + kickX), -(self.y + kickY))
end

function Camera:resetOffset()
    self.cameraOffsetX, self.cameraOffsetY = 300, 0
end

function Camera:detach()
    love.graphics.pop()
end

function Camera:triggerKick(strength, duration)
    self.kickDuration = duration or 0.18
    self.kickTime = self.kickDuration
    local amt = math.min(1, strength or 1)
    self.kickRoll = (love.math.random() * 2 - 1) * 0.06 * amt
    self.kickOffsetX = (love.math.random() * 2 - 1) * 12 * amt
    self.kickOffsetY = (love.math.random() * 2 - 1) * 12 * amt
end

function Camera:setZoomFX(factor, duration)
    self.zoomFx = { z = factor or 1.1, dur = duration or 0.25, t = duration or 0.25 }
end

function Camera:setZoomFX(factor, duration)
    self.zoomFx = { z = factor or 1.1, dur = duration or 0.25, t = duration or 0.25 }
end

return Camera
