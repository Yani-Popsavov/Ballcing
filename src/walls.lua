Walls = {
    list = {},
    moving = {}
}

function Walls:reset()
    self.list = {}
    self.moving = {}
end

function Walls:destroy(wall)
    if not wall then return end
    -- remove from moving list
    for i = #self.moving, 1, -1 do
        if self.moving[i] == wall then
            table.remove(self.moving, i)
            break
        end
    end
    -- remove from main list
    for i = #self.list, 1, -1 do
        if self.list[i] == wall then
            table.remove(self.list, i)
            break
        end
    end
end

function Walls:new(obj)
    local isMoving = obj.properties.moving == true
    local baseDirX = obj.properties.dirX or 0
    local baseDirY = obj.properties.dirY or 0
    if baseDirX == 0 and baseDirY == 0 then
        -- default: normal based on rotation (perpendicular to wall)
        baseDirX = math.cos(math.rad(obj.rotation) + math.pi * 0.5)
        baseDirY = math.sin(math.rad(obj.rotation) + math.pi * 0.5)
    end
    local dirLen = math.sqrt(baseDirX * baseDirX + baseDirY * baseDirY)
    if dirLen == 0 then dirLen = 1 end
    baseDirX, baseDirY = baseDirX / dirLen, baseDirY / dirLen

    local directionTick = tonumber(obj.properties.directionTick or obj.properties.flipInterval or obj.properties.tick)
    local wall = {
        currentWall = obj,
        x = obj.x,
        y = obj.y,
        w = obj.width,
        h = obj.height,
        r = math.rad(obj.rotation),
        type = obj.properties.type,
        color = nil,
        movingFlag = obj.properties.movingFlag or "nil",
        strength = obj.properties.strength,
        cameraOffsetX =  obj.properties.cameraOffsetX or 0,
        cameraOffsetY =  obj.properties.cameraOffsetY or 0,
        cameraZoom = obj.properties.cameraZoom or 1,
        properties = obj.properties,
        friction = obj.properties.friction or 0.8,
        isMoving = isMoving,
        hiddenEntitiesFlag = obj.properties.hiddenEntitiesFlag or nil,
        rangeX = obj.properties.rangeX or 0,
        rangeY = obj.properties.rangeY or 0,
        speed = obj.properties.speed or 1,
        checkpointSeterX = obj.properties.checkpointSeterX, 
        checkpointSeterY = obj.properties.checkpointSeterY,
        baseDirX = baseDirX,
        baseDirY = baseDirY,
        dirX = baseDirX,
        dirY = baseDirY,
        directionTick = directionTick,
        directionTimer = 0,
        directionSign = 1,
        t = love.math.random() * math.pi * 2,
        startX = obj.x,
        startY = obj.y,
        prevX = obj.x,
        prevY = obj.y,
        dx = 0,
        dy = 0,
        vx = 0,
        vy = 0
    }

   

    table.insert(self.list, wall)
    if isMoving then
        table.insert(self.moving, wall)
    end
end

function Walls:update(dt)
    for _, w in ipairs(self.moving) do
        w.t = w.t + dt * w.speed
        local ox = math.sin(w.t) * w.rangeX
        local oy = math.sin(w.t) * w.rangeY

        local targetX = w.startX + ox
        local targetY = w.startY + oy

        local px, py = w.prevX, w.prevY
        local dx = targetX - px
        local dy = targetY - py

        w.vx = dx / dt
        w.vy = dy / dt
        w.dx = dx
        w.dy = dy

        w.x = targetX
        w.y = targetY
        w.prevX = targetX
        w.prevY = targetY
    end

    for _, w in ipairs(self.list) do
        if w.directionTick and w.directionTick > 0 then
            w.directionTimer = w.directionTimer + dt
            if w.directionTimer >= w.directionTick then
                w.directionTimer = w.directionTimer - w.directionTick
                local oldDirX, oldDirY = w.dirX, w.dirY
                w.directionSign = -w.directionSign
                w.dirX = w.baseDirX * w.directionSign
                w.dirY = w.baseDirY * w.directionSign

                -- If the player is currently latched to this wall, place them on the new facing side
                if Player and Player.platformOn == w and w.dirX and w.dirY then
                    local cx, cy
                    if w.vertices and #w.vertices >= 2 then
                        local sumx, sumy = 0, 0
                        local count = #w.vertices / 2
                        for i = 1, #w.vertices, 2 do
                            sumx = sumx + w.vertices[i]
                            sumy = sumy + w.vertices[i+1]
                        end
                        cx, cy = sumx / count, sumy / count
                    else
                        local cos, sin = math.cos(w.r), math.sin(w.r)
                        local dx1, dy1 = w.w * cos, w.w * sin
                        local dx2, dy2 = -w.h * sin, w.h * cos
                        cx = w.x + (dx1 + dx2) * 0.5
                        cy = w.y + (dy1 + dy2) * 0.5
                    end

                    -- preserve tangential offset so player doesn't snap to center
                    local relX = Player.x - cx
                    local relY = Player.y - cy
                    local oldNlen = math.sqrt(oldDirX * oldDirX + oldDirY * oldDirY)
                    if oldNlen < 1e-4 then oldNlen = 1 end
                    local nx0, ny0 = oldDirX / oldNlen, oldDirY / oldNlen
                    local tx0, ty0 = -ny0, nx0
                    local tangential = relX * tx0 + relY * ty0

                    local offset = (Player.radius or 20) + 11
                    local px = cx + tx0 * tangential + w.dirX * offset
                    local py = cy + ty0 * tangential + w.dirY * offset

                    Player.x, Player.y = px, py
                    Player.platformOffsetX = px - w.x
                    Player.platformOffsetY = py - w.y
                    Player.vx, Player.vy = w.vx or 0, w.vy or 0
                end
            end
        end
    end
