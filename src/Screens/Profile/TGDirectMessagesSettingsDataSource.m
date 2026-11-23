#import "TGDirectMessagesSettingsDataSource.h"
#import "TGDirectMessagesSettingsContent.h"
#import "TGStrings.h"

static const NSInteger kTGDMDefaultCommissionPercent = 85;

@implementation TGDirectMessagesSettingsDataSource

- (instancetype)init {
	self = [super init];
	if (self)
		_commissionPercent = kTGDMDefaultCommissionPercent;
	return self;
}

- (TGDirectMessagesSettingsContent *)content {
	TGDirectMessagesSettingsContent *content = [[TGDirectMessagesSettingsContent alloc] init];
	content.screenTitle = self.chatTitle.length ? self.chatTitle
												: TGStr_Chat_Monoforum_Subtitle();
	content.isEnabled = self.messagesEnabled;
	content.hasDetailSection = self.messagesEnabled;
	content.hasTopicsChat = self.topicsChatId != 0;
	content.priceFooterText = TGStr_ChannelMessages_PriceSectionFooterValue([@(self.commissionPercent) stringValue]);
	content.priceRowDetailText = self.starCount > 0
		? TGStr_Privacy_Messages_Stars(self.starCount)
		: TGStr_Chat_PostSuggestion_PriceFree();
	content.starCountText = self.starCount > 0
		? [NSString stringWithFormat:@"%ld", (long)self.starCount]
		: @"0";
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	completion(nil);
}

- (void)requestScreenRefresh {
	if (self.screenChanged)
		self.screenChanged();
}

- (void)setEnabled:(BOOL)on {
	BOOL previous = self.messagesEnabled;
	self.messagesEnabled = on;
	if (!self.onChange)
		return;
	__weak typeof(self) weakSelf = self;
	self.onChange(on, self.starCount, ^(BOOL ok) {
		TGDirectMessagesSettingsDataSource *strongSelf = weakSelf;
		if (!strongSelf || ok)
			return;
		strongSelf.messagesEnabled = previous;
		[strongSelf requestScreenRefresh];
	});
}

- (void)setStarCount:(NSString *)value completion:(void (^)(BOOL success))completion {
	NSInteger previous = self.starCount;
	NSInteger newStarCount = MAX(0, [value integerValue]);
	self.starCount = newStarCount;
	[self requestScreenRefresh];
	if (!self.onChange) {
		completion(YES);
		return;
	}
	__weak typeof(self) weakSelf = self;
	self.onChange(self.messagesEnabled, newStarCount, ^(BOOL ok) {
		TGDirectMessagesSettingsDataSource *strongSelf = weakSelf;
		if (strongSelf && !ok) {
			strongSelf.starCount = previous;
			[strongSelf requestScreenRefresh];
		}
		completion(ok);
	});
}

- (void)openTopics {
	if (self.onOpenTopics)
		self.onOpenTopics();
}

@end
