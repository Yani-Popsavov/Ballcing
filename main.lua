require("src/gameStart/maneger")
require("libraries/lick")
gameStart()

function love.load()
     math.randomseed(os.time())

    Camera = Camera:new()
        Map:load()

end 
 
function love.update(dt)
    local rawDt = dt

    -- Update slow-mo resource (unscaled time)
    if Player and Player.updateSlowmo and not paused then
        Player:updateSlowmo(rawDt)
    end

    local hasJuice = Player and Player.getSlowmoPct and Player:getSlowmoPct() > 0
    local timeScale = (Player and Player.isDragging and hasJuice) and 0.1 or 1

    -- dramatic slow-mo FX (e.g., breakable walls)
    if SlowmoFX and SlowmoFX.timer and SlowmoFX.timer > 0 then
        SlowmoFX.timer = math.max(0, SlowmoFX.timer - rawDt)
        local fxFactor = SlowmoFX.factor or 1
        timeScale = math.min(timeScale, fxFactor)
        if Camera and Camera.setZoomFX and SlowmoFX.zoom then
            Camera:setZoomFX(SlowmoFX.zoom, SlowmoFX.zoomDuration or SlowmoFX.timer)
        end
    end
    SloMo = timeScale

    -- dt spike guard after scaling
    dt = math.min(dt * timeScale, 1/30)

    -- Pause handling
    if paused then
        if ScreenShake and ScreenShake.update then ScreenShake:update(dt) end
        return
    end

    if Victory and Victory.active then
        if Victory.update then Victory:update(dt) end
        if Camera and Camera.update and Player then Camera:update(dt, Player.x, Player.y) end
        return
    end

    local step = dt

    if Walls and Walls.update then Walls:update(step) end
    if Hazards and Hazards.update then Hazards:update(step) end
    if Boosts and Boosts.update then Boosts:update(step) end
    if Player and Player.update then Player:update(step) end
    if Goals and Goals.update and Player then Goals:update(Player) end
    if Portals and Portals.update and Player then Portals:update(Player) end
    if Collisions and Collisions.checkHazards and Player then Collisions.checkHazards(Player, Hazards.list) end
    if Collisions and Collisions.checkBoosts and Player then Collisions.checkBoosts(Player, Boosts.list) end
    if Particles and Particles.update then Particles:update(step) end
    if Combo and Combo.update then Combo:update(step) end
    if ScreenShake and ScreenShake.update then ScreenShake:update(step) end
    if Camera and Camera.update and Player then Camera:update(step, Player.x, Player.y) end
    if Victory and Victory.update then Victory:update(step) end
    
end

function love.draw()
    love.graphics.push()

    Camera:attach()
    

    -- Apply camera shake
    if ScreenShake and ScreenShake.amount and ScreenShake.amount > 0 and ScreenShake.time > 0 then
        local decay = ScreenShake.duration > 0 and (ScreenShake.time / ScreenShake.duration) or 1
        local shake = ScreenShake.amount * decay
        local ox = love.math.random() * 2 - 1
        local oy = love.math.random() * 2 - 1
        love.graphics.translate(ox * shake, oy * shake)
    end

    if Map and Map.draw then Map:draw() end
    if Walls and Walls.draw then Walls:draw() end
    if Hazards and Hazards.draw then Hazards:draw() end
    if Boosts and Boosts.draw then Boosts:draw() end
    if Goals and Goals.draw then Goals:draw() end
    if Portals and Portals.draw then Portals:draw() end
    if Player and Player.draw then Player:draw() end
    if Particles and Particles.draw then Particles:draw() end
    if Debug and Debug.draw then Debug:draw(Player) end


    Camera:detach() 
    love.graphics.pop()

    if Debug and Debug.drawPanel then Debug:drawPanel(Player) end 
    if Combo and Combo.draw then Combo:draw() end
    if Victory and Victory.draw then Victory:draw() end

    -- Slow-mo bar
    if Player and Player.getSlowmoPct then
        local pct = Player:getSlowmoPct()
        local barW, barH = 220, 14
        local x = (love.graphics.getWidth() - barW) / 2
        local y = 18

        love.graphics.setColor(0, 0, 0, 0.5)
        love.graphics.rectangle("fill", x - 6, y - 8, barW + 12, barH + 20, 10, 10)

        love.graphics.setColor(0.15, 0.17, 0.22, 0.9)
        love.graphics.rectangle("fill", x, y, barW, barH, 8, 8)
        love.graphics.setColor(0.4, 0.85, 1, 0.9)
        love.graphics.rectangle("fill", x + 2, y + 2, (barW - 4) * pct, barH - 4, 6, 6)

        -- edge glow
        love.graphics.setColor(0.8, 1, 1, 0.25)
        love.graphics.rectangle("line", x, y, barW, barH, 8, 8)

        love.graphics.setColor(1, 1, 1, 0.9)
        love.graphics.print("SLO-MO", x + barW / 2 - 22, y - 16)
        if pct <= 0 then
            love.graphics.setColor(1, 0.4, 0.4, 0.9)
            love.graphics.print("Recharge", x + barW / 2 - 28, y + barH + 4)
        end
    end

    if paused then
        love.graphics.setColor(0, 0, 0, 0.5)
        love.graphics.rectangle("fill", 0, 0, love.graphics.getWidth(), love.graphics.getHeight())
        love.graphics.setColor(1, 1, 1)
        local msg = {
            "Paused",
            "Controls:",
            " - Left Mouse: drag + release to launch",
            " - R: restart level",
            " - P: pause/resume",
            " - F3: debug overlay",
            "",
            
        }
        local text = table.concat(msg, "\n")
        love.graphics.printf(text, 0, love.graphics.getHeight() / 2 - 60, love.graphics.getWidth(), "center")
    end
end

function love.keypressed(key)
    if key == "f3" then
        Debug.enabled = not Debug.enabled
    elseif key == "p" then
        paused = not paused
    elseif key == "r" then
        paused = false
        Map:reload()
    elseif key == "-" then
        Player.launchMultiplier = math.max(5, Player.launchMultiplier - 1)
    elseif key == "=" then
        Player.launchMultiplier = math.min(40, Player.launchMultiplier + 1)
    elseif key == "[" then
        Player.surfaceFriction = math.max(0.5, Player.surfaceFriction - 0.02)
        Player.baseFriction = Player.surfaceFriction
    elseif key == "]" then
        Player.surfaceFriction = math.min(0.99, Player.surfaceFriction + 0.02)
        Player.baseFriction = Player.surfaceFriction
    elseif key == "," then
        if Audio and Audio.volume then Audio:volume(-0.05) end
    elseif key == "." then
        if Audio and Audio.volume then Audio:volume(0.05) end
    elseif key == "left" then
        Player.maxSpeed = math.max(400, Player.maxSpeed - 100)
    elseif key == "right" then
        Player.maxSpeed = math.min(2400, Player.maxSpeed + 100)
    elseif key == "{" then
        Player.maxSubsteps = math.max(2, Player.maxSubsteps - 1)
    elseif key == "}" then
        Player.maxSubsteps = math.min(12, Player.maxSubsteps + 1)
    end
end

function love.mousepressed(x, y, button)
    if paused then return end
    if Victory and Victory.active then
        Victory:finish()
        return
    end
    Player:mousePressed(x, y, button)
     
end

function love.mousereleased(x, y, button)
    if paused then return end
    if Victory and Victory.active then return end
    Player:mouseReleased(x, y, button)
end
