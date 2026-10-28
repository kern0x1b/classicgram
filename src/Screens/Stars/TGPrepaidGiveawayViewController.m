#import "TGPrepaidGiveawayViewController.h"
#import "TGPrepaidGiveawaysScreen.h"
#import "TGPrepaidGiveawayEditorScreen.h"
#import "TGTableRow.h"
#import "TGFriendlyError.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGClient+Premium.h"
#import "TDError.h"
#import "TDError.h"
#import "TGAlertView.h"
#import "TGSnackbar.h"

static NSString *TGPGTitleText(NSDictionary *giveaway) {
	NSInteger months = [giveaway[@"prizeMonths"] integerValue];
	long long stars = [giveaway[@"prizeStars"] longLongValue];
	NSInteger winners = [giveaway[@"winnerCount"] integerValue];
	if (months > 0)
		return TGStr_Stats_Boosts_PrepaidGiveawayCount(winners);
	return TGStr_BoostGift_PrepaidGiveaway_StarsCount((NSInteger)stars);
}

static NSString *TGPGDetailText(NSDictionary *giveaway) {
	NSInteger months = [giveaway[@"prizeMonths"] integerValue];
	NSInteger winners = [giveaway[@"winnerCount"] integerValue];
	if (months > 0)
		return TGStr_Stats_Boosts_PrepaidGiveawayMonths([@(months) stringValue]);
	return TGStr_BoostGift_PrepaidGiveaway_StarsWinners(winners);
}

@interface TGPrepaidGiveawayEditorViewController : TGTableScreenController <TGPrepaidGiveawayEditorScreenSource>

@property (nonatomic, assign) int64_t chatId;
@property (nonatomic, strong) NSDictionary *giveaway;
@property (nonatomic, copy) void (^onLaunched)(long long giveawayId);
@property (nonatomic, assign) NSTimeInterval winnersDate;
@property (nonatomic, assign) BOOL onlyNewMembers;
@property (nonatomic, assign) BOOL publicWinners;
@property (nonatomic, strong) UIView *datePickerPanel;
@property (nonatomic, strong) UIDatePicker *datePicker;

@end

@interface TGPrepaidGiveawayViewController () <TGPrepaidGiveawaysScreenSource>
- (void)removeGiveawayWithId:(long long)giveawayId;
@end

@implementation TGPrepaidGiveawayViewController {
	int64_t _chatId;
	NSArray *_giveaways;
}

- (instancetype)initWithChatId:(int64_t)chatId giveaways:(NSArray *)giveaways {
	__block __weak TGPrepaidGiveawayViewController *source = nil;
	self = [super initWithBuilder:^{ return TGPrepaidGiveawaysScreenBuild(source); } style:TGPrepaidGiveawaysScreenStyle()];
	if (!self)
		return nil;
	source = self;
	_chatId = chatId;
	_giveaways = giveaways ?: @[];
	return self;
}

- (NSArray *)giveawayRows {
	__weak typeof(self) weakSelf = self;
	NSMutableArray *rows = [NSMutableArray array];
	[_giveaways enumerateObjectsUsingBlock:^(NSDictionary *giveaway, NSUInteger index, BOOL *stop) {
		NSString *identifier = [NSString stringWithFormat:@"giveaway.%lu", (unsigned long)index];
		[rows addObject:[TGTableRow disclosureRowWithIdentifier:identifier
														  title:TGPGTitleText(giveaway)
														 detail:TGPGDetailText(giveaway)
														 action:^{
			[weakSelf openGiveawayAtIndex:(NSInteger)index];
		}]];
	}];
	return rows;
}

- (void)openGiveawayAtIndex:(NSInteger)index {
	NSDictionary *giveaway = _giveaways[(NSUInteger)index];
	TGPrepaidGiveawayEditorViewController *editor = [[TGPrepaidGiveawayEditorViewController alloc] init];
	editor.chatId = _chatId;
	editor.giveaway = giveaway;
	__weak typeof(self) weakSelf = self;
	editor.onLaunched = ^(long long giveawayId) {
		[weakSelf removeGiveawayWithId:giveawayId];
	};
	[self.navigationController pushViewController:editor animated:YES];
}

