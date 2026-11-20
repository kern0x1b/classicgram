#import "TGPrepaidGiveawayEditorViewController.h"
#import "TGPrepaidGiveawayEditorContent.h"
#import "TGPrepaidGiveawayFields.h"
#import "TGFriendlyError.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGPremiumDerivation.h"
#import "TGPremiumService.h"
#import "TDLib.h"
#import "TGAlertView.h"
#import "TGSnackbar.h"

@interface TGPrepaidGiveawayEditorViewController () <TGPrepaidGiveawayEditorBridge>

@property (nonatomic, assign) NSTimeInterval winnersDate;
@property (nonatomic, assign) BOOL onlyNewMembers;
@property (nonatomic, assign) BOOL publicWinners;
@property (nonatomic, strong) UIView *datePickerPanel;
@property (nonatomic, strong) UIDatePicker *datePicker;

@end

@implementation TGPrepaidGiveawayEditorViewController

- (instancetype)init {
	self = [super init];
	if (self) {
		self.bridge = self;
		_winnersDate = [[NSDate dateWithTimeIntervalSinceNow:86400] timeIntervalSince1970];
		_publicWinners = YES;
	}
	return self;
}

- (TGPrepaidGiveawayEditorContent *)content {
	return [[TGPrepaidGiveawayEditorContent alloc] init];
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	if (completion)
		completion(nil);
}

#pragma mark - derived content

- (NSString *)prizeTitle {
	return TGPrepaidGiveawayTitle(self.giveaway.prize, self.giveaway.winnerCount);
}

- (NSString *)prizeDetail {
	return TGPrepaidGiveawayDetail(self.giveaway.prize, self.giveaway.winnerCount);
}

- (NSString *)dateText {
	NSDate *date = [NSDate dateWithTimeIntervalSince1970:self.winnersDate];
	return [NSDateFormatter localizedStringFromDate:date dateStyle:NSDateFormatterMediumStyle timeStyle:NSDateFormatterShortStyle];
}

- (BOOL)onlyNewMembers {
	return _onlyNewMembers;
}

- (BOOL)publicWinners {
	return _publicWinners;
}

- (void)setOnlyNewMembers:(BOOL)value {
	_onlyNewMembers = value;
}

- (void)setPublicWinners:(BOOL)value {
	_publicWinners = value;
}

#pragma mark - date picker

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

#pragma mark - launch

- (void)launchTapped {
	NSTimeInterval minWinnersDate = [[NSDate date] timeIntervalSince1970] + 60;
	if (self.winnersDate < minWinnersDate)
		self.winnersDate = minWinnersDate;

	NSInteger winnerCount = self.giveaway.winnerCount;
	long long stars = TGPremiumPrizeStars(self.giveaway.prize);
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
	long long giveawayId = self.giveaway.identifier;
	__weak typeof(self) weakSelf = self;
	[TGPremiumService launchPrepaidGiveawayWithId:giveawayId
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
