local CTORS = {
    action = "actionRow",
    destructive = "destructiveRow",
    value = "valueRow",
    disclosure = "disclosureRow",
    switch = "switchRow",
    link = "linkRow",
    text = "textRow",
    choice = "choiceRow",
    subtitle = "subtitleRow",
    image = "imageRow",
    avatar = "avatarRow",
    component = "componentRow",
}

local ORDER = {"value", "disclosure", "switch", "action", "destructive", "link", "choice", "subtitle", "avatar", "image", "text", "component"}

local LEGACY = {
    action_row = "action",
    destructive_row = "destructive",
    value_row = "value",
    switch_row = "switch",
    link_row = "link",
}

local HAND_WRITTEN = {"action", "destructive", "value", "switch", "link", "disclosure", "text"}

function ctors()
    return CTORS
end

function order()
    return ORDER
end

function legacy()
    return LEGACY
end

function hand_written()
    return HAND_WRITTEN
end
