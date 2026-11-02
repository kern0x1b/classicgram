local function count(map)
    local total = 0
    for _ in pairs(map) do
        total = total + 1
    end
    return total
end

local function is_array(value)
    return count(value) > 0 and count(value) == #value
end

local function sorted_names(map)
    local names = {}
    for name in pairs(map) do
        table.insert(names, name)
    end
    table.sort(names, function (a, b)
        return tostring(a) < tostring(b)
    end)
    return names
end

local function type_matches(expected, value)
    if expected == "string" then
        return type(value) == "string"
    elseif expected == "integer" then
        return type(value) == "number" and math.floor(value) == value
    elseif expected == "number" then
        return type(value) == "number"
    elseif expected == "boolean" then
        return type(value) == "boolean"
    elseif expected == "array" then
        return type(value) == "table" and (is_array(value) or count(value) == 0)
    elseif expected == "object" then
        return type(value) == "table" and not is_array(value)
    end
    return false
end

local function in_list(list, value)
    for _, item in ipairs(list) do
        if item == value then
            return true
        end
    end
    return false
end

function errors_of(schema, value, where, out)
    out = out or {}
    if schema.type and not type_matches(schema.type, value) then
        table.insert(out, where .. " should be " .. schema.type)
        return out
    end
    if schema.const ~= nil and value ~= schema.const then
        table.insert(out, where .. " should be " .. tostring(schema.const))
    end
    if schema.enum and not in_list(schema.enum, value) then
        table.insert(out, where .. " should be one of " .. table.concat(schema.enum, ", "))
    end
    if type(value) == "string" then
        if schema.minLength and #value < schema.minLength then
            table.insert(out, where .. " is shorter than " .. string.format("%d", schema.minLength))
        end
        if schema.pattern and not value:find(schema.pattern) then
            table.insert(out, where .. " does not match " .. schema.pattern)
        end
    end
    if type(value) == "table" then
        if schema.minProperties and count(value) < schema.minProperties then
            table.insert(out, where .. " needs at least " .. string.format("%d", schema.minProperties) .. " entries")
        end
        for _, name in ipairs(schema.required or {}) do
            if value[name] == nil then
                table.insert(out, where .. " is missing '" .. name .. "'")
            end
        end
        for _, key in ipairs(sorted_names(value)) do
            local item = value[key]
            local child = where .. "/" .. tostring(key)
            if schema.propertyNames and type(key) == "string" and not key:find(schema.propertyNames.pattern) then
                table.insert(out, child .. " is not a valid name")
            end
            if schema.properties and schema.properties[key] then
                errors_of(schema.properties[key], item, child, out)
            elseif schema.additionalProperties == false then
                table.insert(out, child .. " is not an option of this file")
            elseif type(schema.additionalProperties) == "table" then
                errors_of(schema.additionalProperties, item, child, out)
            end
        end
        if schema.items and is_array(value) then
            for index, item in ipairs(value) do
                errors_of(schema.items, item, where .. "/" .. index, out)
            end
        end
    end
    return out
end

function validate(schema, value, where)
    return errors_of(schema, value, where or "$")
end
