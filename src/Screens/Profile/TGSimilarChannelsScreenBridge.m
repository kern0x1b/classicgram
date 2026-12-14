#import "TGSimilarChannelsScreenBridge.h"
#import "TDLib.h"
#import "TGSimilarChannelsContent.h"
#import "TGProfileStyle.h"
#import "TGLocalization.h"
#import "TGStrings.h"

@interface TGSimilarChannelsRow : NSObject <TGSimilarChannelsItem>

@property (nonatomic, assign) long long chatId;
@property (nonatomic, copy) NSString *title;

@end

@implementation TGSimilarChannelsRow

@end

@implementation TGSimilarChannelsScreenBridge {
	NSArray<TDChat *> *_chats;
	NSInteger _total;
}

- (instancetype)initWithChats:(NSArray<TDChat *> *)chats total:(NSInteger)total {
	self = [super init];
	if (self) {
		_chats = chats;
		_total = total;
	}
	return self;
}

- (TGSimilarChannelsContent *)content {
	NSMutableArray *items = [NSMutableArray array];
	for (TDChat *chat in _chats) {
		TGSimilarChannelsRow *row = [[TGSimilarChannelsRow alloc] init];
		row.chatId = chat.identifier;
		row.title = TGProfileText(chat.title) ?: TGStr_Channel_Setup_Title();
		[items addObject:row];
	}
	TGSimilarChannelsContent *content = [[TGSimilarChannelsContent alloc] init];
	content.chats = items;
	return content;
}

- (NSString *)titleText {
	return TGStr_PeerInfo_PaneRecommended(MAX(_total, (NSInteger)_chats.count));
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	completion(nil);
}

@end
