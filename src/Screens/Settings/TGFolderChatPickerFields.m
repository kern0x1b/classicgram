#import "TGFolderChatPickerFields.h"
#import "TGStrings.h"

long long TGFolderChatPickerChatId(id value) {
	return [value isKindOfClass:[NSNumber class]] ? [value longLongValue] : 0;
}

NSString *TGFolderChatPickerTitle(id value) {
	return [value isKindOfClass:[NSString class]] && [value length] ? value : TGStr_ChatList_UnnamedChat();
}

NSString *TGFolderChatPickerSubtitle(id value) {
	return [value isKindOfClass:[NSString class]] ? value : @"";
}
