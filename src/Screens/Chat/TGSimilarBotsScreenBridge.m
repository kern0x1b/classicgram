#import "TDError.h"
#import "TGSimilarBotsScreenBridge.h"
#import "TGSimilarBotsContent.h"
#import "TGStrings.h"
#import "TGClient+Bots.h"
#import "TGBotService.h"

@interface TGSimilarBotsRow : NSObject <TGSimilarBotsItem>

@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *subtitle;
@property (nonatomic, assign) long long userId;

@end

@implementation TGSimilarBotsRow

@end

@implementation TGSimilarBotsScreenBridge {
	int64_t _botUserId;
	NSArray *_bots;
	NSInteger _total;
}

- (instancetype)initWithBotUserId:(int64_t)botUserId {
	self = [super init];
	if (self) {
		_botUserId = botUserId;
		_bots = @[];
	}
	return self;
}

- (TGSimilarBotsContent *)content {
	NSMutableArray *items = [NSMutableArray array];
	for (NSDictionary *bot in _bots) {
		NSString *username = bot[@"username"];
		NSString *name = bot[@"name"];
		if (!name.length)
			name = username;
		if (!name.length)
			name = TGStr_Attachment_Bot();
		TGSimilarBotsRow *row = [[TGSimilarBotsRow alloc] init];
		row.title = name;
		row.subtitle = username.length ? [NSString stringWithFormat:@"@%@", username] : nil;
		row.userId = [bot[@"id"] longLongValue];
		[items addObject:row];
	}
	TGSimilarBotsContent *content = [[TGSimilarBotsContent alloc] init];
	content.bots = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	if (!_botUserId) {
		completion(nil);
		return;
	}
	__weak typeof(self) weakSelf = self;
	[TGBotService similarBotsFor:_botUserId completion:^(NSArray *bots, NSInteger total, TDError *error) {
		TGSimilarBotsScreenBridge *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf->_bots = error ? @[] : bots;
		strongSelf->_total = total;
		completion(error == nil ? nil : [NSError errorWithDomain:@"TGSimilarBotsScreenBridge" code:0 userInfo:nil]);
	}];
}

- (NSString *)countText {
	if (!_bots.count)
		return nil;
	NSInteger count = _total > 0 ? _total : (NSInteger)_bots.count;
	return TGStr_Chat_SimilarBotsCount(count);
}

@end
