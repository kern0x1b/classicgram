local function resolve(directory, name)
    local target = path.join(directory, name)
    if os.isdir(target) then
        target = path.join(target, "xmake.lua")
    end
    return path.normalize(target)
end

function collect(root_file, read_file, is_file)
    read_file = read_file or io.readfile
    is_file = is_file or os.isfile
    local parts, seen = {}, {}
    local function visit(file)
        file = (path.normalize(file):gsub("^%./", ""))
        if seen[file] then
            return
        end
        seen[file] = true
        if not is_file(file) then
            raise("%s is included by xmake but does not exist", file)
        end
        local text = read_file(file)
        parts[#parts + 1] = text
        for name in ("\n" .. text):gmatch('\n%s*includes%("([^"]+)"%)') do
            if not name:startswith("@") then
                visit(resolve(path.directory(file), name))
            end
        end
    end
    visit(root_file)
    return table.concat(parts, "\n")
end