end

function Walls:draw()
    for _, w in ipairs(self.list) do
        local c = {0.7,0.7,0.7}
        if w.type == "wall_bounce" then c = {0.1, 1, 0.2}
        elseif w.type == "wall_sticky" then c = {0.4, 0.6, 1, 0.7}
        elseif w.type == "wall_boost" then c = {1, 0.65, 0.1}
        elseif w.type == "wall_killer" then c = {1, 0.1, 0.2}
        end
        w.color = c
        love.graphics.setColor(c[0+1], c[1+1], c[2+1])
        if w.vertices then
            love.graphics.polygon("fill", w.vertices)

            if (w.directionTick and w.directionTick > 0) or w.type == "wall_boost" then
                local minx, maxx = math.huge, -math.huge
                local miny, maxy = math.huge, -math.huge
                for i = 1, #w.vertices, 2 do
                    local vx, vy = w.vertices[i], w.vertices[i+1]
                    minx, maxx = math.min(minx, vx), math.max(maxx, vx)
                    miny, maxy = math.min(miny, vy), math.max(maxy, vy)
                end
                local cx = (minx + maxx) * 0.5
                local cy = (miny + maxy) * 0.5
                local size = math.max(12, math.min(maxx - minx, maxy - miny) * 0.45)
                local dx, dy = w.dirX or 0, w.dirY or 0
                local tipx = cx + dx * size * 0.6
                local tipy = cy + dy * size * 0.6
                local basex = cx - dx * size * 0.25
                local basey = cy - dy * size * 0.25
                local px, py = -dy, dx

                local arrowColor = w.type == "wall_boost" and {1, 0.85, 0.25, 1} or {1, 0.9, 0.2, 0.95}
                love.graphics.setColor(arrowColor[1], arrowColor[2], arrowColor[3], arrowColor[4])
                love.graphics.setLineWidth(3)
                love.graphics.line(basex, basey, tipx, tipy)
                local head = size * 0.35
                love.graphics.line(tipx, tipy, tipx - dx * head + px * head * 0.6, tipy - dy * head + py * head * 0.6)
                love.graphics.line(tipx, tipy, tipx - dx * head - px * head * 0.6, tipy - dy * head - py * head * 0.6)
                love.graphics.setLineWidth(1)
            end
        else
            local cos, sin = math.cos(w.r), math.sin(w.r)
            local dx1, dy1 = w.w*cos,   w.w*sin
	        local dx2, dy2 = -w.h*sin, w.h*cos
            local px1, py1 = w.x, w.y
	        local px2, py2 = w.x + dx1, w.y + dy1
	        local px3, py3 = w.x + dx1 + dx2, w.y + dy1 + dy2
	        local px4, py4 = w.x + dx2, w.y + dy2
            love.graphics.polygon("fill", px1,py1, px2,py2, px3,py3, px4,py4)

            if (w.directionTick and w.directionTick > 0) or w.type == "wall_boost" then
                local cx = (px1 + px2 + px3 + px4) * 0.25
                local cy = (py1 + py2 + py3 + py4) * 0.25
                local size = math.max(12, math.min(w.w, w.h) * 0.7)
                local dx, dy = w.dirX or 0, w.dirY or 0
                local tipx = cx + dx * size * 0.6
                local tipy = cy + dy * size * 0.6
                local basex = cx - dx * size * 0.25
                local basey = cy - dy * size * 0.25
                local px, py = -dy, dx

                local arrowColor = w.type == "wall_boost" and {1, 0.85, 0.25, 1} or {1, 0.9, 0.2, 0.95}
                love.graphics.setColor(arrowColor[1], arrowColor[2], arrowColor[3], arrowColor[4])
                love.graphics.setLineWidth(3)
                love.graphics.line(basex, basey, tipx, tipy)
                local head = size * 0.35
                love.graphics.line(tipx, tipy, tipx - dx * head + px * head * 0.6, tipy - dy * head + py * head * 0.6)
                love.graphics.line(tipx, tipy, tipx - dx * head - px * head * 0.6, tipy - dy * head - py * head * 0.6)
                love.graphics.setLineWidth(1)
            end
        end
    end
end

return Walls
