local UI = PLib.UI
local Layout = {}
UI.Layout = Layout

local floor, ceil, max, min = math.floor, math.ceil, math.max, math.min
local clamp = UI.Clamp

function Layout.GridColumns(width, minCell, gap)
    return max(1, floor((width + gap) / (minCell + gap)))
end

function Layout.GridCell(width, columns, gap)
    return floor((width - gap * (columns - 1)) / columns)
end

function Layout.VisibleRange(scroll, viewHeight, rowHeight, count)
    if count <= 0 or rowHeight <= 0 or viewHeight <= 0 then return 1, 0 end
    local first = max(1, floor(scroll / rowHeight) + 1)
    local last = min(count, ceil((scroll + viewHeight) / rowHeight))
    return first, last
end

function Layout.ClampScroll(scroll, contentHeight, viewHeight)
    return clamp(scroll, 0, max(0, contentHeight - viewHeight))
end

function Layout.FrameSize(screenW, screenH, spec, scale)
    local w = clamp(screenW * spec.w, spec.minW * scale, spec.maxW * scale)
    local h = clamp(screenH * spec.h, spec.minH * scale, spec.maxH * scale)
    return floor(min(w, screenW * 0.96)), floor(min(h, screenH * 0.94))
end

function Layout.Fit(x, y, w, h, screenW, screenH, margin)
    margin = margin or 4
    if x + w > screenW - margin then x = screenW - margin - w end
    if y + h > screenH - margin then y = screenH - margin - h end
    return max(margin, floor(x)), max(margin, floor(y))
end

function Layout.ScrollbarGrip(scroll, contentHeight, viewHeight, minGrip)
    if contentHeight <= viewHeight then return nil end
    local size = max(minGrip, floor(viewHeight * viewHeight / contentHeight))
    local travel = viewHeight - size
    local offset = floor(travel * scroll / (contentHeight - viewHeight))
    return offset, size
end

function Layout.Distribute(total, items, gap)
    local fixed, grow = 0, 0
    for _, item in ipairs(items) do
        if item.grow and item.grow > 0 then grow = grow + item.grow else fixed = fixed + (item.size or 0) end
    end
    local free = max(0, total - fixed - gap * max(0, #items - 1))
    local out, cursor = {}, 0
    for i, item in ipairs(items) do
        local size = (item.grow and item.grow > 0) and floor(free * item.grow / grow) or (item.size or 0)
        out[i] = { offset = cursor, size = size }
        cursor = cursor + size + gap
    end
    return out
end

function Layout.ColumnWidths(columns, total)
    local sum = 0
    for _, column in ipairs(columns) do sum = sum + (column.ratio or 1) end
    local widths, used = {}, 0
    for i, column in ipairs(columns) do
        widths[i] = i == #columns and (total - used) or floor(total * (column.ratio or 1) / sum)
        used = used + widths[i]
    end
    return widths
end
