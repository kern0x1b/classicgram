#import "TGChatFolderLinkPreviewFields.h"
#import "TGStrings.h"

long long TGChatFolderLinkPreviewChatId(id value) {
	return [value isKindOfClass:[NSNumber class]] ? [value longLongValue] : 0;
}

NSString *TGChatFolderLinkPreviewTitle(id value) {
	return [value isKindOfClass:[NSString class]] && [value length] ? value : TGStr_ChatList_UnnamedChat();
}
