local SOURCE = path.join("src", "TDLibClient", "TGClient.m")

local CONSTANT_SOURCES = {
    path.join("src", "TDLibClient", "TGClient.m"),
    path.join("src", "TDLibClient", "TGClient+Stories.m"),
}

local IMPORTS = {
    "#import \"TDLib.h\"",
    "#import \"TGClient+Private.h\"",
    "#import \"TGClient+Reactions.h\"",
    "#import \"TGClient+WebLinks.h\"",
    "#import \"TGClient+Files.h\"",
    "#import \"TGClient+ChatState.h\"",
    "#import \"TGClient+SecretChats.h\"",
    "#import \"TGClient+Bots.h\"",
    "#import \"TGClient+UpdateHandling.h\"",
    "#import \"TGFlattenChatState.h\"",
    "#import \"TGFlattenContext.h\"",
    "#import \"TGFlattenMessages.h\"",
    "#import \"TGMessagePresentation.h\"",
    "#import \"TGFlattenFiles.h\"",
    "#import \"TGFloodWaitMessage.h\"",
    "#import \"TGResultIsError.h\"",
    "#import \"TGLocalization.h\"",
    "#import \"TGStrings.h\"",
    "#import \"TGAccountManager.h\"",
}

local FUNCTIONS = {
    "NSString *TGSavedMessagesChatIdKey(void) {",
    "NSString *TGActiveUsername(TDUser *user) {",
    "NSDictionary *TGChatActionBarInfo(id actionBar) {",
    "NSInteger TGResultErrorCode(NSDictionary *result) {",
    "NSString *TGResultErrorMessage(NSDictionary *result) {",
    "NSInteger TGResultFloodWaitSeconds(NSDictionary *result) {",
    "TGFlattenContext *TGCurrentFlattenContext(void) {",
}

local METHODS = {
    "+ (nullable TGMessagePresentation *)presentationOfMessage:(nullable TDMessage *)message {",
    "- (void)capUserRegistriesIfNeeded {",
    "- (void)capSupergroupFlagRegistriesIfNeeded {",
}

local function split_lines(text)
    local out = {}
    for line in (text .. "\n"):gmatch("(.-)\n") do
        out[#out + 1] = line
    end
    return out
end

local function function_block(source, header)
    for i, line in ipairs(source) do
        if line == header then
            local out = {}
            for j = i, #source do
                out[#out + 1] = source[j]
                if source[j] == "}" then
                    return out
                end
            end
            raise("update_replay: " .. header .. " has no closing brace in " .. SOURCE)
        end
    end
    raise("update_replay: " .. header .. " is not defined in " .. SOURCE)
end

local function append(out, lines)
    for _, line in ipairs(lines) do
        out[#out + 1] = line
    end
    out[#out + 1] = ""
end

local function constant_lines(projectdir)
    local out = {}
    for _, name in ipairs(CONSTANT_SOURCES) do
        for _, line in ipairs(split_lines(io.readfile(path.join(projectdir, name)))) do
            if line:match('^NSString %*const TG[%w_]+ = @"[^"]*";$') then
                out[#out + 1] = line
            end
        end
    end
    return out
end

function generate(projectdir, outdir)
    local source = split_lines(io.readfile(path.join(projectdir, SOURCE)))
    local out = {}
    append(out, IMPORTS)
    append(out, constant_lines(projectdir))
    for _, header in ipairs(FUNCTIONS) do
        append(out, function_block(source, header))
    end
    out[#out + 1] = "@implementation TGClient (UpdateReplayRegistries)"
    out[#out + 1] = ""
    for _, header in ipairs(METHODS) do
        append(out, function_block(source, header))
    end
    out[#out + 1] = "@end"
    out[#out + 1] = ""
    local content = table.concat(out, "\n")
    os.mkdir(outdir)
    local file = path.join(outdir, "TGClientGlobalsReplay.m")
    if not (os.isfile(file) and io.readfile(file) == content) then
        io.writefile(file, content)
    end
end
