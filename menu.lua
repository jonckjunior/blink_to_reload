menu_bosses = { "square", "circle", "triangle", "eye" }

function menu_x(i)
    return i * 26 - 1
end

function update_menu()
    menu.t += 1
    menu.aim_x = stat(32)
    menu.aim_y = stat(33)

    for i = 1, #menu_bosses do
        if circle_collision(menu_x(i), 44, 8, menu.aim_x, menu.aim_y, 3) then
            menu.selected = i
        end
    end

    -- confirm
    if stat(34) & 1 > 0 then
        start_game(menu_bosses[menu.selected])
    end
end

function draw_menu()
    cls(0)
    local txt = "select your challenger"
    local txt_x = (SCREEN.w - #txt * 4) / 2
    print(txt, txt_x + 1, 20, 8)

    for i, id in pairs(menu_bosses) do
        local x, y, r, col = menu_x(i), 44, 2, 5
        if menu.selected == i then
            col = 8
            -- subtle pulse
            if sin(menu.t * 0.05) > 0.5 then r = 3 end
            -- selector brackets
            print("[", x - 8, y - 2, 7)
            print("]", x + 6, y - 2, 7)
        end

        local best = dget(i)
        print_center(best > 0 and format_time(best) or "-", x + 1, 54, menu.selected == i and 7 or 5)

        if id == "square" then
            rectfill(x - r, y - r, x + r, y + r, col)
        elseif id == "circle" then
            circfill(x, y, r, col)
        elseif id == "triangle" then
            polyfill(triangle_points(x, y + 1, r + 2, 0.25), col)
        else
            ovalfill(x - 4, y - r, x + 4, y + r, col)
            circfill(x, y, 1, 0)
        end
    end

    print(" e", 42, 90, 6)
    print("sdf", 42, 96, 6)
    print("+", 62, 93, 6)
    spr(2, 72, 90)
    spr(3, 82, 90)

    circfill(menu.aim_x, menu.aim_y, 1, 8)
end

function start_game(boss_id)
    next_boss = boss_id
    transition:start(
        function()
            set_mode("playing")
        end,
        nil,
        "into_playing"
    )
end