- (void)removeGiveawayWithId:(long long)giveawayId {
	NSMutableArray *remaining = [NSMutableArray arrayWithCapacity:_giveaways.count];
	for (NSDictionary *giveaway in _giveaways) {
		if ([giveaway[@"id"] longLongValue] != giveawayId)
			[remaining addObject:giveaway];
	}
	_giveaways = remaining;
	[self refreshScreen];
}

@end

@implementation TGPrepaidGiveawayEditorViewController

- (instancetype)init {
	__block __weak TGPrepaidGiveawayEditorViewController *source = nil;
	self = [super initWithBuilder:^{ return TGPrepaidGiveawayEditorScreenBuild(source); } style:TGPrepaidGiveawayEditorScreenStyle()];
	if (!self)
		return nil;
	source = self;
	_winnersDate = [[NSDate dateWithTimeIntervalSinceNow:86400] timeIntervalSince1970];
	_publicWinners = YES;
	return self;
}

- (NSArray *)prizeRows {
	return @[ [TGTableRow valueRowWithIdentifier:@"prize"
										   title:TGPGTitleText(self.giveaway)
										  detail:TGPGDetailText(self.giveaway)
										copyable:NO] ];
}

- (NSArray *)dateRows {
	__weak typeof(self) weakSelf = self;
	NSDate *date = [NSDate dateWithTimeIntervalSince1970:self.winnersDate];
	NSString *dateText = [NSDateFormatter localizedStringFromDate:date dateStyle:NSDateFormatterMediumStyle timeStyle:NSDateFormatterShortStyle];
	return @[ [TGTableRow disclosureRowWithIdentifier:@"date"
												title:TGStr_Stars_Transaction_Date()
											   detail:dateText
											   action:^{ [weakSelf openDatePicker]; }] ];
}

- (NSArray *)newMemberRows {
	__weak typeof(self) weakSelf = self;
	return @[ [TGTableRow switchRowWithIdentifier:@"onlyNewMembers"
											title:TGStr_BoostGift_Group_OnlyNewMembers()
											   on:self.onlyNewMembers
										  changed:^(BOOL on) { weakSelf.onlyNewMembers = on; }] ];
}

- (NSArray *)winnerRows {
	__weak typeof(self) weakSelf = self;
	return @[ [TGTableRow switchRowWithIdentifier:@"publicWinners"
											title:TGStr_BoostGift_Winners()
											   on:self.publicWinners
										  changed:^(BOOL on) { weakSelf.publicWinners = on; }] ];
}

- (void)openDatePicker {
	if (self.datePickerPanel)
		return;
	CGRect b = self.view.bounds;
	CGFloat panelHeight = 260;
	UIView *panel = [[UIView alloc] initWithFrame:CGRectMake(0, b.size.height, b.size.width, panelHeight)];
	panel.backgroundColor = [UIColor colorWithWhite:0.85f alpha:1.0f];
	panel.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleTopMargin;

	UIToolbar *bar = [[UIToolbar alloc] initWithFrame:CGRectMake(0, 0, b.size.width, 44)];
	bar.autoresizingMask = UIViewAutoresizingFlexibleWidth;
	UIBarButtonItem *cancel = [UIBarButtonItem alloc];
	cancel = [cancel initWithBarButtonSystemItem:UIBarButtonSystemItemCancel
										  target:self
										  action:@selector(dismissDatePicker)];
	UIBarButtonItem *space = [UIBarButtonItem alloc];
	space = [space initWithBarButtonSystemItem:UIBarButtonSystemItemFlexibleSpace
										target:nil
										action:nil];
	UIBarButtonItem *done = [UIBarButtonItem alloc];
	done = [done initWithBarButtonSystemItem:UIBarButtonSystemItemDone
									  target:self
									  action:@selector(commitDatePicker)];
	bar.items = @[ cancel, space, done ];
	[panel addSubview:bar];

	UIDatePicker *picker = [[UIDatePicker alloc] initWithFrame:CGRectMake(0, 44, b.size.width, panelHeight - 44)];
	picker.datePickerMode = UIDatePickerModeDateAndTime;
	picker.minuteInterval = 5;
	picker.minimumDate = [NSDate dateWithTimeIntervalSinceNow:3600];
	picker.date = [NSDate dateWithTimeIntervalSince1970:self.winnersDate];
	picker.autoresizingMask = UIViewAutoresizingFlexibleWidth;
	[panel addSubview:picker];

	self.datePicker = picker;
	self.datePickerPanel = panel;

	[self.view addSubview:panel];
	[UIView animateWithDuration:0.25 animations:^{
		panel.frame = CGRectMake(0, b.size.height - panelHeight, b.size.width, panelHeight);
	}];
}

