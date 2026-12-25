boss = {}
boss.__index = boss

-- patterns should be a list of functions that instantiate patterns
-- this is because we can't just assign current_pattern to patterns[i]
-- since it will not copy, and will just modify an existing pattern

-- every boss needs to implement:
-- new
-- move_update
-- check_collision_with_projectile
-- check_collision_with_player
-- draw_boss

function boss:new(hp)
    local p = {
        x = -50,
        y = -50,
        r = 4,
        hp = hp,
        max_hp = hp,
        patterns = {},
        current_pattern = nil,
        special_patterns = {},
        pattern_index = 1,
        state = "intro", -- intro | active
        state_t = 0,
        hurt_t = 0
    }
    return setmetatable(p, boss)
end

function boss:update()
    self.state_t += 1
    if self.hurt_t > 0 then self.hurt_t -= 1 end
    if self.state == "intro" then
        self:update_intro()
    elseif self.state == "active" then
        self:update_active()
    end
end

function boss:update_intro()
    -- example: small delay or animation
    if self.state_t > 80 then
        self.state = "active"
        self.state_t = 0
        shake = 10
    end
end

function boss:update_active()
    self:move_update()

    for p in all(self.special_patterns) do
        p:update()
    end

    if not self.current_pattern then
        self.current_pattern = self.patterns[self.pattern_index]()
        self.pattern_index += 1
        if self.pattern_index > #self.patterns then
            self.pattern_index = 1
        end
    else
        self.current_pattern:update()
        if self.current_pattern.done then
            self.current_pattern = nil
        end
    end
end

-- rings close in while the body flickers into existence
function boss:draw_intro()
    local k = self.state_t / 80
    for i = 1, 3 do
        circ(self.x, self.y, (1 - k) * i * 40, 8)
    end
    if rnd(1) < k * k then self:draw_boss() end
end

function boss:draw()
    if self.state == "intro" then
        self:draw_intro()
        return
    end

    -- active
    local attacks = self:all_attacks()

    for a in all(attacks) do
        if a:is_telegraph() then a:draw() end
    end

    for a in all(attacks) do
        if a:is_active() then a:draw() end
    end

    -- all white for a moment when hit
    if self.hurt_t > 0 then pal(8, 7) end
    self:draw_boss()
    pal()
end

function boss:all_attacks()
    local out = {}

    if self.current_pattern then
        for a in all(self.current_pattern.attacks) do
            add(out, a)
        end
    end

    for p in all(self.special_patterns) do
        for a in all(p.attacks) do
            add(out, a)
        end
    end

    return out
end

function boss:hit_by_projectile(projectile)
    projectile:explode()
    fx_burst(projectile.x, projectile.y, 8, 4, 10, 8)
    self.hurt_t = 4
    freeze = 2
    sfx(5)
    self:take_damage()
end

function boss:take_damage()
    self.hp -= 1
    if self.hp <= 0 then
        emit({ type = "boss_death" })
    elseif self.hp % 10 == 0 then
        -- every boss gets harder at 20 and 10
        shake = 12
        freeze = 5
        fx_ring(self.x, self.y, 5, 90, 20, 7)
        fx_ring(self.x, self.y, 5, 60, 20, 8)
        sfx(7)
        -- faster version of the same song
        if self.hp == 10 then play_song(menu.selected * 8 + 4) end
    end
end

function boss:die()
    for i = 1, 50 do
        local dx, dy = rnd(2) - 1, rnd(2) - 1
        particle:new(self.x + dx * 10, self.y + dy * 10, i, 3, 8)
    end
    fx_burst(self.x, self.y, 30, 8, 40, 7)
    fx_ring(self.x, self.y, 5, 120, 30, 7)
    freeze = 10
    shake = 20
    white_frame = 2
    sfx(8)
    music(-1, 500)
    save_time()
    world.boss = nil
end
