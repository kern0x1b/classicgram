#import "TGStorageChatTitle.h"
#import "TGStrings.h"

TGStorageChatTitleState TGStorageChatTitleStateFor(int64_t chatId, NSDictionary *titles) {
	if (chatId == 0)
		return TGStorageChatTitleStateOtherFiles;
	NSString *title = titles[@(chatId)];
	return title.length ? TGStorageChatTitleStateNamed : TGStorageChatTitleStateUnavailable;
}

NSString *TGStorageChatTitleText(TGStorageChatTitleState state, NSString *title) {
	switch (state) {
		case TGStorageChatTitleStateOtherFiles: return TGStr_Storage_OtherFiles();
		case TGStorageChatTitleStateNamed: return title;
		case TGStorageChatTitleStateUnavailable: return TGStr_Settings_ValueUnavailable();
	}
	return nil;
}