- (void)dismissDatePicker {
	UIView *panel = self.datePickerPanel;
	if (!panel)
		return;
	self.datePickerPanel = nil;
	self.datePicker = nil;
	CGRect gone = panel.frame;
	gone.origin.y = self.view.bounds.size.height;
	[UIView animateWithDuration:0.25 animations:^{
		panel.frame = gone;
	} completion:^(BOOL finished) {
		[panel removeFromSuperview];
	}];
}

- (void)commitDatePicker {
	NSDate *when = self.datePicker.date;
	[self dismissDatePicker];
	if (!when)
		return;
	self.winnersDate = [when timeIntervalSince1970];
	[self refreshScreen];
}

- (void)launchTapped {
	NSTimeInterval minWinnersDate = [[NSDate date] timeIntervalSince1970] + 60;
	if (self.winnersDate < minWinnersDate)
		self.winnersDate = minWinnersDate;

	NSInteger winnerCount = [self.giveaway[@"winnerCount"] integerValue];
	long long stars = [self.giveaway[@"prizeStars"] longLongValue];
	NSString *message = TGStr_BoostGift_StartConfirmation_Text();

	__weak typeof(self) weakSelf = self;
	TGAlertView *confirm = [TGAlertView alloc];
	confirm = [confirm initWithTitle:TGStr_BoostGift_StartGiveaway()
							 message:message
				   cancelButtonTitle:TGStr_Common_Cancel()
					   okButtonTitle:TGStr_BoostGift_StartConfirmation_Start()
					 completionBlock:^(bool okButtonPressed) {
						 __strong typeof(weakSelf) strongSelf = weakSelf;
						 if (!strongSelf || !okButtonPressed)
							 return;
						 [strongSelf commitLaunchWithWinnerCount:winnerCount stars:stars];
					 }];
	[confirm show];
}

- (void)commitLaunchWithWinnerCount:(NSInteger)winnerCount stars:(long long)stars {
	long long giveawayId = [self.giveaway[@"id"] longLongValue];
	__weak typeof(self) weakSelf = self;
	TGClient *client = [TGClient shared];
	[client launchPrepaidGiveaway:giveawayId
						   inChat:self.chatId
					  winnerCount:winnerCount
					  winnersDate:self.winnersDate
				   onlyNewMembers:self.onlyNewMembers
				 hasPublicWinners:self.publicWinners
					 countryCodes:@[]
				 prizeDescription:@""
							stars:stars
					   completion:^(TDError *error) {
						   __strong typeof(weakSelf) strongSelf = weakSelf;
						   if (!strongSelf)
							   return;
						   if (error != nil) {
							   TGAlertView *failure = [TGAlertView alloc];
							   failure = [failure initWithTitle:TGStr_BoostGift_StartGiveaway()
												   message:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError())
										 cancelButtonTitle:TGStr_Common_OK()
											 okButtonTitle:nil
										   completionBlock:nil];
							   [failure show];
							   return;
						   }
						   if (strongSelf.onLaunched)
							   strongSelf.onLaunched(giveawayId);
						   [TGSnackbar showInView:strongSelf.navigationController.view
											 text:TGStr_BoostGift_GiveawayCreated_Title()
										  seconds:2
										 onCommit:nil];
						   [strongSelf.navigationController popViewControllerAnimated:YES];
					   }];
}

@end
