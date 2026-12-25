-- bouncy. it never stops

circle_boss = {}
circle_boss.__index = circle_boss
setmetatable(circle_boss, { __index = boss })

function circle_boss:new()
    local b = boss.new(self, 30)
    b.patterns = {
        circle_spiral,
        circle_bubbles,
        circle_bouncers
    }
    b.x = 100
    b.y = 40
    b.r = 8
    b.dx = -0.9
    b.dy = 0.7
    -- positive is wide, negative is tall
    b.squash = 0
    setmetatable(b, circle_boss)
    return b
end

-- moves anything with x, y, dx, dy and r, keeping it inside the arena
-- returns true when it hits a wall
function bounce(o)
    o.x += o.dx
    o.y += o.dy
    local x, y = mid(o.r, o.x, 127 - o.r), mid(o.r, o.y, 127 - o.r)
    local hit_x, hit_y = x != o.x, y != o.y
    if hit_x then o.dx *= -1 end
    if hit_y then o.dy *= -1 end
    o.x = x
    o.y = y
    return hit_x or hit_y, hit_x
end

function circle_boss:move_update()
    self.squash *= 0.85
    local hit, sideways = bounce(self)
    if hit then
        self.squash = sideways and -4 or 4
        fx_ring(self.x, self.y, 8, 18, 8, 8)
    end
end

function circle_boss:check_collision_with_projectile(projectile)
    return circle_collision(self.x, self.y, self.r, projectile.x, projectile.y, projectile.r)
end

function circle_boss:check_collision_with_player(player)
    return circle_collision(self.x, self.y, self.r - 1, player.x, player.y, player.r)
end

function circle_boss:draw_boss()
    local function body(r, col, draw_fn)
        local w, h = r + self.squash * r / 8, r - self.squash * r / 8
        draw_fn(self.x - w, self.y - h, self.x + w, self.y + h, col)
    end
    body(self.r, 8, ovalfill)
    -- hp visualization
    if self.hp < self.max_hp then body((1 - self.hp / self.max_hp) * self.r, 7, ovalfill) end
    body(self.r, 7, oval)
end

function circle_boss:take_damage()
    boss.take_damage(self)
    if self.hp == 20 then
        add(self.special_patterns, circle_moons(20, 0.008))
    end
    if self.hp == 10 then
        add(self.special_patterns, circle_moons(38, -0.005))
    end
end

-- patterns

-- a ball that flies away once it's active. start_fn decides where from
function flying_ball(r, start_t, tele, angle, start_fn)
    return ring_attack:new(0, 0, r, start_t, 100):with({
        tele = tele,
        solid = true,
        movement = function(a)
            if a:is_active() then
                a.x += cos(angle) * 1.3
                a.y += sin(angle) * 1.3
            else
                start_fn(a)
            end
        end
    })
end

function circle_spiral()
    local attacks = {}
    local angle, turn = rnd(1), rnd(1) < 0.5 and 0.09 or -0.09
    for i = 0, 44 do
        add(attacks, flying_ball(3, i * 6, 20, angle + i * turn, function(a)
            a.x = world.boss.x
            a.y = world.boss.y
        end))
    end
    return pattern.from_attacks(attacks)
end

-- big bubbles on the player, that pop into small ones
function circle_bubbles()
    local attacks = {}
    for i = 0, 4 do
        local bubble = ring_attack:new(0, 0, 16, i * 50, 10):with({ tele = 45, on_startup = start_on_player })
        add(attacks, bubble)
        for j = 0, 5 do
            add(attacks, flying_ball(2, i * 50 + 30, 25, j / 6 + i / 12, function(a)
                a.x = bubble.x
                a.y = bubble.y
            end))
        end
    end
    return pattern.from_attacks(attacks)
end

function circle_bouncers()
    local attacks = {}
    for i = 0, 2 do
        local angle = rnd(1)
        add(
            attacks,
            ring_attack:new(24 + i * 40, 24 + rnd(80), 9, i * 20, 280):with({
                dx = cos(angle) * 1.4,
                dy = sin(angle) * 1.4,
                movement = function(a)
                    if a:is_active() and bounce(a) then
                        fx_ring(a.x, a.y, 9, 15, 6, 8)
                    end
                end
            })
        )
    end
    return pattern.from_attacks(attacks)
end

-- three moons around the boss, until the end of the fight
function circle_moons(dist, speed)
    local attacks = {}
    for i = 0, 2 do
        local angle = i / 3
        add(
            attacks,
            ring_attack:new(0, 0, 3, 0, 9000):with({
                solid = true,
                movement = function(a)
                    angle += speed
                    a.x = world.boss.x + cos(angle) * dist
                    a.y = world.boss.y + sin(angle) * dist
                end
            })
        )
    end
    return pattern.from_attacks(attacks)
end
