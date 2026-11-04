function facade()
    return {
        "chats",
        "hiddenStoryPostersWithCompletion:",
        "setStorySender:isChat:storiesHidden:completion:",
        "activeStoriesForChat:completion:",
        "storyWithId:inChat:completion:",
        "markStoryRead:inChat:",
        "canPostStoryAsChat:completion:",
        "chatsToPostStoriesWithCompletion:",
        "postPhotoStoryAtPath:asChat:caption:privacy:userIds:activePeriod:areas:toProfile:progress:completion:",
        "postVideoStoryAtPath:duration:asChat:caption:privacy:userIds:activePeriod:areas:toProfile:progress:completion:",
        {"tdToggleStoryIsPostedToChatPageWithStoryPosterChatId:storyId:isPostedToChatPage:completion:", as = "setStoryIsPostedToChatPageWithStoryPosterChatId:storyId:isPostedToChatPage:completion:"},
        {"tdOpenStoryWithStoryPosterChatId:storyId:completion:", as = "openStoryWithStoryPosterChatId:storyId:completion:"},
        {"tdCloseStoryWithStoryPosterChatId:storyId:completion:", as = "closeStoryWithStoryPosterChatId:storyId:completion:"},
        {"tdDeleteStoryWithStoryPosterChatId:storyId:completion:", as = "deleteStoryWithStoryPosterChatId:storyId:completion:"},
        {"tdDeleteStoryAlbumWithChatId:storyAlbumId:completion:", as = "deleteStoryAlbumWithChatId:storyAlbumId:completion:"},
        {"tdSetStoryReactionWithStoryPosterChatId:storyId:reactionType:updateRecentReactions:completion:", as = "setStoryReactionWithStoryPosterChatId:storyId:reactionType:updateRecentReactions:completion:"},
        {"tdActivateStoryStealthModeWithCompletion:", as = "activateStoryStealthModeWithCompletion:"},
        {"tdGetInternalLinkTypeWithLink:completion:", as = "internalLinkTypeWithLink:completion:"},
        {"tdSearchPublicChatWithUsername:completion:", as = "publicChatWithUsername:completion:"},
    }
end
