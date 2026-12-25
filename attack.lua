attack = {}
attack.__index = attack

-- once an attack is started, it starts with the telegraph phase
-- it stays there for a fixed (telegraph_timer) amount of frames
-- after that it will start being active. it will stay active for
-- active_t frames and then will be marked as done.
-- the pattern that uses the attack will then clean up all done attacks

-- start_t: the frame where the attack should start once a pattern is chosen for the boss
-- active_t: the number of frames the attack should be active for
-- example: attack:new(30, 60)
-- the attack will start after 30 frames of the pattern being activated
-- after 30 frames (1s) it will start the telegraph phase and stay there for telegraph_timer
-- once that is done, it will begin it's active phase for 60 frames (2s)

function attack:new(start_t, active_t)
    local a = {
        start_t = start_t,
        t = 0,
        active_t = active_t,
        done = false,
        movement = nil,
        on_startup = nil,
        phase = "telegraph"
    }
    setmetatable(a, self)
    return a
end

-- to be used as on_startup
function start_on_player(a)
    if world.player then
        a.x = world.player.x
        a.y = world.player.y
    end
end

-- sets any field at once. besides on_startup and movement, there is:
-- tele: telegraph frames, when it should differ from telegraph_timer
-- solid: no fill pattern while active
-- on_active: called once, when the telegraph ends
function attack:with(props)
    for k, v in pairs(props) do
        self[k] = v
    end
    return self
end

function attack:update()
    self:update_movement()

    if self.phase == "telegraph" and self.t >= (self.tele or telegraph_timer) then
        self.phase = "active"
        self.t = 0
        if self.on_active then self:on_active() end
    elseif self.phase == "active" and self.t >= self.active_t then
        self.phase = "done"
        self.done = true
    end

    self.t += 1
end

-- for attacks that require movement
function attack:update_movement()
    if self.movement then
        self.movement(self)
    end
end

function attack:is_telegraph() return self.phase == "telegraph" end
function attack:is_active() return self.phase == "active" end
-- true for the first frames of the active phase
function attack:is_fresh() return self:is_active() and self.t < 4 end

function attack:start_draw()
    -- small things are hard to read with a fill pattern
    if self.solid and self:is_active() then return 8 end

    -- this is just to flicker the drawing
    if frame_timer % 16 <= 8 then
        fillp(0xa5a5)
    else
        fillp(0x85a5)
    end

    if self:is_active() then return 8 end
    -- telegraph warms up right before it becomes active
    if self.t > (self.tele or telegraph_timer) - 12 then return 2 end
    return 1
end
function attack:end_draw()
    -- clear the pattern so it doesn't affect other things
    fillp()
end

-- each attack should implement its own draw and check_collision(player)

-- ring attack

ring_attack = {}
ring_attack.__index = ring_attack
setmetatable(ring_attack, { __index = attack })

-- ring has x and y coordinates with a radius of r
function ring_attack:new(x, y, r, start_t, active_t)
    local ra = attack.new(self, start_t, active_t)
    ra.x = x
    ra.y = y
    ra.r = r
    return ra
end

-- start_draw is just setting the pattern and color
-- to see if it's a telegraph or active attack
-- end draw cleans up everything
function ring_attack:draw()
    local col = self:start_draw()
    circfill(self.x, self.y, self.r, col)
    self:end_draw()
    if self:is_fresh() then circ(self.x, self.y, self.r, 7) end
end

-- basic two circle collision
function ring_attack:check_collision(player)
    local dx = player.x - self.x
    local dy = player.y - self.y
    -- balls can be far outside of the screen, and dx * dx overflows past 181
    if max(abs(dx), abs(dy)) > 99 then return false end
    local dist = dx * dx + dy * dy
    local radius = (self.r + player.r) * (self.r + player.r)
    return dist < radius
end

-- rectangle attack

rectangle_attack = {}
rectangle_attack.__index = rectangle_attack
setmetatable(rectangle_attack, { __index = attack })

function rectangle_attack:new(x0, y0, x1, y1, start_t, active_t)
    local ra = attack.new(self, start_t, active_t)
    ra.x0 = x0
    ra.y0 = y0
    ra.x1 = x1
    ra.y1 = y1
    return ra
end

function rectangle_attack:draw()
    local col = self:start_draw()
    rectfill(self.x0, self.y0, self.x1, self.y1, col)
    self:end_draw()
    if self:is_fresh() then rect(self.x0, self.y0, self.x1, self.y1, 7) end
end

function rectangle_attack:check_collision(player)
    return square_circle_collision(
        self.x0,
        self.y0,
        self.x1,
        self.y1,
        player.x,
        player.y,
        player.r
    )
end

-- beam attack: starts at x, y and crosses the screen with angle a
-- w is half of its thickness

beam_attack = {}
beam_attack.__index = beam_attack
setmetatable(beam_attack, { __index = attack })

function beam_attack:new(x, y, a, w, start_t, active_t)
    return attack.new(self, start_t, active_t):with({ x = x, y = y, a = a, w = w })
end

function beam_attack:draw()
    local x, y, ux, uy, w = self.x, self.y, cos(self.a), sin(self.a), self.w
    local ex, ey = x + ux * 180, y + uy * 180
    local col = self:start_draw()
    polyfill(
        {
            x - uy * w, y + ux * w,
            ex - uy * w, ey + ux * w,
            ex + uy * w, ey - ux * w,
            x + uy * w, y - ux * w
        }, col
    )
    self:end_draw()
    if self:is_active() then line(x, y, ex, ey, 7) end
end

function beam_attack:check_collision(player)
    local dx, dy, ux, uy = player.x - self.x, player.y - self.y, cos(self.a), sin(self.a)
    return dx * ux + dy * uy > 0 and abs(dx * uy - dy * ux) < self.w + player.r - 1
end

-- to be used as on_startup
function aim_from_boss(a)
    a.x = world.boss.x
    a.y = world.boss.y
    if world.player then
        a.a = atan2(world.player.x - a.x, world.player.y - a.y)
    end
end

-- poly attack: any convex shape, points in clockwise order
-- only the center of the player counts

poly_attack = {}
poly_attack.__index = poly_attack
setmetatable(poly_attack, { __index = attack })

function poly_attack:new(pts, start_t, active_t)
    return attack.new(self, start_t, active_t):with({ pts = pts })
end

function poly_attack:draw()
    polyfill(self.pts, self:start_draw())
    self:end_draw()
end

function poly_attack:check_collision(player)
    local pts = self.pts
    for i = 1, #pts, 2 do
        local j = (i + 1) % #pts + 1
        local x, y = pts[i], pts[i + 1]
        if (pts[j] - x) * (player.y - y) < (pts[j + 1] - y) * (player.x - x) then
            return false
        end
    end
    return true
end

-- wave attack: a hollow ring, 5 pixels thick

wave_attack = {}
wave_attack.__index = wave_attack
setmetatable(wave_attack, { __index = attack })

function wave_attack:new(start_t, active_t)
    return attack.new(self, start_t, active_t):with({ x = 0, y = 0, r = 14 })
end

function wave_attack:draw()
    local col = self:start_draw()
    for i = 0, 4 do
        circ(self.x, self.y, self.r - i, col)
    end
    self:end_draw()
    if self:is_active() then circ(self.x, self.y, self.r, 7) end
end

function wave_attack:check_collision(player)
    return abs(point_distance(self, player) - self.r + 2) < player.r + 1
end
