#import "TGDirectMessagesSettingsDataSource.h"
#import "TDLib.h"
#import "TGNetworkDerivation.h"
#import "TGStrings.h"
#import "TGClient.h"
#import "TGClient+TDSenders.h"
#import "TGClient+Network.h"
#import "TGDirectMessagesSettingsViewController.h"
#import "TGLocalization.h"

static const NSInteger kTGDMDefaultCommissionPercent = 85;

@interface TGDirectMessagesSettingsDataSource ()
@property (nonatomic, assign) NSInteger commissionPercent;
@end

@implementation TGDirectMessagesSettingsDataSource

- (instancetype)init {
	self = [super init];
	if (self)
		_commissionPercent = kTGDMDefaultCommissionPercent;
	return self;
}

- (void)loadCommission {
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] tdGetOptionWithName:@"paid_message_earnings_per_mille" completion:^(TDOptionValue *value, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		NSNumber *earnings = error ? nil : TGNetworkOptionNumber(value);
		if (!strongSelf || !earnings)
			return;
		NSInteger percent = [earnings integerValue] / 10;
		if (percent <= 0)
			return;
		strongSelf.commissionPercent = percent;
		[strongSelf.controller refreshScreen];
	}];
}

- (NSString *)screenTitle {
	return self.controller.chatTitle.length ? self.controller.chatTitle
										   : TGStr_Chat_Monoforum_Subtitle();
}

- (BOOL)isEnabled {
	return self.controller.enabled;
}

- (void)setEnabled:(BOOL)on {
	TGDirectMessagesSettingsViewController *controller = self.controller;
	BOOL previous = controller.enabled;
	controller.enabled = on;
	[controller refreshScreen];
	if (!controller.onChange)
		return;
	__weak typeof(self) weakSelf = self;
	controller.onChange(on, controller.starCount, ^(BOOL ok) {
		TGDirectMessagesSettingsDataSource *strongSelf = weakSelf;
		if (!strongSelf || ok)
			return;
		strongSelf.controller.enabled = previous;
		[strongSelf.controller refreshScreen];
	});
}

- (BOOL)hasDetailSection {
	return self.controller.enabled;
}

- (BOOL)hasTopicsChat {
	return self.controller.topicsChatId != 0;
}

- (NSString *)priceFooterText {
	return TGStr_ChannelMessages_PriceSectionFooterValue([@(self.commissionPercent) stringValue]);
}

- (NSString *)priceRowDetailText {
	NSInteger starCount = self.controller.starCount;
	return starCount > 0
		? TGStr_Privacy_Messages_Stars(starCount)
		: TGStr_Chat_PostSuggestion_PriceFree();
}

- (NSString *)starCountText {
	NSInteger starCount = self.controller.starCount;
	return starCount > 0
		? [NSString stringWithFormat:@"%ld", (long)starCount]
		: @"0";
}

- (void)setStarCount:(NSString *)value completion:(void (^)(BOOL success))completion {
	TGDirectMessagesSettingsViewController *controller = self.controller;
	NSInteger previous = controller.starCount;
	NSInteger newStarCount = MAX(0, [value integerValue]);
	controller.starCount = newStarCount;
	[controller refreshScreen];
	if (!controller.onChange) {
		completion(YES);
		return;
	}
	__weak typeof(self) weakSelf = self;
	controller.onChange(controller.enabled, newStarCount, ^(BOOL ok) {
		TGDirectMessagesSettingsDataSource *strongSelf = weakSelf;
		if (strongSelf && !ok) {
			strongSelf.controller.starCount = previous;
			[strongSelf.controller refreshScreen];
		}
		completion(ok);
	});
}

- (void)openTopics {
	if (self.controller.onOpenTopics)
		self.controller.onOpenTopics();
}

@end
