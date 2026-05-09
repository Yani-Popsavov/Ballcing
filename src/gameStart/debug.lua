Debug = {}
Debug.enabled = false

function Debug:draw(player)
    if not self.enabled then return end

    -- Draw Player velocity (arrow)
    local vx, vy = player.vx, player.vy
    love.graphics.setColor(1, 0, 0)
    love.graphics.setLineWidth(2)
    love.graphics.line(player.x, player.y, player.x + vx * 0.1, player.y + vy * 0.1)

    -- Draw Player desired velocity (target circle)
    local dvx, dvy = player.desiredVx, player.desiredVy
    local targetX = player.x + dvx * 0.1
    local targetY = player.y + dvy * 0.1
    love.graphics.setColor(0, 0, 1, 0.7)
    love.graphics.circle("line", targetX, targetY, 5)

    
end

function Debug:drawPanel(player)
        if not self.enabled then return end

    -- Draw rounded debug panel on the right with nicer styling
    local vx, vy = player.vx, player.vy
    local dvx, dvy = player.desiredVx, player.desiredVy

    local panelWidth, panelHeight = 220, 335
    local panelX, panelY = love.graphics.getWidth() - panelWidth - 10, 10
    love.graphics.setColor(0, 0, 0, 0.7)
    love.graphics.rectangle("fill", panelX, panelY, panelWidth, panelHeight, 8, 8) -- rounded corners

    -- Header bar
    love.graphics.setColor(0.2, 0.2, 0.2, 0.9)
    love.graphics.rectangle("fill", panelX, panelY, panelWidth, 20, 8, 8)
    love.graphics.setColor(1, 1, 1)
    love.graphics.print("PLAYER DEBUG", panelX + 10, panelY + 2)

    -- Variables list
    love.graphics.setColor(1, 1, 1)
    local line = 0
    local function printLine(text)
        love.graphics.print(text, panelX + 10, panelY + 25 + line * 18)
        line = line + 1
    end

    printLine(string.format("Position: %.1f, %.1f", player.x, player.y))
    printLine(string.format("Velocity: %.1f, %.1f", vx, vy))
    printLine(string.format("Desired V: %.1f, %.1f", dvx, dvy))
    printLine(string.format("Angle: %.1f", player.angle))
    printLine(string.format("Stuck: %s", tostring(player.stuck)))
    printLine(string.format("IsDragging: %s", tostring(player.isDragging)))
    local mx, my = love.mouse.getPosition()
    printLine(string.format("Mouse Position: %.1f, %.1f", mx, my))
    printLine(string.format("isOnPlatform: %s", tostring(player.isOnPlatform)))
    printLine(string.format("Platform: %s", tostring(player.platformOn)))
    printLine(string.format("Launch Mult: %.1f (-/=)", player.launchMultiplier))
    printLine(string.format("Friction: %.2f ([ / ])", player.surfaceFriction))
    printLine(string.format("Max Speed: %.0f (< / >)", player.maxSpeed))
    printLine(string.format("Max Substeps: %d ({ / })", player.maxSubsteps))
    printLine(string.format("SFX Vol: %.2f (, / .)", (SFX_VOLUME or 1)))
    printLine(string.format("Cam: %.1f, %.1f", (Camera and Camera.x or 0), (Camera and Camera.y or 0)))
end

return Debug
