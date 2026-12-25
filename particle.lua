particle = {}
particle.__index = particle
function particle:new(x, y, start, life, col)
    col = col or 7
    local p = {
        x = x,
        y = y,
        r = 0,
        t = 0,
        start_t = start,
        life = life,
        col = col
    }
    add(world.particles, p)
    setmetatable(p, particle)
    return p
end

function particle:update()
    if self.t < self.start_t then
        self.t += 1
        return
    end

    if self.life <= 0 then
        del(world.particles, self)
    end

    self.r += 0.5
    self.life -= 0.5
end

function particle:draw()
    if self.t >= self.start_t then
        circfill(self.x, self.y, self.r, self.col)
    end
end
-- fx: visual-only, never collides with anything
-- draw_fn(f, k) is called every frame, k goes from 0 to 1 over its life
fx = {}
fx.__index = fx

function fx:new(x, y, life, draw_fn, dx, dy)
    local f = {
        x = x,
        y = y,
        dx = dx or 0,
        dy = dy or 0,
        t = 0,
        life = life,
        draw_fn = draw_fn
    }
    setmetatable(f, fx)
    add(world.particles, f)
end

function fx:update()
    self.t += 1
    self.x += self.dx
    self.y += self.dy
    self.dx *= 0.9
    self.dy *= 0.9
    if self.t >= self.life then
        del(world.particles, self)
    end
end

function fx:draw()
    self:draw_fn(self.t / self.life)
end

-- a circle outline going from r0 to r1, fast at first
function fx_ring(x, y, r0, r1, life, col)
    fx:new(x, y, life, function(f, k)
        circ(f.x, f.y, r1 + (r0 - r1) * (1 - k) * (1 - k), col)
    end)
end

-- sparks flying in every direction
function fx_burst(x, y, n, speed, life, col)
    for i = 1, n do
        local a, s = i / n + rnd(0.1), speed * (0.3 + rnd(0.7))
        fx:new(x, y, life * (0.5 + rnd(0.5)), function(f)
            line(f.x, f.y, f.x - f.dx * 2, f.y - f.dy * 2, col)
        end, cos(a) * s, sin(a) * s)
    end
end
