transition = { active = false, t = 0, active_t = 60 }

function transition:start(on_startup, on_finish, phase, delay)
    self.running = true
    self.active = false
    self.t = 0
    self.delay = delay or 0
    self.phase = phase
    self.on_finish = on_finish

    if on_startup then on_startup() end
end

function transition:update()
    if not self.running then return end

    if self.delay > 0 then
        self.delay -= 1
        if self.delay == 0 then
            self.active = true
            self.t = 0
        end
        return
    else
        self.active = true
    end

    -- visuals phase
    self.t += 1

    if self.t >= self.active_t then
        self.running = false
        self.active = false
        if self.on_finish then
            self.on_finish()
        end
    end
end
-- 30 -> 1s
-- 15 -> 0.5s
-- 8 -> 0.25s

transition_words = {
    into_playing = { "blink", "to", "reload" },
    into_menu = { "good", "job" },
    into_menu_player_death = { "try", "again" }
}

-- one word every 0.5s, each stays for 8 frames
function transition:draw()
    local word = transition_words[self.phase][flr(self.t / 15)]
    if word and self.t % 15 <= 8 then
        rectfill(0, 0, 127, 127, 0)
        self:print_centered(word)
    elseif self.phase == "into_menu" then
        rectfill(0, 0, 127, 127, 0)
    end
end

function transition:print_centered(txt)
    local len = #txt
    local start_x = (SCREEN.w - len * 4) / 2
    local start_y = SCREEN.h / 2
    print(txt, start_x, start_y, 7)
    shake = 4
    sfx(1)
end