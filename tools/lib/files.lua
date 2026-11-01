function write_if_changed(file, content)
    if os.isfile(file) and io.readfile(file) == content then
        return false
    end
    io.writefile(file, content)
    return true
end

function write_outputs(out_dir, outputs)
    os.mkdir(out_dir)
    local written, removed = 0, 0
    for file, content in pairs(outputs) do
        if write_if_changed(path.join(out_dir, file), content) then
            written = written + 1
        end
    end
    for _, existing in ipairs(os.files(path.join(out_dir, "*"))) do
        if not outputs[path.filename(existing)] then
            os.rm(existing)
            removed = removed + 1
        end
    end
    return written, removed
end
