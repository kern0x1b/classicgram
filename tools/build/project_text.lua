-- The text of a project's xmake.lua together with every project file it includes, followed recursively. The checks that
-- read requirements (the TDLib pin, the revenant pin) read this, so a requirement moved into an included file is still
-- checked. An includes() of an @addon is revenant's and is not followed; any other includes() names a file or a
-- directory (its xmake.lua) of the project and must exist.

local function resolve(directory, name)
    local target = path.join(directory, name)
    if os.isdir(target) then
        target = path.join(target, "xmake.lua")
    end
    return path.normalize(target)
end

-- read_file and is_file default to the project's files; the self-tests pass a table instead.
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
