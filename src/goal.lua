Goals = {
    list = {}
}

function Goals:reset()
    self.list = {}
end

function Goals:new(obj)
    local r = obj.properties.radius or math.max(obj.width, obj.height) / 2
    table.insert(self.list, {
        x = obj.x + obj.width / 2,
        y = obj.y + obj.height / 2,
        r = r
    })
end

function Goals:update(player)
    for _, g in ipairs(self.list) do
        local dx = player.x - g.x
        local dy = player.y - g.y
        local dist2 = dx * dx + dy * dy
        local rr = (player.radius + g.r) ^ 2
        if dist2 <= rr then
            if Victory and Victory.trigger then
                Victory:trigger(function()
                    if Map and Map.nextLevel then Map:nextLevel() end
                end)
            elseif Map and Map.nextLevel then
                Map:nextLevel()
            end
            return
        end
    end
end

function Goals:draw()
    love.graphics.setColor(0.2, 1, 0.5, 0.8)
    for _, g in ipairs(self.list) do
        love.graphics.circle("line", g.x, g.y, g.r)
        love.graphics.circle("fill", g.x, g.y, g.r * 0.4)
    end
end

return Goals
