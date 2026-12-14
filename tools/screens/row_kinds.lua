local ctors = {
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

local order = {"value", "disclosure", "switch", "action", "destructive", "link", "choice", "subtitle", "avatar", "image", "text", "component"}

local legacy = {
    action_row = "action",
    destructive_row = "destructive",
    value_row = "value",
    switch_row = "switch",
    link_row = "link",
}

local hand_written = {"action", "destructive", "value", "switch", "link", "disclosure", "text"}

return {
    ctors = ctors,
    order = order,
    legacy = legacy,
    hand_written = hand_written,
}
