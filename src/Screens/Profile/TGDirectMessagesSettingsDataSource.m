#import "TGDirectMessagesSettingsDataSource.h"
#import "TGAlertView.h"
#import "TGClient.h"
#import "TGClient+Network.h"
#import "TGDirectMessagesSettingsViewController.h"
#import "TGLocalization.h"

static const NSInteger kTGDMPricePromptTag = 501;
static const NSInteger kTGDMDefaultCommissionPercent = 85;

@interface TGDirectMessagesSettingsDataSource () <UIAlertViewDelegate>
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
	[[TGClient shared] optionNamed:@"paid_message_earnings_per_mille" completion:^(id value) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf || ![value isKindOfClass:[NSNumber class]])
			return;
		NSInteger percent = [value integerValue] / 10;
		if (percent <= 0)
			return;
		strongSelf.commissionPercent = percent;
		[strongSelf.controller refreshScreen];
	}];
}

- (NSString *)screenTitle {
	return self.controller.chatTitle.length ? self.controller.chatTitle
										   : TGL(@"Chat.Monoforum.Subtitle", @"Direct Messages");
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
	return [NSString stringWithFormat:
			TGL(@"ChannelMessages.PriceSectionFooterValue",
				@"You will receive %1$@% of the selected fee for each incoming message."),
			@(self.commissionPercent)];
}

- (NSString *)priceRowDetailText {
	NSInteger starCount = self.controller.starCount;
	return starCount > 0
		? TGLPlural(@"Privacy.Messages.Stars", starCount, @"%@ Star", @"%@ Stars")
		: TGL(@"Chat.PostSuggestion.PriceFree", @"Free");
}

- (void)promptForPrice {
	NSInteger starCount = self.controller.starCount;
	UIAlertView *alert = [[TGAlertView alloc]
			initWithTitle:TGL(@"ChannelMessages.PriceSectionTitle", @"Direct Messages Price")
				  message:[self priceFooterText]
				 delegate:self
		cancelButtonTitle:TGL(@"Common.Cancel", @"Cancel")
		otherButtonTitles:TGL(@"Conversation.LinkDialogSave", @"Save"), nil];
	alert.tag = kTGDMPricePromptTag;
	if ([alert respondsToSelector:@selector(setAlertViewStyle:)]) {
		alert.alertViewStyle = UIAlertViewStylePlainTextInput;
		[alert textFieldAtIndex:0].keyboardType = UIKeyboardTypeNumberPad;
		[alert textFieldAtIndex:0].text = starCount > 0
			? [NSString stringWithFormat:@"%ld", (long)starCount]
			: @"0";
	}
	[alert show];
}

- (void)openTopics {
	if (self.controller.onOpenTopics)
		self.controller.onOpenTopics();
}

- (void)alertView:(UIAlertView *)alertView clickedButtonAtIndex:(NSInteger)buttonIndex {
	if (alertView.tag != kTGDMPricePromptTag)
		return;
	if (buttonIndex == alertView.cancelButtonIndex)
		return;
	NSInteger newStarCount = MAX(0, [[alertView textFieldAtIndex:0].text integerValue]);
	TGDirectMessagesSettingsViewController *controller = self.controller;
	NSInteger previous = controller.starCount;
	controller.starCount = newStarCount;
	[controller refreshScreen];
	if (!controller.onChange)
		return;
	__weak typeof(self) weakSelf = self;
	controller.onChange(controller.enabled, newStarCount, ^(BOOL ok) {
		TGDirectMessagesSettingsDataSource *strongSelf = weakSelf;
		if (!strongSelf || ok)
			return;
		strongSelf.controller.starCount = previous;
		[strongSelf.controller refreshScreen];
	});
}

@end
