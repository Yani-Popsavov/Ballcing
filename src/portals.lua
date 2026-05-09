Portals = {
    list = {}
}

function Portals:reset()
    self.list = {}
    self.lookup = {}
end

function Portals:new(obj)
    local name = obj.name ~= "" and obj.name or (obj.properties.id or ("p" .. tostring(#self.list + 1)))
    local target = obj.properties.target
    local r = obj.properties.radius or math.max(obj.width, obj.height) / 2
    local portal = {
        name = name,
        target = target,
        x = obj.x + obj.width / 2,
        y = obj.y + obj.height / 2,
        r = r,
        cameraOffsetX =  obj.properties.cameraOffsetX or 0,
        cameraOffsetY =  obj.properties.cameraOffsetY or 0,
        checkpointSeterX = obj.properties.checkpointSeterX, 
        checkpointSeterY = obj.properties.checkpointSeterY,
        cameraZoom = obj.properties.cameraZoom or 1,
        exitDirX = obj.properties.exitDirX  or 0,
        exitDirY = obj.properties.exitDirY or 0,
        exitSpeed = obj.properties.exitSpeed or obj.properties.exitVelocity,
        exitSpeedMultiplier = obj.properties.exitSpeedMultiplier or obj.properties.exitMult or 1,
        destroyOnExit = obj.properties.destroyOnExit == true
    }
    table.insert(self.list, portal)
    self.lookup[name] = portal
end

local function removePortal(self, portal)
    if not portal then return end
    if Particles and Particles.ring then
        Particles:ring(portal.x, portal.y, 700)
    end
    if Particles and Particles.burst then
        Particles:burst(portal.x, portal.y, 18, 320, false, {1, 0.16, 0.78})
    end
    self.lookup[portal.name] = nil
    for i, p in ipairs(self.list) do
        if p == portal then
            table.remove(self.list, i)
            break
        end
    end
end

function Portals:update(player)
    -- handle exit of the portal the player spawned at (for destroy-on-exit portals)
    if player.currentPortal then
        local p = player.currentPortal
        local dx = player.x - p.x
        local dy = player.y - p.y
        if dx * dx + dy * dy > (player.radius + p.r) ^ 2 then

            if p.checkpointSeterX ~= nil and p.checkpointSeterY ~= nil then
                Map.spawnX, Map.spawnY = p.checkpointSeterX , p.checkpointSeterY                     
            end

            if p.destroyOnExit then
                -- small delay so the player sees which portal blew up
                if not p._destroyAt then
                    p._destroyAt = love.timer.getTime() + 0.18
                end
            end
            player.currentPortal = nil
        end
    end

    -- timed destruction for marked portals
    local now = love.timer.getTime()
    for i = #self.list, 1, -1 do
        local p = self.list[i]
        if p._destroyAt and now >= p._destroyAt then
            removePortal(self, p)
        end
    end

    if player.portalCooldown > 0 then return end
    for _, p in ipairs(self.list) do
        local dx = player.x - p.x
        local dy = player.y - p.y
        if dx * dx + dy * dy <= (player.radius + p.r) ^ 2 then
            local dest = p.target and self.lookup[p.target]
            if dest then
                player:teleport(dest.x, dest.y)

                -- Directional launch: use dest exitDir if provided
                local dirX = dest.exitDirX or 0
                local dirY = dest.exitDirY or 0
                if dirX ~= 0 or dirY ~= 0 then
                    local len = math.sqrt(dirX * dirX + dirY * dirY)
                    dirX, dirY = dirX / len, dirY / len
                    local baseSpeed = dest.exitSpeed or math.sqrt(player.vx * player.vx + player.vy * player.vy)
                    if baseSpeed == 0 then baseSpeed = 900 end
                    baseSpeed = baseSpeed * (dest.exitSpeedMultiplier or 1)
                    player.vx = dirX * baseSpeed
                    player.vy = dirY * baseSpeed
                    player.desiredVx, player.desiredVy = player.vx, player.vy
                end

                player.portalCooldown = 0.4
                player.currentPortal = dest
                return
            end
        end
    end
end

function Portals:draw()
    for _, p in ipairs(self.list) do
        love.graphics.setColor(0.4, 0.6, 1, 0.7)
        love.graphics.circle("line", p.x, p.y, p.r)
        love.graphics.circle("line", p.x, p.y, p.r * 0.6)

       
    end
end

return Portals
