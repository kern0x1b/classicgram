function byte_less(a, b)
    local length = math.min(#a, #b)
    for index = 1, length do
        local left, right = a:byte(index), b:byte(index)
        if left ~= right then
            return left < right
        end
    end
    return #a < #b
end

function contains(text, part)
    return text:find(part, 1, true) ~= nil
end
