local png = import("png", {rootdir = os.scriptdir()})

local WALL_TOLERANCE = 10
local BUBBLE_FILLS = {0xFFFFFF, 0xD1F9AF}
local FILL_MATCH_TOLERANCE = 18
local EDGE_BLEND_MARGIN = 3
local MIN_BUBBLE_W, MIN_BUBBLE_H = 40, 20
local TAIL_BAND, TAIL_MIN_RUN = 10, 2
local AVATAR_SIDES = {38.0, 76.0}
local AVATAR_SIDE_PX = 76.0
local AVATAR_TOLERANCE_PX, AVATAR_BOTTOM_TOLERANCE_PX, AVATAR_OVERLAP_TOLERANCE_PX = 12, 12, 22
local AVATAR_SEARCH_LEFT_PX, HAS_AVATARS_MIN_INSET_PX, CLIPPED_EDGE_SLACK_PX = 90, 40, 2
local PLATE_MIN_W, PLATE_MIN_H, PLATE_MAX_H = 18, 12, 50
local PLATE_SEARCH_PX, PLATE_BAND_PX, PLATE_MOAT_PX, PLATE_MIN_BRIGHTNESS = 60, 40, 8, 180
local ERODE_KERNEL = 2
local DX = {1, -1, 0, 0}
local DY = {0, 0, 1, -1}

local function py(value)
    return value and "True" or "False"
end

local function show(value)
    return value == nil and "None" or tostring(value)
end

local function channel(c, i)
    return (c >> (16 - 8 * i)) & 255
end

local function close(a, b, tol)
    for i = 0, 2 do
        if math.abs(channel(a, i) - channel(b, i)) > tol then
            return false
        end
    end
    return true
end

local function fill_class(c)
    for _, f in ipairs(BUBBLE_FILLS) do
        if close(c, f, FILL_MATCH_TOLERANCE) then
            return f
        end
    end
    return nil
end

local function is_edge_blend(c, wall)
    for _, f in ipairs(BUBBLE_FILLS) do
        local ok = true
        for i = 0, 2 do
            local lo, hi = math.min(channel(wall, i), channel(f, i)), math.max(channel(wall, i), channel(f, i))
            if not (lo - EDGE_BLEND_MARGIN <= channel(c, i) and channel(c, i) <= hi + EDGE_BLEND_MARGIN) then
                ok = false
                break
            end
        end
        if ok then
            return true
        end
    end
    return false
end

