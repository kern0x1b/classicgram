#import "TGChatEventsDataSourceInternal.h"

#import "TGChatEventsFields.h"
#import "TGChatEventsViewController.h"
#import "TGDateUtils.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGStringTruncation.h"
#import "TGTableCategoryHeaderData.h"
#import "TGTableEventRowCell.h"
#import "TGTableEventRowData.h"
#import "TGTableMessageRowData.h"
#import "TGTableRow.h"
#import "TGTableSection.h"

static const CGFloat kTGChatEventsHeaderHeight = 26.0f;
static const CGFloat kTGChatEventsEmptyInset = 88.0f;
static const CGFloat kTGChatEventsEmptyMinimumHeight = 160.0f;
static const CGFloat kTGChatEventsRetryRowHeight = 44.0f;

static NSString *TGChatEventsInitials(NSString *name) {
	if (![name isKindOfClass:[NSString class]] || !name.length)
		return @"?";
	NSMutableString *initials = [NSMutableString string];
	NSInteger taken = 0;
	NSArray *words = [name componentsSeparatedByString:@" "];
	for (NSString *word in words) {
		if (!word.length)
			continue;
		[initials appendString:[TGSafeFirstCharacter(word) uppercaseString]];
		if (++taken >= 2)
			break;
	}
	return initials.length ? initials : @"?";
}

@implementation TGChatEventsDataSource

- (instancetype)init {
	self = [super init];
	if (self) {
		_events = [NSMutableArray array];
		_expandedGroupIds = [NSMutableSet set];
	}
	return self;
}

- (void)start {
	[self loadAdministrators];
	[self loadChatKind];
	[self reload];
}

- (void)redraw {
	if (self.controller.isViewLoaded)
		[self.controller refreshScreen];
}

- (void)dismissActionSheet {
	TGActionSheet *sheet = self.currentActionSheet;
	if (!sheet)
		return;
	[sheet dismissWithClickedButtonIndex:sheet.cancelButtonIndex animated:NO];
	self.currentActionSheet = nil;
}

- (NSString *)screenTitle {
	return TGStr_Group_Info_AdminLog();
}

- (NSString *)filterTitle {
	return TGStr_Channel_AdminLogFilter_Title();
}

- (void)filterPressed {
	[self presentFilter];
}

- (void)searchChanged:(NSString *)text {
	[self searchQueryChanged:text];
}

- (void)searchSubmitted {
	[self runSearchNow];
}

- (NSArray *)eventSections {
	self.rowWidth = self.controller.isViewLoaded ? self.controller.tableView.bounds.size.width : 0;

	NSMutableArray *sections = [NSMutableArray array];
	NSUInteger reportable = [self reportableEvents].count;
	if (reportable)
		[sections addObject:[self spamSectionWithCount:reportable]];

	NSArray *days = [self dayGroups];
	if (days.count)
		[sections addObjectsFromArray:[self daySectionsForDays:days]];
	else
		[sections addObject:[self statusSection]];
	return sections;
}

- (TGTableSection *)spamSectionWithCount:(NSUInteger)count {
	TGTableSection *section = [TGTableSection sectionWithIdentifier:@"spam" header:nil footer:nil];
	[section addRow:[TGTableRow actionRowWithIdentifier:@"spam"
												  title:TGStr_ChatEvents_AntiSpamReviewDRemoved((NSInteger)count)
												enabled:YES
												 action:^{
													 [self spamBannerPressed];
												 }]];
	return section;
}

- (NSArray *)daySectionsForDays:(NSArray *)days {
	NSMutableArray *sections = [NSMutableArray array];
	NSUInteger index = 0;
	for (NSDictionary *day in days) {
		TGTableSection *section = [TGTableSection sectionWithIdentifier:[NSString stringWithFormat:@"day.%lu", (unsigned long)index]
																 header:nil
																 footer:nil];
		section.headerSlotData = [self categoryHeaderWithTitle:day[@"title"] first:(index == 0)];
		section.headerSlotHeight = kTGChatEventsHeaderHeight;
		for (NSDictionary *event in day[@"rows"])
			[section addRow:[self rowForEvent:event]];
		[sections addObject:section];
		index++;
	}

	TGTableSection *last = sections.lastObject;
	last.hasMore = self.loaded && !self.exhausted;
	last.loadMoreAction = ^{
		[self loadNextPage];
	};
	return sections;
}

