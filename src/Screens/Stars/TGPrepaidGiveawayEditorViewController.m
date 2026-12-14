#import "TGPrepaidGiveawayEditorViewController.h"
#import "TGPrepaidGiveawayEditorContent.h"
#import "TGDateUtils.h"
#import "TGPrepaidGiveawayFields.h"
#import "TGFriendlyError.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGPremiumDerivation.h"
#import "TGPremiumService.h"
#import "TDLib.h"
#import "TGAlertView.h"
#import "TGSnackbar.h"
#import "TGDatePickerSheet.h"

@interface TGPrepaidGiveawayEditorViewController () <TGPrepaidGiveawayEditorBridge>

@property (nonatomic, assign) NSTimeInterval winnersDate;
@property (nonatomic, assign) BOOL onlyNewMembers;
@property (nonatomic, assign) BOOL publicWinners;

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

- (NSString *)errorText {
	return self.launchError ?: @"";
}

- (BOOL)launchFailed {
	return self.launchError.length > 0;
}

- (NSString *)dateText {
	NSDate *date = [NSDate dateWithTimeIntervalSince1970:self.winnersDate];
	return [TGDateUtils localizedStringFromDate:date dateStyle:NSDateFormatterMediumStyle timeStyle:NSDateFormatterShortStyle];
}

#pragma mark - date picker

- (void)openDatePicker {
	TGDatePickerSheet *sheet = [[TGDatePickerSheet alloc] initWithDatePickerMode:UIDatePickerModeDateAndTime];
	sheet.minuteInterval = 5;
	sheet.minimumDate = [NSDate dateWithTimeIntervalSinceNow:3600];
	sheet.date = [NSDate dateWithTimeIntervalSince1970:self.winnersDate];
	__weak typeof(self) weakSelf = self;
	sheet.completion = ^(TGDatePickerSheet *picked, TGDatePickerSheetAction action) {
		TGPrepaidGiveawayEditorViewController *strongSelf = weakSelf;
		if (!strongSelf || action != TGDatePickerSheetActionDone || !picked.date)
			return;
		strongSelf.winnersDate = [picked.date timeIntervalSince1970];
		[strongSelf refreshScreen];
	};
	[sheet showFromRect:[self rectForRowWithIdentifier:@"section2_row1"] inView:self.tableView];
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
	self.launchError = nil;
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
							   [[[TGAlertView alloc] initWithTitle:TGStr_Error_Giveaway_Create() message:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError()) delegate:nil cancelButtonTitle:TGStr_Common_OK() otherButtonTitles:nil] show];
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
