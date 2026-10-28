#import "TGStorageChatTitle.h"
#import "TGStrings.h"

NSString *TGStorageChatRowTitle(int64_t chatId, NSDictionary *titles) {
	NSString *title = titles[@(chatId)];
	if (title.length)
		return title;
	return chatId == 0 ? TGStr_Storage_OtherFiles() : TGStr_Storage_UnknownChat();
}
