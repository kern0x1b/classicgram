#import "TGPublicForwardFields.h"
#import "TGStrings.h"

long long TGPublicForwardChatId(id value) {
	return [value isKindOfClass:[NSNumber class]] ? [value longLongValue] : 0;
}

NSString *TGPublicForwardTitle(id value) {
	return [value isKindOfClass:[NSString class]] && [value length] ? value : TGStr_ChatList_UnnamedChat();
}

NSString *TGPublicForwardViews(id value) {
	return TGStr_Stats_RecentPostViews([value integerValue]);
}
