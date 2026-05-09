Collisions = {}

local function clamp(v, min, max)
    if v < min then return min end
    if v > max then return max end
    return v
end



local function circleRectCollision(player, wall)
    local cx, cy, r = player.x, player.y, player.radius
    local rx, ry, rw, rh = wall.x, wall.y, wall.w, wall.h
    local rot = wall.r or 0

    -- transform circle center into wall's local space (corner as origin)
    local tx = cx - rx
    local ty = cy - ry
    if rot ~= 0 then
        local c, s = math.cos(-rot), math.sin(-rot)
        local lx = tx * c - ty * s
        local ly = tx * s + ty * c
        tx, ty = lx, ly
    end

    -- AABB check in local space
    local nxLocal = clamp(tx, 0, rw)
    local nyLocal = clamp(ty, 0, rh)
    local dx = tx - nxLocal
    local dy = ty - nyLocal
    local dist2 = dx * dx + dy * dy

    if dist2 > r * r then
        return nil
    end

    local dist = math.sqrt(dist2)
    local normalX, normalY
    if dist ~= 0 then
        normalX, normalY = dx / dist, dy / dist
    else
        -- inside: push out along shallowest side
        local left = tx
        local right = rw - tx
        local top = ty
        local bottom = rh - ty
        local minSide = math.min(left, right, top, bottom)
        if minSide == left then normalX, normalY = -1, 0
        elseif minSide == right then normalX, normalY = 1, 0
        elseif minSide == top then normalX, normalY = 0, -1
        else normalX, normalY = 0, 1 end
        dist = 0
    end

    -- rotate normal back to world space
    if rot ~= 0 then
        local c, s = math.cos(rot), math.sin(rot)
        local wx = normalX * c - normalY * s
        local wy = normalX * s + normalY * c
        normalX, normalY = wx, wy
    end

    local penetration = r - dist
    return normalX, normalY, penetration
end

-- Circle vs convex polygon (vertices as {x1,y1,x2,y2,...})
local function circlePolygonCollision(player, verts)
    local cx, cy, r = player.x, player.y, player.radius
    local count = #verts
    local inside = true
    local closestDist2 = math.huge
    local closestNx, closestNy
    local closestPen = nil

    for i = 1, count, 2 do
        local j = (i + 2 <= count) and (i + 2) or 1
        local ax, ay = verts[i], verts[i+1]
        local bx, by = verts[j], verts[j+1]

        -- edge vector
        local ex, ey = bx - ax, by - ay
        local len2 = ex*ex + ey*ey
        if len2 == 0 then goto continue end

        -- project circle center onto edge segment
        local t = ((cx - ax) * ex + (cy - ay) * ey) / len2
        t = clamp(t, 0, 1)
        local px = ax + t * ex
        local py = ay + t * ey

        local dx = cx - px
        local dy = cy - py
        local dist2 = dx*dx + dy*dy

        -- signed distance to edge normal (outward normal is (ey,-ex))
        local nx, ny = ey, -ex
        local nlen = math.sqrt(nx*nx + ny*ny)
        nx, ny = nx / nlen, ny / nlen
        local signed = (cx - ax) * nx + (cy - ay) * ny
        if signed > 0 then inside = false end

        if dist2 < closestDist2 then
            closestDist2 = dist2
            local dist = math.sqrt(dist2)
            if dist ~= 0 then
                closestNx, closestNy = dx / dist, dy / dist
                closestPen = r - dist
            else
                closestNx, closestNy = nx, ny
                closestPen = r
            end
        end
        ::continue::
    end

    if closestDist2 == math.huge then return nil end
    if closestPen and closestPen >= 0 then
        return closestNx, closestNy, closestPen
    end
    return nil
end

