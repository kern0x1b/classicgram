#import "TGListBackground.h"
#import "TGOldChannelsViewController.h"
#import "TGOldChannelsScreen.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGTheme.h"
#import "TGIcons.h"
#import "TGClient+ChatManagement.h"
#import "TGSnackbar.h"
#import "TGTableRow.h"

@interface TGOldChannelsViewController () <UIAlertViewDelegate, TGOldChannelsScreenSource>
@property (nonatomic, strong) NSMutableSet *chosen;
@property (nonatomic, assign) BOOL leaving;
@end

@implementation TGOldChannelsViewController

- (instancetype)init {
	__block __weak TGOldChannelsViewController *source = nil;
	self = [super initWithBuilder:^{ return TGOldChannelsScreenBuild(source); } style:TGOldChannelsScreenStyle()];
	if (self) {
		source = self;
		_chosen = [NSMutableSet set];
	}
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	[self updateLeaveButton];
}

- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	[[TGTheme shared] styleNavigationBar:self.navigationController.navigationBar];
}

- (void)refreshScreen {
	[super refreshScreen];
	[self updateLeaveButton];
}

- (NSString *)leaveButtonTitle {
	NSInteger count = (NSInteger)self.chosen.count;
	return TGStr_OldChannels_LeaveCommunities(count);
}

- (void)updateLeaveButton {
	if (!self.chosen.count) {
		self.navigationItem.rightBarButtonItem = nil;
		return;
	}
	UIButton *leave = [TGIcons headerButtonWithTitle:[self leaveButtonTitle] bold:YES
											  target:self
											  action:@selector(leaveChosen)];
	self.navigationItem.rightBarButtonItem =
		[[UIBarButtonItem alloc] initWithCustomView:leave];
}

- (NSString *)inactivityTextForDate:(NSTimeInterval)date {
	if (date <= 0)
		return @"";
	NSCalendar *calendar = [NSCalendar currentCalendar];
	NSDate *then = [NSDate dateWithTimeIntervalSince1970:date];
	NSDateComponents *thenParts = [calendar components:
			(NSYearCalendarUnit | NSMonthCalendarUnit | NSDayCalendarUnit)
											  fromDate:then];
	NSDateComponents *nowParts = [calendar components:
			(NSYearCalendarUnit | NSMonthCalendarUnit | NSDayCalendarUnit)
											 fromDate:[NSDate date]];

	if (nowParts.year == thenParts.year && nowParts.month == thenParts.month) {
		NSInteger weeks = (NSInteger)round((nowParts.day - thenParts.day) / 7.0f);
		return TGStr_OldChannels_InactiveWeek(weeks);
	}
	if (nowParts.year == thenParts.year) {
		NSInteger months = nowParts.month - thenParts.month;
		return TGStr_OldChannels_InactiveMonth(months);
	}
	NSInteger years = nowParts.year - thenParts.year;
	if (nowParts.month - thenParts.month > 6)
		years += 1;
	return TGStr_OldChannels_InactiveYear(years);
}

- (NSString *)subtitleForChat:(NSDictionary *)chat {
	NSString *inactivity = [self inactivityTextForDate:
			[chat[@"lastActivityDate"] doubleValue]];
	if ([chat[@"isChannel"] boolValue])
		return [TGStr_OldChannels_ChannelFormat() stringByAppendingString:inactivity];

	NSInteger members = [chat[@"memberCount"] integerValue];
	if (members <= 0)
		return [TGStr_OldChannels_GroupEmptyFormat() stringByAppendingString:inactivity];

	NSString *count = TGStr_OldChannels_GroupFormat(members);
	return [NSString stringWithFormat:@"%@, %@", count, inactivity];
}

- (NSArray *)chatRows {
	NSMutableArray *rows = [NSMutableArray array];
	NSInteger index = 0;
	for (NSDictionary *chat in self.chats) {
		NSString *identifier = [NSString stringWithFormat:@"chat_%ld", (long)index];
		index++;
		NSString *title = [chat[@"title"] isKindOfClass:NSString.class] ? chat[@"title"] : @"";
		NSNumber *chatId = [chat[@"id"] isKindOfClass:NSNumber.class] ? chat[@"id"] : nil;
		BOOL checked = chatId && [self.chosen containsObject:chatId];
		__weak typeof(self) weakSelf = self;
		TGTableRow *row = [TGTableRow subtitleRowWithIdentifier:identifier title:title subtitle:[self subtitleForChat:chat] action:^{
			TGOldChannelsViewController *strongSelf = weakSelf;
			[strongSelf toggleChatId:chatId];
		}];
		[rows addObject:[row checkedWhen:checked]];
	}
	return rows;
}

- (void)toggleChatId:(NSNumber *)chatId {
	if (!chatId)
		return;
	if ([self.chosen containsObject:chatId])
		[self.chosen removeObject:chatId];
	else
		[self.chosen addObject:chatId];
	[self refreshScreen];
}

- (void)leaveChosen {
	if (self.leaving || !self.chosen.count)
		return;
	UIAlertView *confirm = [UIAlertView alloc];
	confirm = [confirm initWithTitle:[self leaveButtonTitle]
							 message:nil
							delegate:self
				   cancelButtonTitle:TGStr_Common_Cancel()
				   otherButtonTitles:TGStr_PeerInfo_AlertLeaveAction(), nil];
	confirm.tag = 501;
	[confirm show];
}

- (void)alertView:(UIAlertView *)alertView clickedButtonAtIndex:(NSInteger)buttonIndex {
	if (alertView.tag != 501)
		return;
	if (buttonIndex == alertView.cancelButtonIndex)
		return;
	[self performLeaveChosen];
}

- (void)performLeaveChosen {
	if (self.leaving || !self.chosen.count)
		return;
	self.leaving = YES;
	__block NSInteger remaining = (NSInteger)self.chosen.count;
	__block BOOL anyFailed = NO;
	__weak typeof(self) weakSelf = self;
	for (NSNumber *chatId in [self.chosen allObjects]) {
		[[TGClient shared] leaveChatForJoinLimit:[chatId longLongValue]
									  completion:^(TDError *error) {
										  TGOldChannelsViewController *strongSelf = weakSelf;
										  if (error)
											  anyFailed = YES;
										  remaining--;
										  if (remaining > 0 || !strongSelf)
											  return;
										  strongSelf.leaving = NO;
										  if (anyFailed) {
											  [TGSnackbar showInView:strongSelf.navigationController.view
																 text:TGStr_Toast_CouldNotLeaveChats()
															  seconds:2
															 onCommit:nil];
											  return;
										  }
										  if (strongSelf.onLeft)
											  strongSelf.onLeft();
										  [strongSelf.navigationController popViewControllerAnimated:YES];
									  }];
	}
}

@end
