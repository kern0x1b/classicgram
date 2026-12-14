#import "TGSearchCalendarViewController.h"
#import "TGSearchCalendarListBridge.h"
#import "TGSearchCalendarModels.h"
#import "TGStrings.h"
#import "TGAlertView.h"
#import "TGClient+Search.h"
#import "TDLib.h"
#import "TGMessageCalendarService.h"
#import "TGMessageService.h"

@interface TGSearchCalendarViewController () <TGSearchCalendarListHandler>
@property (nonatomic, strong) TGSearchCalendarListBridge *list;
@property (nonatomic, strong) NSArray<TDMessageCalendarDay *> *days;
@property (nonatomic, strong) NSMutableDictionary *positions;
@property (nonatomic, assign) NSInteger sparseTotal;
@end

@implementation TGSearchCalendarViewController

- (instancetype)initWithStyle:(UITableViewStyle)style {
	TGSearchCalendarListBridge *list = [[TGSearchCalendarListBridge alloc] init];
	self = [super initWithBridge:list];
	if (self) {
		self.list = list;
		list.handler = self;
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
	[[[TGAlertView alloc] initWithTitle:@"" message:TGStr_Login_UnknownError() delegate:nil
		cancelButtonTitle:TGStr_Common_OK() otherButtonTitles:nil] show];
}

- (NSArray *)dayModels {
	NSMutableArray *models = [NSMutableArray arrayWithCapacity:_days.count];
	for (NSInteger index = 0; index < (NSInteger)_days.count; index++) {
		TDMessageCalendarDay *day = _days[(NSUInteger)index];
		NSMutableDictionary *model = [NSMutableDictionary dictionary];
		model[@"date"] = @(day.message.date);
		model[@"count"] = @(day.totalCount);
		model[@"index"] = @(index);
		NSNumber *position = _positions[@(day.message.identifier)];
		if (position)
			model[@"position"] = position;
		[models addObject:model];
	}
	return models;
}

- (void)loadModelsWithCompletion:(void (^)(TGSearchCalendarModels *container, NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[TGMessageCalendarService messageCalendarForChat:_chatId
										   topic:nil
									   filter:_calendarFilterName
								fromMessageId:0
								   completion:^(TDMessageCalendar *calendar, TDError *error) {
									   TGSearchCalendarViewController *strongSelf = weakSelf;
									   if (!strongSelf)
										   return;
									   if (error) {
										   [strongSelf showCalendarLoadFailure];
										   completion(nil, [NSError errorWithDomain:@"TGSearchCalendarViewController" code:0 userInfo:nil]);
										   return;
									   }
									   NSMutableArray *clean = [NSMutableArray array];
									   for (TDMessageCalendarDay *day in calendar.days) {
										   if (!day.message || day.message.date <= 0)
											   continue;
										   [clean addObject:day];
									   }
									   strongSelf->_days = clean;
									   TGSearchCalendarModels *container = [[TGSearchCalendarModels alloc] init];
									   container.models = [strongSelf dayModels];
									   completion(container, nil);
								   }];

	[TGMessageService sparseMessagePositionsInChat:_chatId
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
								  strongSelf.list.models = [strongSelf dayModels];
								  [strongSelf refreshScreen];
							  }];
}

- (void)selectModel:(NSDictionary *)model {
	[self pickDayAtIndex:[model[@"index"] integerValue]];
}

- (void)refreshScreen {
	[super refreshScreen];
	self.navigationItem.prompt = _sparseTotal > 0
		? TGStr_Chat_JumpToDate_MessagesInChatFormat(TGStr_ChatList_Search_Messages(_sparseTotal), (_chatTitle.length ? _chatTitle : TGStr_HashtagSearch_ThisChat()))
		: nil;
}

- (void)pickDayAtIndex:(NSInteger)index {
	if (index >= (NSInteger)_days.count)
		return;
	NSInteger date = TGSearchCalendarDayStart(_days[(NSUInteger)index].message.date);
	if (self.onPickDate)
		self.onPickDate(date);
}

@end
