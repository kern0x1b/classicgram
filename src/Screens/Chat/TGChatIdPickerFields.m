#import "TGChatIdPickerFields.h"
#import "TGStrings.h"

long long TGChatIdPickerChatId(id value) {
	return [value isKindOfClass:[NSNumber class]] ? [value longLongValue] : 0;
}

NSString *TGChatIdPickerTitle(id value) {
	return [value isKindOfClass:[NSString class]] && [value length] ? value : TGStr_ChatList_UnnamedChat();
}
