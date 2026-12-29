local _, W = ...

-- Rank only public service attributes. Shuffle before a stable insertion sort
-- so exact ties never depend on names, table iteration or message order.
function W.rank(rows, fastest, random)
    random = random or math.random
    for i = #rows, 2, -1 do
        local j = random(i)
        rows[i], rows[j] = rows[j], rows[i]
    end
    local first, second = "fare", "waiting"
    if fastest then first, second = second, first end
    for i = 2, #rows do
        local row, j = rows[i], i
        while j > 1 do
            local prev = rows[j - 1]
            if prev[first] < row[first] or
               (prev[first] == row[first] and prev[second] <= row[second]) then break end
            rows[j] = prev
            j = j - 1
        end
        rows[j] = row
    end
    return rows
end

function W.location(row)
    return row.zone .. (row.spot == "" and "" or " - " .. row.spot)
end

function W.search(query, limit, fastest)
    local rows = {}
    for _, row in pairs(W.offers) do
        if row.expires > GetTime() and row.waiting < W.capacity and row.fare <= limit
           and W.location(row):lower():find(query:lower(), 1, true) then
            rows[#rows + 1] = row
        end
    end
    return W.rank(rows, fastest)
end

function W.money(silver)
    if silver == 0 then return "Free" end
    local gold, rest = math.floor(silver / 100), silver % 100
    if gold == 0 then return rest .. "s" end
    return gold .. "g" .. (rest > 0 and " " .. rest .. "s" or "")
end

function W.price(text)
    local gold, fraction = text:match("^(%d+)%.?(%d*)$")
    if not gold or #gold > 5 or #fraction > 2 then return end
    return tonumber(gold) * 100 + tonumber((fraction .. "00"):sub(1, 2))
end
