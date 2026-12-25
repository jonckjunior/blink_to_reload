-- fills a convex polygon. pts is a flat list: {x0, y0, x1, y1, ...}
-- respects fillp, so attacks can use it for telegraphs
function polyfill(pts, col)
    for y = 0, 127 do
        local l, r = 999, -999
        for i = 1, #pts, 2 do
            local x0, y0 = pts[i], pts[i + 1]
            local j = (i + 1) % #pts + 1
            local x1, y1 = pts[j], pts[j + 1]
            if (y0 <= y) != (y1 <= y) then
                local x = x0 + (y - y0) / (y1 - y0) * (x1 - x0)
                l = min(l, x)
                r = max(r, x)
            end
        end
        if l <= r then rectfill(l, y, r, y, col) end
    end
end

function triangle_points(x, y, r, a)
    local pts = {}
    for i = 0, 2 do
        add(pts, x + cos(a + i / 3) * r)
        add(pts, y + sin(a + i / 3) * r)
    end
    return pts
end
