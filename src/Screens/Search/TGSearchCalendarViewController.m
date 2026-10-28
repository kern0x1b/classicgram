#import "TGSearchCalendarViewController.h"
#import "TGSearchCalendarScreen.h"
#import "TGDateUtils.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGTableRow.h"
#import "TGClient+Search.h"
#import "TDError.h"
#import "TDMessage.h"
#import "TDMessageCalendar.h"
#import "TDMessageCalendarDay.h"
#import "TDMessagePosition.h"
#import "TDMessagePositions.h"

@interface TGSearchCalendarViewController () <TGSearchCalendarScreenSource>
@end

@implementation TGSearchCalendarViewController {
	NSArray<TDMessageCalendarDay *> *_days;
	NSMutableDictionary *_positions;
	NSInteger _sparseTotal;
	BOOL _calendarLoaded;
}

- (instancetype)init {
	__block __weak TGSearchCalendarViewController *source = nil;
	self = [super initWithBuilder:^{ return TGSearchCalendarScreenBuild(source); } style:TGSearchCalendarScreenStyle()];
	if (self) {
		source = self;
		_days = @[];
		_positions = [NSMutableDictionary dictionary];
	}
	return self;
}

static NSInteger TGSearchCalendarDayStart(int32_t date) {
	NSCalendar *calendar = [NSCalendar currentCalendar];
	NSDateComponents *parts = [calendar components:(NSYearCalendarUnit | NSMonthCalendarUnit | NSDayCalendarUnit)
										  fromDate:[NSDate dateWithTimeIntervalSince1970:date]];
	return (NSInteger)[[calendar dateFromComponents:parts] timeIntervalSince1970];
}

- (void)showCalendarLoadFailure {
	[[[UIAlertView alloc] initWithTitle:@"" message:TGStr_Login_UnknownError() delegate:nil
		cancelButtonTitle:TGStr_Common_OK() otherButtonTitles:nil] show];
}

- (void)viewDidLoad {
	[super viewDidLoad];

	__weak typeof(self) weakSelf = self;
	[[TGClient shared] messageCalendarForChat:_chatId
									   filter:_calendarFilterName
								fromMessageId:0
								   completion:^(TDMessageCalendar *calendar, TDError *error) {
									   TGSearchCalendarViewController *strongSelf = weakSelf;
									   if (!strongSelf)
										   return;
									   strongSelf->_calendarLoaded = YES;
									   if (error) {
										   [strongSelf showCalendarLoadFailure];
										   [strongSelf refreshScreen];
										   return;
									   }
									   NSMutableArray *clean = [NSMutableArray array];
									   for (TDMessageCalendarDay *day in calendar.days) {
										   if (!day.message || day.message.date <= 0)
											   continue;
										   [clean addObject:day];
									   }
									   strongSelf->_days = clean;
									   [strongSelf refreshScreen];
								   }];

	TGClient *client = [TGClient shared];
	[client sparseMessagePositionsInChat:_chatId
								  filter:_positionsFilterName
						   fromMessageId:0
								   limit:100
							  completion:^(TDMessagePositions *positions, TDError *error) {
								  TGSearchCalendarViewController *strongSelf = weakSelf;
								  if (!strongSelf)
									  return;
								  if (error) {
									  [strongSelf showCalendarLoadFailure];
									  return;
								  }
								  strongSelf->_sparseTotal = positions.totalCount;
								  for (TDMessagePosition *entry in positions.positions)
									  strongSelf->_positions[@(entry.messageId)] = @(entry.position);
								  [strongSelf refreshScreen];
							  }];
}

- (void)refreshScreen {
	[super refreshScreen];
	self.navigationItem.prompt = _sparseTotal > 0
		? TGStr_Chat_JumpToDate_MessagesInChatFormat(TGStr_ChatList_Search_Messages(_sparseTotal), (_chatTitle.length ? _chatTitle : TGStr_HashtagSearch_ThisChat()))
		: nil;
}

- (BOOL)isLoading {
	return !_calendarLoaded;
}

- (NSArray *)dayRows {
	NSMutableArray *rows = [NSMutableArray array];
	for (NSInteger index = 0; index < (NSInteger)_days.count; index++) {
		TDMessageCalendarDay *day = _days[(NSUInteger)index];
		NSString *title = [TGDateUtils stringForFullDate:(int)day.message.date];

		NSInteger count = day.totalCount;
		NSString *detail = [NSString stringWithFormat:@"%d", (int)count];
		NSNumber *position = _positions[@(day.message.identifier)];
		if (position)
			detail = [NSString stringWithFormat:@"%@  #%d", detail, (int)[position integerValue] + 1];

		NSString *identifier = [NSString stringWithFormat:@"day_%ld", (long)index];
		TGTableRow *row = [[TGTableRow valueRowWithIdentifier:identifier title:title detail:detail copyable:NO]
			styledWithTitleStyle:TGTableTextStyleBold17 detailStyle:TGTableTextStyleDefault detailLines:1 disclosed:NO];
		__weak typeof(self) weakSelf = self;
		row.action = ^{
			TGSearchCalendarViewController *strongSelf = weakSelf;
			[strongSelf pickDayAtIndex:index];
		};
		[rows addObject:row];
	}
	return rows;
}

- (void)pickDayAtIndex:(NSInteger)index {
	if (index >= (NSInteger)_days.count)
		return;
	NSInteger date = TGSearchCalendarDayStart(_days[(NSUInteger)index].message.date);
	if (self.onPickDate)
		self.onPickDate(date);
}

@end
