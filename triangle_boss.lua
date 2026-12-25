triangle_boss = {}
triangle_boss.__index = triangle_boss
setmetatable(triangle_boss, { __index = boss })

function triangle_boss:new()
    local b = boss.new(self, 30)
    b.patterns = {
        triangle_spokes,
        triangle_shards,
        triangle_wedges
    }
    b.x = 64
    b.y = 30
    b.r = 11
    b.a = 0.25
    b.spin = 0.0025
    b.drift_t = 0
    -- frames it should stand still for
    b.hold = 0
    -- where it's charging to
    b.dash = nil
    setmetatable(b, triangle_boss)
    return b
end

function triangle_boss:move_update()
    self.a += self.spin

    if self.dash then
        local dir = unitary_vector(self.dash.x - self.x, self.dash.y - self.y)
        local pts = triangle_points(self.x, self.y, self.r, self.a)
        fx:new(0, 0, 8, function()
            for i = 1, 5, 2 do
                pset(pts[i], pts[i + 1], 8)
            end
        end)
        self.x += dir.x * 7
        self.y += dir.y * 7
        if point_distance(self, self.dash) < 7 then
            self.dash = nil
            shake = 5
            fx_burst(self.x, self.y, 8, 3, 10, 7)
        end
    elseif self.hold > 0 then
        self.hold -= 1
    else
        self.drift_t += 0.004
        self.x += (64 + cos(self.drift_t) * 38 - self.x) * 0.05
        self.y += (64 + sin(self.drift_t * 2) * 34 - self.y) * 0.05
    end
end

-- both use a circle a bit smaller than the drawn corners
function triangle_boss:check_collision_with_projectile(projectile)
    return circle_collision(self.x, self.y, 8, projectile.x, projectile.y, projectile.r)
end

function triangle_boss:check_collision_with_player(player)
    return circle_collision(self.x, self.y, 6, player.x, player.y, player.r)
end

function triangle_boss:draw_boss()
    local pts = triangle_points(self.x, self.y, self.r, self.a)
    polyfill(pts, 8)
    -- hp visualization
    polyfill(triangle_points(self.x, self.y, (1 - self.hp / self.max_hp) * self.r, self.a), 7)
    for i = 1, 5, 2 do
        local j = (i + 1) % 6 + 1
        line(pts[i], pts[i + 1], pts[j], pts[j + 1], 7)
    end
end

function triangle_boss:take_damage()
    boss.take_damage(self)
    if self.hp == 20 then
        add(self.patterns, triangle_charges)
    end
    if self.hp == 10 then
        add(self.special_patterns, pattern.from_attacks(triangle_crosshairs(300, 90)))
    end
end

-- patterns

-- one beam per corner, spinning with the body
function triangle_spokes()
    world.boss.hold = 210
    world.boss.spin *= -1
    local attacks = {}
    for i = 0, 2 do
        add(
            attacks,
            beam_attack:new(0, 0, 0, 3, 0, 150):with({ movement = function(a)
                a.x = world.boss.x
                a.y = world.boss.y
                a.a = world.boss.a + i / 3
            end })
        )
    end
    return pattern.from_attacks(attacks)
end

-- quick beams locked on where the player was
function triangle_shards()
    world.boss.hold = 170
    local attacks = {}
    for i = 0, 5 do
        add(attacks, beam_attack:new(0, 0, 0, 3, i * 24, 10):with({ tele = 38, on_startup = aim_from_boss }))
    end
    return pattern.from_attacks(attacks)
end

-- the arena is cut in 4 slices. first in pairs, then only one is safe
function triangle_wedges()
    local attacks = {}
    for i = 0, 3 do
        add(attacks, wedge(i, i % 2 * 45, 20))
    end
    local safe = flr(rnd(4))
    for step = 1, 3 do
        for i = 0, 3 do
            if i != safe then
                add(attacks, wedge(i, 55 + step * 50, 18))
            end
        end
        -- the next safe slice is always a neighbour
        safe = (safe + (rnd(1) < 0.5 and 1 or 3)) % 4
    end
    return pattern.from_attacks(attacks)
end

function wedge(i, start_t, active_t)
    local corners = { 0, 0, 127, 0, 127, 127, 0, 127 }
    local j = (i + 1) % 4
    return poly_attack:new(
        {
            corners[i * 2 + 1], corners[i * 2 + 2],
            corners[j * 2 + 1], corners[j * 2 + 2],
            SCREEN.hw, SCREEN.hh
        }, start_t, active_t
    )
end

-- locks a lane, then charges through it
function triangle_charges()
    local attacks = {}
    for i = 0, 2 do
        add(
            attacks,
            beam_attack:new(0, 0, 0, 6, i * 75, 10):with({
                tele = 42,
                on_startup = function(a)
                    world.boss.hold = 60
                    aim_from_boss(a)
                end,
                on_active = function(a)
                    -- walk along the lane until we find the wall
                    local x, y = a.x, a.y
                    while mid(12, x, 115) == x and mid(12, y, 115) == y do
                        x += cos(a.a) * 2
                        y += sin(a.a) * 2
                    end
                    world.boss.dash = { x = mid(12, x, 115), y = mid(12, y, 115) }
                end
            })
        )
    end
    return pattern.from_attacks(attacks)
end

-- thin beams from the walls, alternating columns and rows
function triangle_crosshairs(n, delay)
    local attacks = {}
    for i = 0, n - 1 do
        add(
            attacks,
            beam_attack:new(0, 0, 0, 2, i * delay, 8):with({
                tele = 45,
                on_startup = function(a)
                    if world.player then
                        if i % 2 == 0 then
                            a.x = world.player.x
                            a.a = 0.75
                        else
                            a.y = world.player.y
                        end
                    end
                end
            })
        )
    end
    return attacks
end
