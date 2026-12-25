-- it blinks too

eye_boss = {}
eye_boss.__index = eye_boss
setmetatable(eye_boss, { __index = boss })

function eye_boss:new()
    local b = boss.new(self, 30)
    b.patterns = {
        eye_strikes,
        eye_waves,
        eye_gaze
    }
    b.x = 64
    b.y = 34
    b.r = 9
    -- 0 is open, 1 is shut
    b.lid = 1
    b.shut = false
    b.dark_t = 0
    setmetatable(b, eye_boss)
    return b
end

function eye_boss:move_update()
    self.lid = mid(0, self.lid + (self.shut and 0.12 or -0.12), 1)
    if self.hp <= 10 then
        self.dark_t = (self.dark_t + 1) % 210
    end
end

-- while shut it isn't really there, just like the player mid-blink
function eye_boss:check_collision_with_projectile(projectile)
    return self.lid < 0.8 and circle_collision(self.x, self.y, self.r, projectile.x, projectile.y, projectile.r)
end

function eye_boss:check_collision_with_player(player)
    return self.lid < 0.8 and circle_collision(self.x, self.y, 7, player.x, player.y, player.r)
end

function eye_boss:draw_boss()
    -- the iris looks at the player and grows as it loses hp
    local iris = 2.5 + (1 - self.hp / self.max_hp) * 4
    local look = { x = 0, y = 0 }
    if world.player then
        look = unitary_vector(world.player.x - self.x, world.player.y - self.y)
    end

    for i = -13, 13 do
        local x = self.x + i
        local h = 9 * (1 - self.lid) * (1 - i * i / 169)
        -- vertical slice of a circle, cut by the eyelids
        local function slice(r, dist, col)
            local d = i - look.x * dist
            if abs(d) <= r then
                local s = sqrt(r * r - d * d)
                local y = self.y + look.y * dist
                local y0, y1 = max(y - s, self.y - h), min(y + s, self.y + h)
                if y0 <= y1 then line(x, y0, x, y1, col) end
            end
        end
        line(x, self.y - h, x, self.y + h, 8)
        slice(iris, 3, 7)
        slice(1.5, 4, 0)
        pset(x, self.y - h, 7)
        pset(x, self.y + h, 7)
    end
end

-- last phase: the whole screen blinks
function eye_boss:draw_over()
    -- shut for a moment between 195 and 200
    local k = 1 - max(abs(self.dark_t - 197) - 3, 0) / 8
    if k <= 0 then return end
    for x = 0, 127 do
        local d = (x - 64) / 90
        local h = (1 - k) * 130 * (1 - d * d)
        if h < 64 then
            line(x, 0, x, 64 - h, 0)
            line(x, 64 + h, x, 127, 0)
            pset(x, 64 - h, 8)
            pset(x, 64 + h, 8)
        end
    end
end

function eye_boss:take_damage()
    boss.take_damage(self)
    if self.hp == 20 then
        self.echo = pattern:new({})
        add(self.special_patterns, self.echo)
    end
end

-- from hp 20 on, it answers every blink where the player landed
function eye_boss:on_player_blink(x, y)
    if self.echo then
        add(self.echo.attacks, ring_attack:new(x, y, 10, 0, 12):with({ tele = 40 }))
    end
end

-- patterns

-- marks a spot next to the player, shuts, and reopens there
function eye_strike(start_t)
    return ring_attack:new(0, 0, 18, start_t, 14):with({
        tele = 45,
        on_startup = function(a)
            local p = world.player or world.boss
            a.x = mid(18, p.x + rnd(30) - 15, 109)
            a.y = mid(18, p.y + rnd(30) - 15, 109)
        end,
        movement = function(a)
            if a:is_telegraph() and a.t > 34 then world.boss.shut = true end
        end,
        on_active = function(a)
            local b = world.boss
            fx_ring(b.x, b.y, 12, 2, 8, 7)
            b.x = a.x
            b.y = a.y
            b.shut = false
            shake = 4
        end
    })
end

function eye_strikes()
    local attacks = {}
    for i = 0, 3 do
        add(attacks, eye_strike(i * 60))
    end
    return pattern.from_attacks(attacks)
end

-- rings that cover the whole arena: the only way out is blinking through
function eye_waves()
    local attacks = { eye_strike(0) }
    for i = 0, 2 do
        add(
            attacks,
            wave_attack:new(60 + i * 55, 115):with({
                tele = 40,
                movement = function(a)
                    if a:is_active() then
                        a.r += 1.2
                    else
                        a.x = world.boss.x
                        a.y = world.boss.y
                    end
                end
            })
        )
    end
    return pattern.from_attacks(attacks)
end

-- a beam that keeps turning towards the player
function eye_gaze()
    return pattern.from_attacks({
        eye_strike(0),
        beam_attack:new(0, 0, 0, 4, 62, 160):with({
            on_startup = function(a)
                aim_from_boss(a)
                a.a += rnd(1) < 0.5 and 0.15 or -0.15
            end,
            movement = function(a)
                if world.player then
                    local target = atan2(world.player.x - a.x, world.player.y - a.y)
                    local diff = (target - a.a + 0.5) % 1 - 0.5
                    a.a += mid(-0.0025, diff, 0.0025)
                end
            end
        })
    })
end
