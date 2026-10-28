#import <Foundation/Foundation.h>

typedef NS_ENUM(NSInteger, TGStorageChatTitleState) {
	TGStorageChatTitleStateOtherFiles = 0,
	TGStorageChatTitleStateNamed,
	TGStorageChatTitleStateUnavailable
};

TGStorageChatTitleState TGStorageChatTitleStateFor(int64_t chatId, NSDictionary *titles);
NSString *TGStorageChatTitleText(TGStorageChatTitleState state, NSString *title);
