#import "TGBusinessStartPageScreenBridge.h"
#import "TGBusinessStartPageContent.h"
#import "TGBusinessService.h"
#import "TGStrings.h"
#import "TDLib.h"

@implementation TGBusinessStartPageScreenBridge {
	NSString *_titleText;
	NSString *_messageText;
	TDSticker *_sticker;
}

- (instancetype)init {
	self = [super init];
	if (self) {
		_titleText = @"";
		_messageText = @"";
	}
	return self;
}

- (TGBusinessStartPageContent *)content {
	TGBusinessStartPageContent *content = [[TGBusinessStartPageContent alloc] init];
	content.titleText = _titleText;
	content.messageText = _messageText;
	content.sticker = _sticker;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[TGBusinessService businessSettingsWithCompletion:^(TDBusinessInfo *info, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error != nil) {
			completion([NSError errorWithDomain:@"TGBusinessStartPageScreenBridge" code:0 userInfo:nil]);
			return;
		}
		TDBusinessStartPage *page = info.startPage;
		strongSelf->_titleText = page.title ?: @"";
		strongSelf->_messageText = page.message ?: @"";
		strongSelf->_sticker = page.sticker;
		completion(nil);
	}];
}

- (void)saveStartPage:(NSString *)titleText messageText:(NSString *)messageText sticker:(id)sticker completion:(void (^)(NSError *error))completion {
	NSString *title = [titleText stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
	NSString *message = [messageText stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
	BOOL empty = title.length == 0 && message.length == 0;
	[TGBusinessService setBusinessStartPageTitle:(empty ? nil : title) message:(empty ? nil : message) sticker:sticker completion:^(TDError *error) {
		completion(error == nil ? nil : [NSError errorWithDomain:@"TGBusinessStartPageScreenBridge" code:0 userInfo:nil]);
	}];
}

- (BOOL)hasSticker:(id)sticker {
	return sticker != nil;
}

- (NSString *)stickerText:(id)sticker {
	NSString *emoji = ((TDSticker *)sticker).emoji;
	return emoji.length ? emoji : TGStr_GroupInfo_SharedMediaNone();
}

- (void)setTitleText:(NSString *)value {
	_titleText = value;
}

- (void)setMessageText:(NSString *)value {
	_messageText = value;
}

- (void)pickedSticker:(id)sticker {
	_sticker = sticker;
}

- (void)removeSticker {
	_sticker = nil;
}

@end