function Collisions.resolvePlayer(player, walls, dt)
    local hitBounce = false
    local onSticky = false
    local stickyWall = nil
    local onIce = false
    local highestPen = 0
    local destroyedWalls = nil
    -- iterate to resolve multiple overlaps
    for _ = 1, 3 do
        local any = false
        for _, wall in ipairs(walls) do
            local nx, ny, pen
            if wall.vertices then
                nx, ny, pen = circlePolygonCollision(player, wall.vertices)
            else
                nx, ny, pen = circleRectCollision(player, wall)
            end
            if nx then
                if pen > highestPen then highestPen = pen end
                any = true
                local wtype = wall.type

                -- if already latched to a sticky wall, ignore all other walls
                if onSticky and stickyWall and wall ~= stickyWall then
                    goto continue
                end
                           
                -- breaker: skip resolution and blow through bounce walls
                local canBreak = player.breakerActive and Walls and Walls.destroy and
                    ((wtype == "wall_bounce") or (wtype == "wall_sticky" and player.breakerBreakAll))
                if canBreak then
                    wall._destroyed = true
                    destroyedWalls = destroyedWalls or {}
                    table.insert(destroyedWalls, wall)
                    local color = wall.color or {0.1, 1, 0.2}
                    if Particles and Particles.burst then Particles:burst(player.x, player.y, 32, 520, true, color) end
                    if Particles and Particles.ring then Particles:ring(player.x, player.y, 950, color) end
                    if Particles and Particles.chunks then Particles:chunks(player.x, player.y, 26, 420, color) end
                    if ScreenShake and ScreenShake.trigger then ScreenShake:trigger(16, 0.18) end
                    if Audio and Audio.play then Audio:play("crack") end
                    local props = wall.properties or {}
                    local slowmoFlag = props.slowmoOnBreak or props["slowmoOnBreak "] or props.slowmo or props.slowmoFx
                    if slowmoFlag then
                        SlowmoFX = SlowmoFX or {}
                        SlowmoFX.factor = props.slowmoFactor or props["slowmoFactor "] or 0.18
                        SlowmoFX.timer  = props.slowmoDuration or props["slowmoDuration "] or 0.6
                        SlowmoFX.zoom   = props.slowmoZoom or props["slowmoZoom "] or 1.45
                        SlowmoFX.zoomDuration = SlowmoFX.timer
                        if Camera and Camera.setZoomFX then
                            Camera:setZoomFX(SlowmoFX.zoom, SlowmoFX.zoomDuration)
                        end
                        if Camera and Camera.triggerKick then
                            Camera:triggerKick(1.5, 0.25)
                        end
                    end
                    goto continue
                end

                -- resolve position
                player.x = player.x + nx * pen
                player.y = player.y + ny * pen
                
                if wall.hiddenEntitiesFlag ~= nil and wall.hiddenEntitiesFlag == true and Map.hiddenEntitiesFlag == false then
                    Map.hiddenEntitiesFlag = true
                    Map:spawnHiddenEntities()                    
                end

                if wall.checkpointSeterX ~= nil and wall.checkpointSeterY ~= nil then
                    Map.spawnX, Map.spawnY = wall.checkpointSeterX , wall.checkpointSeterY                     
                end
                
                if wtype == "wall_sticky" then
                    onSticky = true
                    player.breakerActive = false
                    stickyWall = wall
                    player.platformOffsetX = player.x - wall.x
                    player.platformOffsetY = player.y - wall.y
                    player.vx, player.vy = wall.vx or 0, wall.vy or 0
                     
                    player:setStuck(0.35)
                    -- For flipping sticky walls, immediately align to the current facing side
                    if wall.directionTick and wall.dirX and wall.dirY then
                        local dirX, dirY = wall.dirX, wall.dirY
                        local len = math.sqrt(dirX * dirX + dirY * dirY)
                        if len < 1e-4 then len = 1 end
                        dirX, dirY = dirX / len, dirY / len

                        -- compute wall center
                        local cx, cy
                        if wall.vertices and #wall.vertices >= 2 then
                            local sumx, sumy = 0, 0
                            local count = #wall.vertices / 2
                            for i = 1, #wall.vertices, 2 do
                                sumx = sumx + wall.vertices[i]
                                sumy = sumy + wall.vertices[i+1]
                            end
                            cx, cy = sumx / count, sumy / count
                        else
                            local c, s = math.cos(wall.r or 0), math.sin(wall.r or 0)
                            local dx1, dy1 = wall.w * c, wall.w * s
                            local dx2, dy2 = -wall.h * s, wall.h * c
                            cx = wall.x + (dx1 + dx2) * 0.5
                            cy = wall.y + (dy1 + dy2) * 0.5
                        end

                        -- preserve tangential offset
                        local relX, relY = player.x - cx, player.y - cy
                        local tx, ty = -dirY, dirX
                        local tangential = relX * tx + relY * ty
                        local offset = (player.radius or 20) + 11
                        local px = cx + tx * tangential + dirX * offset
                        local py = cy + ty * tangential + dirY * offset
                        player.x, player.y = px, py
                        player.platformOffsetX = px - wall.x
                        player.platformOffsetY = py - wall.y
                    end
                    for _, hazard in ipairs(Hazards.list) do
                    if hazard.name == wall.movingFlag then
                        hazard.isMoving = true
                        
                    end
                     end
                    if Audio and Audio.play then Audio:play("stick") end
        
                elseif wtype == "wall_bounce" then
                    -- bounce outward along the wall's normal (perpendicular to its angle)
                    local approachSpeed = math.sqrt(player.vx * player.vx + player.vy * player.vy)
                    local fx, fy
                    if wall.directionTick and wall.directionTick > 0 and wall.dirX and wall.dirY then
                        local len = math.sqrt(wall.dirX * wall.dirX + wall.dirY * wall.dirY)
                        if len < 0.0001 then len = 1 end
                        fx, fy = wall.dirX / len, wall.dirY / len
                    else
                        local faceAngle = (wall.properties and wall.properties.facingAngle)
                            and math.rad(wall.properties.facingAngle) or (wall.r or 0) + math.pi * 0.5
                        fx, fy = math.cos(faceAngle), math.sin(faceAngle)
                        -- pick the normal that matches the side we hit
                        if fx * nx + fy * ny < 0 then
                            fx, fy = -fx, -fy
                        end
                    end

                    local bounceMultiplier = 1.05 + math.min(approachSpeed / 1500, 0.45) * wall.strength or 1
                    local damping = 0.9
                    local speedOut = approachSpeed * bounceMultiplier * damping

                    player.vx, player.vy = player:clampVelocity(fx * speedOut, fy * speedOut)
                    player.desiredVx, player.desiredVy = player.vx, player.vy
                    hitBounce = true

                    if Combo and Combo.addHit then Combo:addHit(approachSpeed) end
                    if Player and Player.impactSquash then
                        Player:impactSquash(nx, ny, math.min(1.2, approachSpeed / 1400))
                    end
                    
                    if approachSpeed > 900 then
                        if Particles and Particles.ring then Particles:ring(player.x, player.y, approachSpeed) end
                        if Camera and Camera.triggerKick then Camera:triggerKick(math.min(1.2, approachSpeed / 1400), 0.14) end
                    elseif approachSpeed > 700 then
                        if Camera and Camera.triggerKick then Camera:triggerKick(0.35, 0.1) end
                    end
                elseif wtype == "wall_killer" then
                    Map:respawnPlayer()

                    Map:reload()

                else -- solid and moving_platform default
                    -- cancel normal component when moving into wall
                    local dot = player.vx * nx + player.vy * ny
                    if dot < 0 then
                        player.vx = player.vx - dot * nx
                        player.vy = player.vy - dot * ny
                    end
                end
            end
            ::continue::
        end
        if not any then break end
    end

    if destroyedWalls and Walls and Walls.destroy then
        for _, w in ipairs(destroyedWalls) do
            Walls:destroy(w)
        end
    end


    player.isOnPlatform = onSticky
    player.platformOn = stickyWall
    if not onSticky then
        player.platformOffsetX = 0
        player.platformOffsetY = 0
    end

    -- visual effects
    if hitBounce then
        player.hit = true
        Particles:burst(player.x, player.y, 22, 200, true)
        if ScreenShake and ScreenShake.trigger then
            local speed = math.sqrt(player.vx * player.vx + player.vy * player.vy)
            ScreenShake:trigger(math.min(14, speed / 120), 0.12)
        end
        if Audio and Audio.play then Audio:play("bounce") end
    else
        player.hit = false
    end
