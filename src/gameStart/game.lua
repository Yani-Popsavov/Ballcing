local Game = {}
Game.__index = Game

function Game:new()
    local self = setmetatable({}, Game)
    return self
end

function Game:load()
    -- require systems here
    self.Map = require("src/map")        -- change paths to yours
    self.Player = require("src/player")
    self.Walls = require("src/walls")
    self.Particles = require("src/gameStart/particals")
    self.Debug = require("src/gameStart/debug")

    -- initialize systems
    if self.Map.load then self.Map:load() end
end

function Game:update(dt)
    if self.Map and self.Map.update then self.Map:update(dt) end
    if self.Player and self.Player.update then self.Player:update(dt) end
    if self.Walls and self.Walls.update then self.Walls:update(dt) end
    if self.Particles and self.Particles.update then self.Particles:update(dt) end
end

function Game:draw()
    if self.Map and self.Map.draw then self.Map:draw() end
    if self.Walls and self.Walls.draw then self.Walls:draw() end
    if self.Player and self.Player.draw then self.Player:draw() end
    if self.Particles and self.Particles.draw then self.Particles:draw() end
    if self.Debug and self.Debug.draw then
        self.Debug:draw(self.Player, self.World)
    end
end

function Game:keypressed(key)
    if key == "f3" and self.Debug then
        self.Debug.enabled = not self.Debug.enabled
    end
end

function Game:mousepressed(x, y, button)
    if self.Player and self.Player.mousePressed then
        self.Player:mousePressed(x, y, button)
    end
end

function Game:mousereleased(x, y, button)
    if self.Player and self.Player.mouseReleased then
        self.Player:mouseReleased(x, y, button)
    end
end

return Game