local WORDS = path.join(os.scriptdir(), "words")
local MODULUS = 2147483648
local SEED = 20261101
local LISTS = {"small_talk", "notes", "plans", "shopping", "household", "rides", "photos", "trip", "games", "design", "brief", "replies", "leads", "days", "times", "places", "items"}

local loaded = {}
for _, name in ipairs(LISTS) do
    local list = {}
    for line in io.readfile(path.join(WORDS, name .. ".txt")):gmatch("[^\n]+") do
        list[#list + 1] = line
    end
    if #list == 0 then
        raise("demo faker: word list %s is empty", name)
    end
    loaded[name] = list
end

function seed()
    return SEED
end

function list(name)
    local words = loaded[name]
    if not words then
        raise("demo faker: no word list named %s", name)
    end
    return words
end

function derive(world_seed, index)
    return (world_seed * 1000003 + index * 7919 + 12345) % MODULUS
end

function new(start)
    local state = start % MODULUS
    local function step()
        state = (state * 1103515245 + 12345) % MODULUS
        return state >> 8
    end
    for _ = 1, 4 do
        step()
    end
    local faker = {}
    function faker.int(low, high)
        return low + step() % (high - low + 1)
    end
    function faker.pick(words)
        return words[faker.int(1, #words)]
    end
    function faker.chance(percent)
        return faker.int(1, 100) <= percent
    end
    return faker
end

function fill(template, values)
    return (template:gsub("{(%w+)}", function(key)
        local value = values[key]
        if value == nil then
            raise("demo faker: template has no value for {%s}: %s", key, template)
        end
        return value
    end))
end
