function entries()
    return {
        ["business/chat_links"] = {
            sections = {
                links = {
                    key = "linkId",
                    item = {linkId = "text", title = "text", subtitle = "text"},
                    cell = '<Cell title={item.title} subtitle={item.subtitle} titleStyle="bold17" detailStyle="system" detailLines={1} accessory="disclosure" onPress={{select: true}} />',
                },
            },
        },
    }
end