- (TGTableSection *)statusSection {
	TGTableSection *section = [TGTableSection sectionWithIdentifier:@"status" header:nil footer:nil];
	if (self.loading) {
		[section addRow:[self messageRowWithIdentifier:@"status"
												 title:TGStr_Channel_NotificationLoading()
												  text:@""
											  reserved:0]];
	} else if (self.failed) {
		[section addRow:[self messageRowWithIdentifier:@"status"
												 title:TGStr_Channel_AdminLog_LoadErrorTitle()
												  text:TGStr_Channel_AdminLog_LoadErrorText()
											  reserved:kTGChatEventsRetryRowHeight]];
		[section addRow:[TGTableRow actionRowWithIdentifier:@"retry"
													  title:TGStr_Common_Retry()
													enabled:YES
													 action:^{
														 [self reload];
													 }]];
	} else if (self.searchQuery.length) {
		[section addRow:[self messageRowWithIdentifier:@"status"
												 title:TGStr_Channel_AdminLog_EmptyFilterTitle()
												  text:TGStr_Channel_AdminLog_EmptyFilterQueryText(self.searchQuery)
											  reserved:0]];
	} else if (self.filters.count || self.userIds.count) {
		[section addRow:[self messageRowWithIdentifier:@"status"
												 title:TGStr_Channel_AdminLog_EmptyFilterTitle()
												  text:TGStr_Channel_AdminLog_EmptyFilterText()
											  reserved:0]];
	} else {
		[section addRow:[self messageRowWithIdentifier:@"status"
												 title:TGStr_Channel_AdminLog_EmptyTitle()
												  text:TGStr_Channel_AdminLog_InfoPanelChannelAlertText()
											  reserved:0]];
	}
	return section;
}

- (TGTableRow *)messageRowWithIdentifier:(NSString *)identifier
								   title:(NSString *)title
									text:(NSString *)text
								reserved:(CGFloat)reserved {
	TGTableMessageRowData *data = [[TGTableMessageRowData alloc] init];
	data.title = title;
	data.text = text;
	CGFloat available = self.controller.isViewLoaded
		? self.controller.tableView.bounds.size.height - kTGChatEventsEmptyInset - reserved
		: 0;
	NSInteger height = (NSInteger)MAX(kTGChatEventsEmptyMinimumHeight, available);
	return [TGTableRow componentRowWithIdentifier:identifier height:height data:data];
}

- (TGTableRow *)rowForEvent:(NSDictionary *)event {
	BOOL group = [TGEventsNumber(event, @"isGroupHeader") boolValue];
	NSNumber *groupKey = TGEventsNumber(event, @"groupKey");
	int64_t messageId = (int64_t)TGEventsLongLong(event, @"messageId");
	NSString *identifier = group
		? [NSString stringWithFormat:@"group.%@", groupKey]
		: [NSString stringWithFormat:@"event.%lld", TGEventsLongLong(event, @"eventId")];

	NSString *name = TGEventsText(event, @"name");
	if (!name.length)
		name = TGStr_Premium_GiftedTitle_Someone();
	NSString *body = [self summaryForEvent:event];

	TGTableEventRowData *data = [[TGTableEventRowData alloc] init];
	data.title = name;
	data.body = body;
	data.date = [TGDateUtils stringForShortTime:TGEventsInt(event, @"date")];
	data.initials = TGChatEventsInitials(name);
	data.colourId = TGEventsLongLong(event, @"userId");
	data.selectable = group || messageId != 0;

	NSInteger height = (NSInteger)[TGTableEventRowCell heightForText:body width:self.rowWidth];
	TGTableRow *row = [TGTableRow componentRowWithIdentifier:identifier height:height data:data];
	if (group)
		return [row tappedWith:^{
			[self toggleGroupExpanded:groupKey];
		}];
	if (messageId != 0)
		return [row tappedWith:^{
			[self eventTapped:event identifier:identifier];
		}];
	return row;
}

- (TGTableCategoryHeaderData *)categoryHeaderWithTitle:(NSString *)title first:(BOOL)first {
	TGTableCategoryHeaderData *data = [[TGTableCategoryHeaderData alloc] init];
	data.title = title;
	data.first = first;
	data.quiet = YES;
	return data;
}

@end
