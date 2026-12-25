function draw_ui()
    if mode == "playing" then
        if world.boss and world.boss.draw_over then world.boss:draw_over() end
        -- draw borders
        local border_col = 7
        if world.player and world.player.hp == 2 then border_col = 9 end
        if world.player and world.player.hp == 1 then border_col = 8 end
        rect(0, 0, 127, 127, border_col)

        if win_time then
            rectfill(44, 54, 84, 74, 0)
            print_center(format_time(win_time), 64, 58, 7)
            if new_best then print_center("new best", 64, 66, 8) end
        end
    end
end

-- frame_timer starts at 0 with the fight, so it's also how long it took
function save_time()
    local best = dget(menu.selected)
    win_time = frame_timer
    -- it would overflow into a negative number after 18 minutes
    new_best = win_time > 0 and (best == 0 or win_time < best)
    if new_best then dset(menu.selected, win_time) end
end

-- frames to seconds, with one decimal place
function format_time(t)
    return flr(t / 30) .. "." .. flr(t % 30 / 3)
end

function print_center(txt, x, y, col)
    print(txt, x - #txt * 2, y, col)
end