end

-- Simple circular hazard check
function Collisions.checkHazards(player, hazards)
    if not hazards then return end
    for _, h in ipairs(hazards) do
        local dx = player.x - h.x
        local dy = player.y - h.y
        local r = (player.radius or 0) + (h.r or 0)
        if dx * dx + dy * dy <= r * r then
            if Map and Map.respawnPlayer then
                Map:respawnPlayer()
                Map:reload()
            end
            return
        end
    end
end

-- Trigger boosters (accelerators)
function Collisions.checkBoosts(player, boosts)
    if not boosts then return end
    for _, b in ipairs(boosts) do
        if (b.cooldown or 0) <= 0 then
            local dx = player.x - b.x
            local dy = player.y - b.y
            local hit = false
            if b.r then
                local r = (player.radius or 0) + (b.r or 0)
                hit = dx * dx + dy * dy <= r * r
            else
                -- AABB test
                if math.abs(dx) <= b.hw + (player.radius or 0) and math.abs(dy) <= b.hh + (player.radius or 0) then
                    hit = true
                end
            end

            if hit then
                local len = math.sqrt(b.dirX * b.dirX + b.dirY * b.dirY)
                if len < 0.0001 then len = 1 end
                local ux, uy = b.dirX / len, b.dirY / len
                local boost = b.power or 1400
                -- allow higher-than-normal top speed during boost
                player.vx, player.vy = player:clampVelocity(player.vx + ux * boost, player.vy + uy * boost, 1.8)
                player.desiredVx, player.desiredVy = player.vx, player.vy
                if player.activateBreaker then
                    player:activateBreaker(b.breakDuration or b.breakerDuration or 2)
                    player.breakerBreakAll = b.breakAllWalls or false
                end
                b.cooldown = b.triggerCooldown or 0.2
                if Particles and Particles.ring then Particles:ring(player.x, player.y, boost * 0.6) end
                if Audio and Audio.play then Audio:play("bounce") end
                if Camera and Camera.triggerKick then Camera:triggerKick(0.35, 0.08) end
            end
        end
    end
end


return Collisions