local function wallpaper_color(px, w, top, bottom)
    local counts, order = {}, {}
    for y = top, bottom - 1, 2 do
        for x = 0, w - 1, 2 do
            local c = px[y * w + x]
            if not counts[c] then
                counts[c] = 0
                order[#order + 1] = c
            end
            counts[c] = counts[c] + 1
        end
    end
    local best
    for _, c in ipairs(order) do
        if best == nil or counts[c] > counts[best] then
            best = c
        end
    end
    return best
end

-- Depth-first growth in the order the Python version popped cells: the
-- order decides which pixels a blob keeps when it is sampled.
local function grow(w, box, visited, start, accept)
    visited[start] = true
    local stack, pts = {start}, {}
    while #stack > 0 do
        local key = table.remove(stack)
        pts[#pts + 1] = key
        local x, y = key % w, key // w
        for k = 1, 4 do
            local nx, ny = x + DX[k], y + DY[k]
            if box[1] <= nx and nx < box[3] and box[2] <= ny and ny < box[4] then
                local nk = ny * w + nx
                if not visited[nk] and accept(nk) then
                    visited[nk] = true
                    stack[#stack + 1] = nk
                end
            end
        end
    end
    return pts
end

local function bounds(pts, w)
    local minx, miny, maxx, maxy = math.huge, math.huge, -math.huge, -math.huge
    for _, key in ipairs(pts) do
        local x, y = key % w, key // w
        minx, miny = math.min(minx, x), math.min(miny, y)
        maxx, maxy = math.max(maxx, x), math.max(maxy, y)
    end
    return {minx, miny, maxx, maxy}
end

local function flood_regions(px, w, h, wall, top, bottom)
    local visited, regions = {}, {}
    for y = top, bottom - 1 do
        for x = 0, w - 1 do
            local k = y * w + x
            if not visited[k] then
                local fill = fill_class(px[k])
                if fill == nil then
                    visited[k] = true
                else
                    local pts = grow(w, {0, top, w, bottom}, visited, k, function(nk)
                        return close(px[nk], fill, FILL_MATCH_TOLERANCE)
                    end)
                    if #pts > 200 then
                        local box = bounds(pts, w)
                        if box[3] - box[1] >= MIN_BUBBLE_W and box[4] - box[2] >= MIN_BUBBLE_H then
                            local pixels = {}
                            for _, key in ipairs(pts) do
                                pixels[key] = true
                            end
                            regions[#regions + 1] = {box = box, fill = px[pts[26]], pixels = pixels}
                        end
                    end
                end
            end
        end
    end
    return regions
end

local function row_span(pixels, w, y, x0, x1)
    local lo, hi
    for x = math.max(x0, 0), math.min(x1, w - 1) do
        if pixels[y * w + x] then
            lo = lo or x
            hi = x
        end
    end
    return lo, hi
end

local function find_foreground_blobs(px, w, h, wall, x0, y0, x1, y1, exclude_bubble_fill, erode)
    x0, y0 = math.max(0, x0), math.max(0, y0)
    x1, y1 = math.min(w, x1), math.min(h, y1)
    local fg = {}
    for y = y0, y1 - 1 do
        for x = x0, x1 - 1 do
            local c = px[y * w + x]
            local background = close(c, wall, WALL_TOLERANCE)
                or (exclude_bubble_fill and (fill_class(c) ~= nil or is_edge_blend(c, wall)))
            if not background then
                fg[y * w + x] = true
            end
        end
    end
    if erode then
        local function at(x, y)
            return x >= 0 and y >= 0 and x < w and y < h and fg[y * w + x]
        end
        local eroded = {}
        for k in pairs(fg) do
            local x, y = k % w, k // w
            local ok = true
            for dx = -ERODE_KERNEL, ERODE_KERNEL do
                if not at(x + dx, y) then
                    ok = false
                    break
                end
            end
            if ok then
                for dy = -ERODE_KERNEL, ERODE_KERNEL do
                    if not at(x, y + dy) then
                        ok = false
                        break
                    end
                end
            end
            if ok then
                eroded[k] = true
            end
        end
        fg = eroded
    end
    local visited, blobs = {}, {}
    for y = y0, y1 - 1 do
        for x = x0, x1 - 1 do
            local k = y * w + x
            if not visited[k] then
                if not fg[k] then
                    visited[k] = true
                else
                    local pts = grow(w, {x0, y0, x1, y1}, visited, k, function(nk)
                        return fg[nk] == true
                    end)
                    blobs[#blobs + 1] = {box = bounds(pts, w), pixels = pts}
                end
            end
        end
    end
    return blobs
end

local function biggest(list)
    local best
    for _, b in ipairs(list) do
        if best == nil or #b.pixels > #best.pixels then
            best = b
        end
    end
    return best
end

local function check_avatar(px, w, h, wall, box, incoming)
    local minx, miny, maxx, maxy = box[1], box[2], box[3], box[4]
    if not incoming then
        return nil
    end
    local overlap_margin = math.floor(AVATAR_SIDE_PX * 0.3)
    local sx0 = math.max(0, minx - AVATAR_SEARCH_LEFT_PX)
    local sx1 = math.min(w, minx + overlap_margin)
    local sy0 = maxy - math.floor(AVATAR_SIDE_PX) - AVATAR_TOLERANCE_PX
    local sy1 = maxy + AVATAR_TOLERANCE_PX
    local blobs = find_foreground_blobs(px, w, h, wall, sx0, sy0, sx1, sy1, true, true)
    local candidates, partial = {}, {}
    for _, b in ipairs(blobs) do
        local bx0, by0, bx1, by1 = b.box[1], b.box[2], b.box[3], b.box[4]
        local bw, bh = bx1 - bx0, by1 - by0
        local side
        for _, s in ipairs(AVATAR_SIDES) do
            if bh >= s - AVATAR_TOLERANCE_PX * 2 then
                side = s
            end
        end
        if side then
            if bw < side - AVATAR_TOLERANCE_PX * 2 then
                if bx1 >= minx - 1 then
                    partial[#partial + 1] = b
                end
            elseif #b.pixels >= 0.4 * bw * bh then
                candidates[#candidates + 1] = b
            end
        end
    end
    if #candidates == 0 and #partial == 0 then
        return {found = false}
    end
    if #candidates == 0 then
        return {found = true, box = biggest(partial).box, aligned = false, overlaps_bubble = true, indented = false}
    end
    local avatar = biggest(candidates)
    local ax0, ay0, ax1, ay1 = avatar.box[1], avatar.box[2], avatar.box[3], avatar.box[4]
    local bottom_diff = math.abs(ay1 - maxy)
    local indented = ax1 <= minx + AVATAR_OVERLAP_TOLERANCE_PX
    return {
        found = true,
        box = avatar.box,
        aligned = bottom_diff <= AVATAR_BOTTOM_TOLERANCE_PX,
        bottom_diff = bottom_diff,
        overlaps_bubble = not indented,
        indented = indented,
    }
end

local function plate_sized(b)
    local bw, bh = b.box[3] - b.box[1], b.box[4] - b.box[2]
    return bw >= PLATE_MIN_W and bh >= PLATE_MIN_H and bh <= PLATE_MAX_H
end

local function find_plate_blob_outside(px, w, h, wall, x0, y0, x1, y1, touching_x)
    x0, y0 = math.max(0, x0), math.max(0, y0)
    x1, y1 = math.min(w, x1), math.min(h, y1)
    local function background(k)
        local c = px[k]
        return close(c, wall, WALL_TOLERANCE)
            or (math.abs(k % w - touching_x) <= PLATE_MOAT_PX and fill_class(c) ~= nil)
    end
    local visited = {}
    for y = y0, y1 - 1 do
        for x = x0, x1 - 1 do
            local k = y * w + x
            if not visited[k] then
                if background(k) then
                    visited[k] = true
                else
                    local pts = grow(w, {x0, y0, x1, y1}, visited, k, function(nk)
                        return not background(nk)
                    end)
                    local blob = {box = bounds(pts, w), pixels = pts}
                    if plate_sized(blob) then
                        return blob
                    end
                end
            end
        end
    end
    return nil
end

local function find_plate_blob_inside(px, w, h, wall, x0, y0, x1, y1)
    for _, b in ipairs(find_foreground_blobs(px, w, h, wall, x0, y0, x1, y1, true, false)) do
        if plate_sized(b) then
            local n = math.min(#b.pixels, 100)
            local sr, sg, sb = 0, 0, 0
            for i = 1, n do
                local c = px[b.pixels[i]]
                sr, sg, sb = sr + channel(c, 0), sg + channel(c, 1), sb + channel(c, 2)
            end
            if math.min(sr / n, sg / n, sb / n) >= PLATE_MIN_BRIGHTNESS then
                return b
            end
        end
    end
    return nil
end

local function check_plate(px, w, h, wall, box, incoming)
    local minx, miny, maxx, maxy = box[1], box[2], box[3], box[4]
    local by0, by1 = maxy - PLATE_BAND_PX, maxy + 8
    local sx0, sx1, touching_x
    if incoming then
        sx0, sx1, touching_x = maxx, maxx + PLATE_SEARCH_PX, maxx
    else
        sx0, sx1, touching_x = minx - PLATE_SEARCH_PX, minx, minx
    end
    local outside = find_plate_blob_outside(px, w, h, wall, sx0, by0, sx1, by1, touching_x)
    local ix0, ix1
    if incoming then
        ix0, ix1 = maxx - PLATE_SEARCH_PX, maxx
    else
        ix0, ix1 = minx, minx + PLATE_SEARCH_PX
    end
    ix0, ix1 = math.max(minx, ix0), math.min(maxx, ix1)
    local inside = find_plate_blob_inside(px, w, h, wall, ix0, math.max(miny, maxy - PLATE_BAND_PX), ix1, maxy)
    return {
        outside_found = outside ~= nil,
        outside_box = outside and outside.box,
        inside_found = inside ~= nil,
        inside_box = inside and inside.box,
    }
end

local function check_bubble(region, w)
    local minx, miny, maxx, maxy = region.box[1], region.box[2], region.box[3], region.box[4]
    local pixels = region.pixels
    local body_top = miny
    local body_bottom = maxy - TAIL_BAND
    if body_bottom <= body_top then
        body_bottom = miny + math.floor((maxy - miny) * 0.6)
    end
    local lefts, rights = {}, {}
    for y = body_top, math.max(body_top + 1, body_bottom) - 1 do
        local lo, hi = row_span(pixels, w, y, minx - 5, maxx + 5)
        if lo then
            lefts[#lefts + 1] = lo
            rights[#rights + 1] = hi
        end
    end
    if #lefts == 0 then
        return {tail = false, side = nil, bottom_curve = false, box = region.box}
    end
    local body_left, body_right = math.huge, -math.huge
    for i = 1, #lefts do
        body_left = math.min(body_left, lefts[i])
        body_right = math.max(body_right, rights[i])
    end
    local left_spur, right_spur = 0, 0
    for y = math.max(body_bottom, miny), maxy do
        local lo, hi = row_span(pixels, w, y, minx - 8, maxx + 8)
        if lo then
            if lo < body_left - 1 then
                left_spur = left_spur + 1
            end
            if hi > body_right + 1 then
                right_spur = right_spur + 1
            end
        end
    end
    local side
    if left_spur >= TAIL_MIN_RUN and left_spur >= right_spur then
        side = "left"
    elseif right_spur >= TAIL_MIN_RUN then
        side = "right"
    end
    local total, good = 0, 0
    for y = math.max(miny, maxy - 3), maxy do
        local lo, hi = row_span(pixels, w, y, minx - 8, maxx + 8)
        if lo then
            total = total + 1
            if hi - lo > 4 then
                good = good + 1
            end
        end
    end
    return {
        tail = left_spur >= TAIL_MIN_RUN or right_spur >= TAIL_MIN_RUN,
        side = side,
        bottom_curve = good >= 2 and good >= total - 1,
        box = region.box,
    }
end

local function drop_nested(regions)
    local kept = {}
    for i, region in ipairs(regions) do
        local x0, y0, x1, y1 = region.box[1], region.box[2], region.box[3], region.box[4]
        local inside = false
        for j, other in ipairs(regions) do
            local ox0, oy0, ox1, oy1 = other.box[1], other.box[2], other.box[3], other.box[4]
            if j ~= i and (ox1 - ox0) * (oy1 - oy0) > (x1 - x0) * (y1 - y0)
                and ox0 <= x0 and oy0 <= y0 and ox1 >= x1 and oy1 >= y1 then
                inside = true
                break
            end
        end
        if not inside then
            kept[#kept + 1] = region
        end
    end
    return kept
end

local function box_text(box)
    if box == nil then
        return "None"
    end
    return string.format("(%d, %d, %d, %d)", box[1], box[2], box[3], box[4])
end

local function analyse(path, from_x)
    local image = png.decode(path)
    local w, h, px = image.w, image.h, image.px
    if from_x then
        local nw = w - from_x
        local cropped = {}
        for y = 0, h - 1 do
            for x = 0, nw - 1 do
                cropped[y * nw + x] = px[y * w + x + from_x]
            end
        end
        w, px = nw, cropped
    end
    local top, bottom = math.floor(h * 0.11), math.floor(h * 0.90)
    local wall = wallpaper_color(px, w, top, bottom)
    local regions = {}
    for _, r in ipairs(flood_regions(px, w, h, wall, top, bottom)) do
        if (r.box[3] - r.box[1]) < w * 0.97 and (r.box[4] - r.box[2]) >= h * 0.035 then
            regions[#regions + 1] = r
        end
    end
    regions = drop_nested(regions)
    if #regions == 0 then
        print("no bubbles found")
        return 1
    end

    local min_left
    for _, r in ipairs(regions) do
        if close(r.fill, BUBBLE_FILLS[1], FILL_MATCH_TOLERANCE) and (min_left == nil or r.box[1] < min_left) then
            min_left = r.box[1]
        end
    end
    local has_avatars = min_left ~= nil and min_left >= HAS_AVATARS_MIN_INSET_PX
    print(string.format("chat shows avatars: %s (min incoming bubble left edge = %s)", py(has_avatars), show(min_left)))

    local order = {}
    for i, r in ipairs(regions) do
        order[i] = {region = r, index = i}
    end
    table.sort(order, function(a, b)
        if a.region.box[2] ~= b.region.box[2] then
            return a.region.box[2] < b.region.box[2]
        end
        return a.index < b.index
    end)

    local ok = true
    for i, entry in ipairs(order) do
        local r = entry.region
        local res = check_bubble(r, w)
        local minx, miny, maxx, maxy = r.box[1], r.box[2], r.box[3], r.box[4]
        local clipped = maxy >= bottom - CLIPPED_EDGE_SLACK_PX
        local status = res.tail and res.bottom_curve and "OK" or "FAIL"
        if clipped then
            status = "CLIPPED"
        end
        if status == "FAIL" then
            ok = false
        end
        print(string.format("bubble %d: box=(%d,%d)-(%d,%d) height=%d tail=%s side=%s bottom_curve=%s [%s]",
            i - 1, minx, miny, maxx, maxy, maxy - miny, py(res.tail), show(res.side), py(res.bottom_curve), status))
        if not clipped then
            local incoming = close(r.fill, BUBBLE_FILLS[1], FILL_MATCH_TOLERANCE)
            local avatar = has_avatars and check_avatar(px, w, h, wall, r.box, incoming) or nil
            if incoming and not has_avatars then
                print("  avatar: chat shows no avatars [SKIP]")
            end
            if avatar then
                if not avatar.found then
                    print("  avatar: none found in search band [SKIP]")
                else
                    local ax0, ay0, ax1, ay1 = avatar.box[1], avatar.box[2], avatar.box[3], avatar.box[4]
                    local a_status = avatar.aligned and not avatar.overlaps_bubble and "OK" or "FAIL"
                    if a_status == "FAIL" then
                        ok = false
                    end
                    print(string.format("  avatar: box=(%d,%d)-(%d,%d) bottom_diff=%s aligned=%s overlaps_bubble=%s [%s]",
                        ax0, ay0, ax1, ay1, show(avatar.bottom_diff), py(avatar.aligned), py(avatar.overlaps_bubble), a_status))
                    local indent_status = avatar.indented and not avatar.overlaps_bubble and "OK" or "FAIL"
                    if indent_status == "FAIL" then
                        ok = false
                    end
                    print(string.format("  indent: bubble_left=%d avatar_right=%d indented=%s [%s]",
                        minx, ax1, py(avatar.indented), indent_status))
                end
            end
            local plate = check_plate(px, w, h, wall, r.box, incoming)
            local p_status = plate.outside_found and not plate.inside_found and "OK" or "FAIL"
            if p_status == "FAIL" then
                ok = false
            end
            print(string.format("  plate: outside=%s box=%s inside_bubble=%s box=%s [%s]",
                py(plate.outside_found), box_text(plate.outside_box), py(plate.inside_found), box_text(plate.inside_box), p_status))
        end
    end
    return ok and 0 or 1
end

function commit_gate(candidates)
    local indexed = {}
    for name in os.iorunv("git", {"diff", "--cached", "--name-only", "--diff-filter=ACMR"}):gmatch("%S+") do
        indexed[name] = true
    end
    local staged = {}
    for _, candidate in ipairs(candidates) do
        if indexed[candidate] then
            staged[#staged + 1] = candidate
        end
    end
    if #staged == 0 then
        os.exit(0)
    end
    local shots = {}
    for shot in (os.getenv("BUBBLE_SCREENSHOT") or ""):gmatch("%S+") do
        shots[#shots + 1] = shot
    end
    if #shots > 0 then
        local status = 0
        for _, shot in ipairs(shots) do
            local code = analyse(shot, nil)
            status = code ~= 0 and code or status
        end
        os.exit(status)
    end
    print("commit refused: this commit touches bubble-cell geometry:")
    for _, path in ipairs(staged) do
        print("  " .. path)
    end
    print("a screenshot check cannot run inside a commit hook by itself - capture one on device (see the look-verify skill), then:")
    print("  BUBBLE_SCREENSHOT=/path/to/shot.png git commit ...")
    os.exit(1)
end

function main(...)
    local args = {...}
    local gate = false
    local files = {}
    for _, arg in ipairs(args) do
        if arg == "--commit-gate" then
            gate = true
        else
            files[#files + 1] = arg
        end
    end
    if gate then
        commit_gate(files)
    end
    if #args < 1 then
        print("usage: check-bubble-geometry.lua <screenshot.png> [--from-x <pixels>]")
        os.exit(2)
    end
    local from_x
    for i, arg in ipairs(args) do
        if arg == "--from-x" then
            from_x = math.floor(tonumber(args[i + 1]))
        end
    end
    os.exit(analyse(args[1], from_x))
end
