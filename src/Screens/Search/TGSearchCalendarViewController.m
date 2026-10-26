#import "TGSearchCalendarViewController.h"
#import "TGSearchCalendarScreen.h"
#import "TGDateUtils.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGTableRow.h"
#import "TGClient+Search.h"

@interface TGSearchCalendarViewController () <TGSearchCalendarScreenSource>
@end

@implementation TGSearchCalendarViewController {
	NSArray *_days;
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

- (void)viewDidLoad {
	[super viewDidLoad];

	__weak typeof(self) weakSelf = self;
	[[TGClient shared] messageCalendarForChat:_chatId
									   filter:_filterName
								fromMessageId:0
								   completion:^(NSArray *days, NSInteger totalCount) {
									   TGSearchCalendarViewController *strongSelf = weakSelf;
									   if (!strongSelf)
										   return;
									   NSCalendar *calendar = [NSCalendar currentCalendar];
									   NSMutableArray *clean = [NSMutableArray array];
									   for (NSDictionary *day in days) {
										   if (![day isKindOfClass:NSDictionary.class])
											   continue;
										   NSInteger rawDate = [day[@"date"] integerValue];
										   if (rawDate <= 0)
											   continue;
										   NSDateComponents *parts = [calendar components:
												   (NSYearCalendarUnit | NSMonthCalendarUnit | NSDayCalendarUnit)
															  fromDate:[NSDate dateWithTimeIntervalSince1970:rawDate]];
										   NSDate *dayStart = [calendar dateFromComponents:parts];
										   NSMutableDictionary *normalized = [day mutableCopy];
										   [normalized setObject:[NSNumber numberWithInteger:
														 (NSInteger)[dayStart timeIntervalSince1970]]
														 forKey:@"date"];
										   [clean addObject:normalized];
									   }
									   strongSelf->_days = clean;
									   strongSelf->_calendarLoaded = YES;
									   [strongSelf refreshScreen];
								   }];

	TGClient *client = [TGClient shared];
	[client sparseMessagePositionsInChat:_chatId
								  filter:_filterName
						   fromMessageId:0
								   limit:100
							  completion:^(NSArray *positions, NSInteger totalCount) {
								  TGSearchCalendarViewController *strongSelf = weakSelf;
								  if (!strongSelf)
									  return;
								  strongSelf->_sparseTotal = totalCount;
								  for (NSDictionary *entry in positions) {
									  if (![entry isKindOfClass:NSDictionary.class])
										  continue;
									  NSNumber *messageId = [entry[@"messageId"] isKindOfClass:NSNumber.class]
										  ? entry[@"messageId"]
										  : nil;
									  NSNumber *position = [entry[@"position"] isKindOfClass:NSNumber.class]
										  ? entry[@"position"]
										  : nil;
									  if (!messageId || !position)
										  continue;
									  strongSelf->_positions[messageId] = position;
								  }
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
		NSDictionary *day = _days[(NSUInteger)index];
		NSString *title = [TGDateUtils stringForFullDate:(int)[day[@"date"] doubleValue]];

		NSInteger count = [day[@"count"] integerValue];
		NSString *detail = [NSString stringWithFormat:@"%d", (int)count];
		NSNumber *position = [day[@"messageId"] isKindOfClass:NSNumber.class]
			? _positions[day[@"messageId"]]
			: nil;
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
	NSInteger date = [((NSDictionary *)_days[(NSUInteger)index])[@"date"] integerValue];
	if (self.onPickDate)
		self.onPickDate(date);
}

@end
