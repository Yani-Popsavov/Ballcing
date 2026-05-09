Map = {}

function Map:load()
	self.currentLevel = 0
	self:reload()
    self:spawnPlayer()
end

function Map:reload()
    if Walls and Walls.reset then Walls:reset() end
    if Particles and Particles.reset then Particles:reset() end
    if Goals and Goals.reset then Goals:reset() end
    if Portals and Portals.reset then Portals:reset() end
    if Hazards and Hazards.reset then Hazards:reset() end
    if Boosts and Boosts.reset then Boosts:reset() end

	self:init()
end

function Map:init()
	self.level = STI("levels/Level"..self.currentLevel..".lua")
    
    -- map bounds in pixels
    self.widthPx = (self.level.width or 0) * (self.level.tilewidth or 16)
    self.heightPx = (self.level.height or 0) * (self.level.tileheight or 16)
	self:spawnEntities()
    self.hiddenEntitiesFlag = false
    self.level.layers.entities.visible = false
    self.level.layers.hiddenEntities.visible = false
    

    Camera:setBounds(0, 0, self.widthPx, self.heightPx)
    
end


function Map:spawnEntities()
    if self.level.layers.entities and self.level.layers.entities.objects then
        for _, obj in ipairs(self.level.layers.entities.objects) do
            if obj.type == "wall" then
                Walls:new(obj)
            elseif obj.type == "boost" or obj.type == "accelerator" then
                Boosts:new(obj)
            elseif obj.type == "goal" then
                Goals:new(obj)
            elseif obj.type == "portal" then
                Portals:new(obj)
            elseif obj.type == "hazard" then
                Hazards:new(obj)
            end
        end
    end

    
end

function Map:spawnHiddenEntities()
    if self.hiddenEntities == true then return end

        for _, obj in ipairs(self.level.layers.hiddenEntities.objects) do      
            if obj.type == "wall" then
               Walls:new(obj)
            elseif obj.type == "boost" or obj.type == "accelerator" then
               Boosts:new(obj)
            elseif obj.type == "goal" then
                Goals:new(obj)
            elseif obj.type == "portal" then
                Portals:new(obj)
            elseif obj.type == "hazard" then
                Hazards:new(obj)
            end
        end
    
end

function Map:spawnPlayer()
    if not (self.level.layers.player and self.level.layers.player.objects) then return end
    for _, obj in ipairs(self.level.layers.player.objects) do
        if obj.type == "player" and Player then
            Player = Player:new(obj.x, obj.y)
            self.spawnX, self.spawnY = obj.properties.checkpointX, obj.properties.checkpointY
        end
    end
end

function Map:nextLevel()
    local candidate = self.currentLevel + 1
    local path = "levels/Level" .. candidate .. ".lua"
    if love.filesystem.getInfo and love.filesystem.getInfo(path) then
        self.currentLevel = candidate
    else
        -- loop back if no more levels
        self:respawnPlayer(self.spawnX, self.spawnY)
    end
    self:reload()
end

function Map:respawnPlayer()
    if self.spawnX and self.spawnY and Player then
        Player:respawn(self.spawnX, self.spawnY)
    end
end

function Map:draw()
    self.level:draw()
end



return Map
