-- heavy. it takes space away from you

square_boss = {}
square_boss.__index = square_boss
setmetatable(square_boss, { __index = boss })

function square_boss:new()
    local b = boss.new(self, 30)
    b.patterns = {
        square_board,
        square_rows,
        square_room
    }
    b.l = 20
    -- it goes around the corners, clockwise
    b.corner = 0
    b.x, b.y = square_corner(0, 22)
    b.wait = 60
    b.speed = 0
    setmetatable(b, square_boss)
    return b
end

-- position of the i-th corner, m pixels away from the walls
function square_corner(i, m)
    i %= 4
    return (i == 0 or i == 3) and m or 127 - m, i < 2 and m or 127 - m
end

function square_boss:bounds()
    local h = self.l / 2
    return self.x - h, self.y - h, self.x + h, self.y + h
end

function square_boss:move_update()
    -- settles back after landing
    self.l += (20 - self.l) * 0.2

    if self.wait > 0 then
        self.wait -= 1
        if self.wait == 0 then
            self.corner += 1
            self.speed = 0
        end
        return
    end

    self.speed += 0.2
    local x, y = square_corner(self.corner, 22)
    local dir = unitary_vector(x - self.x, y - self.y)
    self.x += dir.x * self.speed
    self.y += dir.y * self.speed

    if point_distance(self, { x = x, y = y }) <= self.speed then
        self.x = x
        self.y = y
        self.l = 27
        self.wait = 90
        shake = 5
        fx_burst(x, y, 12, 5, 12, 7)
    end
end

function square_boss:check_collision_with_projectile(projectile)
    return self:check_collision_with_player(projectile)
end

function square_boss:check_collision_with_player(player)
    local x0, y0, x1, y1 = self:bounds()
    return square_circle_collision(x0, y0, x1, y1, player.x, player.y, player.r)
end

function square_boss:draw_boss()
    local x0, y0, x1, y1 = self:bounds()
    -- trembles right before leaving
    if self.wait > 0 and self.wait < 25 then
        local d = rnd(3) - 1.5
        x0 += d
        x1 += d
    end
    rectfill(x0, y0, x1, y1, 8)
    -- hp visualization
    local h = self.hp / self.max_hp * self.l / 2
    if self.hp < self.max_hp then rectfill(x0 + h, y0 + h, x1 - h, y1 - h, 7) end
    rect(x0, y0, x1, y1, 7)
end

function square_boss:take_damage()
    boss.take_damage(self)
    if self.hp == 20 then
        add(self.special_patterns, square_patrol(6, 0.0024))
    end
    if self.hp == 10 then
        add(self.special_patterns, square_patrol(38, -0.004))
    end
end

-- patterns

-- 4x4 chess board, flipping
function square_board()
    local attacks = {}
    for step = 0, 3 do
        for i = 0, 15 do
            local x, y = i % 4, flr(i / 4)
            if (x + y + step) % 2 == 0 then
                add(attacks, rectangle_attack:new(x * 32, y * 32, x * 32 + 31, y * 32 + 31, step * 45, 18))
            end
        end
    end
    return pattern.from_attacks(attacks)
end

-- walls crossing the arena, each one with a single gap
function square_rows()
    local attacks = {}
    local sideways = rnd(1) < 0.5
    local gap = 48
    for i = 0, 4 do
        -- always reachable from the previous one
        gap = mid(4, gap + rnd(100) - 50, 92)
        for side in all({ { -1, gap }, { gap + 31, 128 } }) do
            add(
                attacks,
                rectangle_attack:new(0, 0, 0, 0, i * 48, 125):with({
                    tele = 45,
                    movement = function(a)
                        local d = a:is_active() and a.t or 0
                        if sideways then
                            a.x0, a.y0, a.x1, a.y1 = d, side[1], d + 9, side[2]
                        else
                            a.x0, a.y0, a.x1, a.y1 = side[1], d, side[2], d + 9
                        end
                    end
                })
            )
        end
    end
    return pattern.from_attacks(attacks)
end

-- everything is dangerous, except for a room that wanders around
function square_room()
    local attacks = {}
    local way = rnd(1) < 0.5 and 1 or -1
    for i = 1, 4 do
        add(
            attacks,
            rectangle_attack:new(0, 0, 0, 0, 0, 270):with({
                movement = function(a)
                    local t = a:is_active() and a.t * way or 0
                    local x, y = 64 + sin(t * 0.0037) * 24, 64 + sin(t * 0.0055) * 24
                    local x0, y0, x1, y1 = x - 26, y - 26, x + 26, y + 26
                    local walls = {
                        { -1, -1, x0, 128 },
                        { x1, -1, 128, 128 },
                        { x0, -1, x1, y0 },
                        { x0, y1, x1, 128 }
                    }
                    a.x0, a.y0, a.x1, a.y1 = unpack(walls[i])
                end
            })
        )
    end
    return pattern.from_attacks(attacks)
end

-- two small squares doing laps, until the end of the fight
function square_patrol(m, speed)
    local attacks = {}
    for i = 0, 1 do
        local lap = i / 2
        add(
            attacks,
            rectangle_attack:new(0, 0, 0, 0, 0, 9000):with({
                solid = true,
                movement = function(a)
                    lap = (lap + speed) % 1
                    local corner = flr(lap * 4)
                    local k = lap * 4 - corner
                    local x0, y0 = square_corner(corner, m)
                    local x1, y1 = square_corner(corner + 1, m)
                    local x, y = x0 + (x1 - x0) * k, y0 + (y1 - y0) * k
                    a.x0, a.y0, a.x1, a.y1 = x - 4, y - 4, x + 4, y + 4
                end
            })
        )
    end
    return pattern.from_attacks(attacks)
end
