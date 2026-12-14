#import "TGChatEventsViewController.h"

#import "TGChatEventsListBridge.h"
#import "TGChatEventsModels.h"
#import "TGChatEventRowModel.h"
#import "TGActionSheet.h"
#import "TGAlertView.h"
#import "TGChatEventsFields.h"
#import "TGChatEventsFilterViewController.h"
#import "TGChatEventsSpamViewController.h"
#import "TGChatViewController.h"
#import "TGClient.h"
#import "TGClient+ChatManagement.h"
#import "TGClient+Messages.h"
#import "TGDateUtils.h"
#import "TGGroupService.h"
#import "TGHexColour.h"
#import "TGLocalization.h"
#import "TGMessageService.h"
#import "TGStringTruncation.h"
#import "TGStrings.h"
#import "TGTableCategoryHeaderData.h"
#import "TGTableEventRowCell.h"
#import "TGTableEventRowData.h"
#import "TGTableMessageRowData.h"
#import "TGTheme.h"
#import "TGNotificationCatalog.h"
#import "TGChatService.h"
#import "TDLib.h"

static const CGFloat kTGChatEventsInfoSide = 36.0f;
static const CGFloat kTGChatEventsInfoInset = 14.0f;
static const CGFloat kTGChatEventsEmptyInset = 88.0f;
static const CGFloat kTGChatEventsEmptyMinimumHeight = 160.0f;
static const CGFloat kTGChatEventsRetryRowHeight = 44.0f;
static const NSInteger kTGChatEventsPageSize = 50;
static const NSTimeInterval kTGChatEventsSearchDelay = 0.4;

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

static NSString *TGChatEventsDayTitle(int date) {
	time_t stamp = (time_t)date;
	struct tm parts;
	localtime_r(&stamp, &parts);
	time_t now = time(0);
	struct tm nowParts;
	localtime_r(&now, &nowParts);

	if (parts.tm_year == nowParts.tm_year && parts.tm_yday == nowParts.tm_yday)
		return TGStr_Weekday_Today();
	if (parts.tm_year == nowParts.tm_year && parts.tm_yday == nowParts.tm_yday - 1)
		return TGStr_Weekday_Yesterday();

	return [TGDateUtils stringForFullDate:(int)date];
}

@interface TGChatEventsViewController () <TGChatEventsListHandler,
	UIAlertViewDelegate, UIActionSheetDelegate,
	UIImagePickerControllerDelegate, UINavigationControllerDelegate>

@property (nonatomic, strong) TGChatEventsListBridge *list;
@property (nonatomic, strong) NSMutableArray *events;
@property (nonatomic, strong) NSArray *filters;
@property (nonatomic, strong) NSArray *userIds;
@property (nonatomic, strong) NSArray *administrators;
@property (nonatomic, strong) NSMutableSet *expandedGroupIds;
@property (nonatomic, copy) NSString *searchQuery;
@property (nonatomic, assign) long long oldestEventId;
@property (nonatomic, assign) BOOL loading;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL failed;
@property (nonatomic, assign) BOOL exhausted;
@property (nonatomic, assign) NSInteger loadGeneration;
@property (nonatomic, strong) TGActionSheet *currentActionSheet;
@property (nonatomic, assign) BOOL broadcastChannel;
@property (nonatomic, assign) CGFloat rowWidth;
@property (nonatomic, strong) UIButton *infoButton;
@property (nonatomic, strong) id themeChangedObserverToken;

@end

@implementation TGChatEventsViewController

- (instancetype)initWithChatId:(int64_t)chatId {
	TGChatEventsListBridge *list = [[TGChatEventsListBridge alloc] init];
	self = [super initWithBridge:list];
	if (self) {
		self.list = list;
		list.handler = self;
		_chatId = chatId;
		self.events = [NSMutableArray array];
		self.expandedGroupIds = [NSMutableSet set];
	}
	return self;
}

- (void)dealloc {
	if (self.themeChangedObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:self.themeChangedObserverToken];
}

- (void)viewDidLoad {
	[super viewDidLoad];

	[self buildInfoButton];

	__weak typeof(self) weakSelf = self;
	self.themeChangedObserverToken = [TGThemeChanged observe:^{
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf themeChanged];
	}];

	[self start];
}

- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	[self.navigationController.view addSubview:self.infoButton];
	[self layoutInfoButton];
}

- (void)viewWillDisappear:(BOOL)animated {
	[super viewWillDisappear:animated];
	[self.infoButton removeFromSuperview];
	[self dismissActionSheet];
}

- (void)viewDidLayoutSubviews {
	[super viewDidLayoutSubviews];
	if (self.tableView.bounds.size.width != self.rowWidth) {
		self.rowWidth = self.tableView.bounds.size.width;
		[self refreshModels];
	}
	[self layoutInfoButton];
}

- (void)buildInfoButton {
	self.infoButton = [UIButton buttonWithType:UIButtonTypeCustom];
	self.infoButton.frame = CGRectMake(0, 0, kTGChatEventsInfoSide, kTGChatEventsInfoSide);
	self.infoButton.autoresizingMask =
		UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleTopMargin;
	self.infoButton.backgroundColor = [UIColor whiteColor];
	self.infoButton.layer.cornerRadius = kTGChatEventsInfoSide / 2;
	self.infoButton.layer.masksToBounds = YES;
	self.infoButton.layer.borderWidth = 1.0f / [UIScreen mainScreen].scale;
	self.infoButton.layer.borderColor = TGColourFromHex(0xd9dde2).CGColor;

	UIImage *icon = [UIImage imageNamed:@"EventsInfo.png"];
	if (icon) {
		[self.infoButton setImage:icon forState:UIControlStateNormal];
	} else {
		[self.infoButton setTitle:@"i" forState:UIControlStateNormal];
		self.infoButton.titleLabel.font = [UIFont boldSystemFontOfSize:18];
		[self.infoButton setTitleColor:TGColourFromHex(0x337acc) forState:UIControlStateNormal];
	}
	[self.infoButton addTarget:self action:@selector(infoButtonPressed)
			  forControlEvents:UIControlEventTouchUpInside];
}

- (void)themeChanged {
	[[TGTheme shared] styleNavigationBar:self.navigationController.navigationBar];
	self.view.backgroundColor = [[TGTheme shared] listBackgroundColour];
	self.tableView.backgroundColor = self.view.backgroundColor;
	[self.tableView reloadData];
}

- (void)layoutInfoButton {
	CGRect bounds = self.navigationController.view.bounds;
	self.infoButton.frame = CGRectMake(bounds.size.width - kTGChatEventsInfoSide - kTGChatEventsInfoInset,
		bounds.size.height - kTGChatEventsInfoSide - kTGChatEventsInfoInset,
		kTGChatEventsInfoSide, kTGChatEventsInfoSide);
}

- (void)infoButtonPressed {
	NSString *text = self.broadcastChannel
		? TGStr_Channel_AdminLog_InfoPanelChannelAlertText()
		: TGStr_Channel_AdminLog_InfoPanelAlertText();
	[[[TGAlertView alloc]
		initWithTitle:TGStr_Channel_AdminLog_InfoPanelAlertTitle()
			  message:text
	  cancelButtonTitle:TGStr_Common_OK()
		 okButtonTitle:nil
	   completionBlock:nil] show];
}

#pragma mark - bridge

- (void)loadModelsWithCompletion:(void (^)(TGChatEventsModels *container, NSError *error))completion {
	self.rowWidth = self.isViewLoaded ? self.tableView.bounds.size.width : 0;
	TGChatEventsModels *container = [[TGChatEventsModels alloc] init];
	container.models = [self builtRows];
	completion(container, nil);
}

- (void)refreshModels {
	self.list.models = [self builtRows];
	if (self.isViewLoaded)
		[self refreshScreen];
}

- (void)redraw {
	[self refreshModels];
}

- (NSString *)screenTitle {
	return TGStr_Group_Info_AdminLog();
}

- (NSString *)filterTitle {
	return TGStr_Channel_AdminLogFilter_Title();
}

- (BOOL)hasMore {
	return self.loaded && !self.exhausted;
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

- (void)loadNextPage {
	[self loadNextPageFromService];
}

- (void)selectModel:(TGChatEventRowModel *)model {
	if (model.isSpam) {
		[self spamBannerPressed];
		return;
	}
	if (model.isRetry) {
		[self reload];
		return;
	}
	if (model.groupKey) {
		[self toggleGroupExpanded:model.groupKey];
		return;
	}
	if (model.event) {
		[self eventTapped:model.event identifier:[@"row_" stringByAppendingString:model.identifier]];
	}
}

#pragma mark - rows

- (NSArray *)builtRows {
	self.rowWidth = self.isViewLoaded ? self.tableView.bounds.size.width : 0;
	NSMutableArray *rows = [NSMutableArray array];
	NSUInteger reportable = [self reportableEvents].count;
	if (reportable) {
		TGChatEventRowModel *model = [[TGChatEventRowModel alloc] init];
		model.identifier = @"spam";
		model.title = TGStr_ChatEvents_AntiSpamReviewDRemoved((NSInteger)reportable);
		model.isSpam = YES;
		[rows addObject:model];
	}

	NSArray *days = [self dayGroups];
	if (days.count) {
		for (NSDictionary *day in days) {
			NSArray *events = day[@"rows"];
			for (NSUInteger index = 0; index < events.count; index++)
				[rows addObject:[self rowModelForEvent:events[index] first:(index == 0) sectionTitle:day[@"title"]]];
		}
	} else {
		[rows addObject:[self statusRowModel]];
		if (self.failed) {
			TGChatEventRowModel *retry = [[TGChatEventRowModel alloc] init];
			retry.identifier = @"retry";
			retry.isRetry = YES;
			[rows addObject:retry];
		}
	}
	return rows;
}

- (TGChatEventRowModel *)statusRowModel {
	NSString *title = nil;
	NSString *text = nil;
	CGFloat reserved = 0;
	if (self.loading) {
		title = TGStr_Channel_NotificationLoading();
		text = @"";
	} else if (self.failed) {
		title = TGStr_Channel_AdminLog_LoadErrorTitle();
		text = TGStr_Channel_AdminLog_LoadErrorText();
		reserved = kTGChatEventsRetryRowHeight;
	} else if (self.searchQuery.length) {
		title = TGStr_Channel_AdminLog_EmptyFilterTitle();
		text = TGStr_Channel_AdminLog_EmptyFilterQueryText(self.searchQuery);
	} else if (self.filters.count || self.userIds.count) {
		title = TGStr_Channel_AdminLog_EmptyFilterTitle();
		text = TGStr_Channel_AdminLog_EmptyFilterText();
	} else {
		title = TGStr_Channel_AdminLog_EmptyTitle();
		text = TGStr_Channel_AdminLog_InfoPanelChannelAlertText();
	}
	CGFloat available = self.isViewLoaded
		? self.tableView.bounds.size.height - kTGChatEventsEmptyInset - reserved
		: 0;
	NSInteger height = (NSInteger)MAX(kTGChatEventsEmptyMinimumHeight, available);
	TGChatEventRowModel *model = [[TGChatEventRowModel alloc] init];
	model.identifier = @"status";
	model.isStatus = YES;
	model.title = title;
	model.statusText = text;
	model.height = height;
	return model;
}

- (TGChatEventRowModel *)rowModelForEvent:(NSDictionary *)event first:(BOOL)first sectionTitle:(NSString *)sectionTitle {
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

	TGChatEventRowModel *model = [[TGChatEventRowModel alloc] init];
	model.identifier = identifier;
	model.sectionTitle = sectionTitle;
	model.isFirst = first;
	model.title = name;
	model.body = body;
	model.date = [TGDateUtils stringForShortTime:TGEventsInt(event, @"date")];
	model.initials = TGChatEventsInitials(name);
	model.colourId = TGEventsLongLong(event, @"userId");
	model.height = (NSInteger)[TGTableEventRowCell heightForText:body width:self.rowWidth];
	model.event = event;
	model.groupKey = groupKey;
	model.canReportNotSpam = [TGEventsNumber(event, @"canReportNotSpam") boolValue];
	BOOL selectable = group || messageId != 0;
	model.isEvent = selectable;
	model.isPlainEvent = !selectable;
	return model;
}

#pragma mark - grouping

- (NSArray *)dayGroups {
	NSMutableArray *days = [NSMutableArray array];
	NSString *currentTitle = nil;
	NSMutableArray *currentRows = nil;
	for (NSDictionary *event in [self groupedDisplayEvents]) {
		NSString *title = TGChatEventsDayTitle(TGEventsInt(event, @"date"));
		if (!currentTitle || ![title isEqualToString:currentTitle]) {
			currentTitle = title;
			currentRows = [NSMutableArray array];
			[days addObject:@{ @"title": title, @"rows": currentRows }];
		}
		[currentRows addObject:event];
	}
	return days;
}

- (NSString *)summaryForEvent:(NSDictionary *)event {
	NSString *text = TGEventsText(event, @"text");
	if (text.length)
		return text;
	NSString *action = TGEventsText(event, @"action");
	if (action.length)
		return action;
	return TGStr_ChatEvents_UnknownAction();
}

- (NSArray *)groupedDisplayEvents {
	NSMutableArray *display = [NSMutableArray array];
	NSInteger count = self.events.count;
	NSInteger i = 0;
	while (i < count) {
		NSDictionary *event = self.events[i];
		if ([TGEventsText(event, @"action") isEqualToString:@"MessageDeleted"]) {
			long long userId = TGEventsLongLong(event, @"userId");
			NSInteger j = i + 1;
			while (j < count) {
				NSDictionary *next = self.events[j];
				if (![TGEventsText(next, @"action") isEqualToString:@"MessageDeleted"])
					break;
				if (TGEventsLongLong(next, @"userId") != userId)
					break;
				j++;
			}
			NSInteger length = j - i;
			if (length > 1) {
				NSArray *subEvents = [self.events subarrayWithRange:NSMakeRange(i, length)];
				NSNumber *groupKey = TGEventsNumber(event, @"eventId");
				[display addObject:[self groupHeaderForSubEvents:subEvents groupKey:groupKey]];
				if (groupKey && [self.expandedGroupIds containsObject:groupKey])
					[display addObjectsFromArray:subEvents];
				i = j;
				continue;
			}
		}
		[display addObject:event];
		i++;
	}
	return display;
}

- (NSDictionary *)groupHeaderForSubEvents:(NSArray *)subEvents groupKey:(NSNumber *)groupKey {
	NSDictionary *first = subEvents.firstObject;
	NSString *name = TGEventsText(first, @"name");
	if (!name.length)
		name = TGStr_Premium_GiftedTitle_Someone();

	NSMutableArray *peerNames = [NSMutableArray array];
	NSMutableSet *seenAuthors = [NSMutableSet set];
	for (NSDictionary *sub in subEvents) {
		NSString *authorName = TGEventsText(sub, @"messageAuthorName");
		if (!authorName.length || [seenAuthors containsObject:authorName])
			continue;
		[seenAuthors addObject:authorName];
		[peerNames addObject:authorName];
	}
	NSString *peerNamesText = peerNames.count ? [peerNames componentsJoinedByString:@", "] : name;

	BOOL expanded = groupKey && [self.expandedGroupIds containsObject:groupKey];
	NSString *messagesString = TGStr_Channel_AdminLog_MessageManyDeleted_Messages((NSInteger)subEvents.count);
	NSString *moreText = expanded
		? TGStr_Channel_AdminLog_MessageManyDeleted_HideAll()
		: TGStr_Channel_AdminLog_MessageManyDeleted_ShowAll();

	NSString *text = TGStr_Channel_AdminLog_MessageManyDeletedMore(name, messagesString, peerNamesText, moreText);

	NSMutableDictionary *header = [NSMutableDictionary dictionaryWithDictionary:first];
	header[@"isGroupHeader"] = @YES;
	header[@"groupKey"] = groupKey ?: @0;
	header[@"text"] = text;
	header[@"messageId"] = @0;
	header[@"canReportNotSpam"] = @NO;
	return header;
}

- (void)toggleGroupExpanded:(NSNumber *)groupKey {
	if (!groupKey)
		return;
	if ([self.expandedGroupIds containsObject:groupKey])
		[self.expandedGroupIds removeObject:groupKey];
	else
		[self.expandedGroupIds addObject:groupKey];
	[self redraw];
}

#pragma mark - loading

- (void)start {
	[self loadAdministrators];
	[self loadChatKind];
	[self reload];
}

- (void)loadAdministrators {
	if (self.chatId == 0)
		return;
	__weak typeof(self) weakSelf = self;
	[TGGroupService administratorsForChat:self.chatId
								  completion:^(NSArray *administrators, TDError *error) {
									  __strong typeof(weakSelf) strongSelf = weakSelf;
									  if (!strongSelf)
										  return;
									  strongSelf.administrators = error ? nil : administrators;
								  }];
}

- (void)loadChatKind {
	if (self.chatId == 0)
		return;
	__weak typeof(self) weakSelf = self;
	[TGChatService canSendInChat:self.chatId
						  completion:^(BOOL canSend, BOOL isChannel, TDChatPermissions *permissions, NSInteger slowModeSecondsRemaining, BOOL isMember, BOOL topicClosed, TDError *error) {
							  __strong typeof(weakSelf) strongSelf = weakSelf;
							  if (!strongSelf || error)
								  return;
							  strongSelf.broadcastChannel = isChannel;
						  }];
}

- (void)reload {
	self.loading = NO;
	self.loaded = NO;
	self.failed = NO;
	self.exhausted = NO;
	self.oldestEventId = 0;
	self.loadGeneration++;
	[self.events removeAllObjects];
	[self.expandedGroupIds removeAllObjects];
	[self loadNextPageFromService];
	[self redraw];
}

- (void)loadNextPageFromService {
	if (self.loading || self.exhausted)
		return;
	if (self.chatId == 0) {
		self.loaded = YES;
		self.failed = YES;
		return;
	}

	self.loading = YES;
	NSInteger generation = self.loadGeneration;
	long long from = self.oldestEventId;
	__weak typeof(self) weakSelf = self;
	[TGChatService eventLogForChat:self.chatId
								 query:self.searchQuery
						   fromEventId:from
								 limit:kTGChatEventsPageSize
							   filters:self.filters
							   userIds:self.userIds
							completion:^(NSArray *events, TDError *error) {
								__strong typeof(weakSelf) strongSelf = weakSelf;
								if (!strongSelf)
									return;
								if (generation != strongSelf.loadGeneration)
									return;
								[strongSelf handlePage:error ? nil : events fromEventId:from];
							}];
}

- (void)handlePage:(NSArray *)events fromEventId:(long long)from {
	self.loading = NO;
	self.loaded = YES;

	if (![events isKindOfClass:[NSArray class]]) {
		self.failed = self.events.count == 0;
		[self redraw];
		return;
	}

	self.failed = NO;
	if (events.count == 0) {
		self.exhausted = YES;
	} else {
		for (NSDictionary *event in events) {
			if (![event isKindOfClass:[NSDictionary class]])
				continue;
			[self.events addObject:event];
			long long eventId = TGEventsLongLong(event, @"eventId");
			if (eventId != 0)
				self.oldestEventId = eventId;
		}
		if ((NSInteger)events.count < kTGChatEventsPageSize)
			self.exhausted = YES;
		if (self.oldestEventId == from)
			self.exhausted = YES;
	}
	[self redraw];
}

- (void)searchQueryChanged:(NSString *)text {
	[NSObject cancelPreviousPerformRequestsWithTarget:self
											 selector:@selector(runSearch)
											   object:nil];

	NSString *query = [text stringByTrimmingCharactersInSet:
			[NSCharacterSet whitespaceAndNewlineCharacterSet]];
	if (query.length == 0) {
		self.searchQuery = nil;
		[self reload];
		return;
	}

	self.searchQuery = query;
	[self performSelector:@selector(runSearch) withObject:nil afterDelay:kTGChatEventsSearchDelay];
}

- (void)runSearch {
	if (!self.searchQuery.length)
		return;
	[self reload];
}

- (void)runSearchNow {
	[NSObject cancelPreviousPerformRequestsWithTarget:self
											 selector:@selector(runSearch)
											   object:nil];
	[self runSearch];
}

#pragma mark - actions

- (NSArray *)reportableEvents {
	NSMutableArray *reportable = [NSMutableArray array];
	for (NSDictionary *event in self.events) {
		if (![TGEventsNumber(event, @"canReportNotSpam") boolValue])
			continue;
		if (TGEventsLongLong(event, @"messageId") == 0)
			continue;
		[reportable addObject:event];
	}
	return reportable;
}

- (void)eventTapped:(NSDictionary *)event identifier:(NSString *)identifier {
	int64_t messageId = (int64_t)TGEventsLongLong(event, @"messageId");
	if (messageId == 0)
		return;
	BOOL canReportNotSpam = [TGEventsNumber(event, @"canReportNotSpam") boolValue];

	NSMutableArray *actions = [NSMutableArray array];
	TGActionSheetAction *jumpAction = [[TGActionSheetAction alloc]
		initWithTitle:TGStr_ChatEvents_GoToMessage()
			   action:@"jump"];
	[actions addObject:jumpAction];
	if (canReportNotSpam) {
		TGActionSheetAction *notSpamAction = [[TGActionSheetAction alloc]
			initWithTitle:TGStr_Conversation_ContextMenuReportFalsePositive()
				   action:@"notSpam"];
		[actions addObject:notSpamAction];
	}
	TGActionSheetAction *cancelAction = [[TGActionSheetAction alloc]
		initWithTitle:TGStr_Common_Cancel()
			   action:@"cancel"
				 type:TGActionSheetActionTypeCancel];
	[actions addObject:cancelAction];

	__weak typeof(self) weakSelf = self;
	self.currentActionSheet = [[TGActionSheet alloc]
		initWithTitle:nil
			  actions:actions
		  actionBlock:^(__unused id target, NSString *action) {
			  __strong typeof(weakSelf) strongSelf = weakSelf;
			  if (!strongSelf)
				  return;
			  strongSelf.currentActionSheet = nil;
			  if ([action isEqualToString:@"jump"])
				  [strongSelf jumpToMessage:messageId];
			  else if ([action isEqualToString:@"notSpam"])
				  [strongSelf reportNotSpamForMessage:messageId];
		  }
			   target:self];
	[self.currentActionSheet tg_showFromRect:[self rectForRowWithIdentifier:identifier]
									  inView:self.tableView];
}

- (void)dismissActionSheet {
	TGActionSheet *sheet = self.currentActionSheet;
	if (!sheet)
		return;
	[sheet dismissWithClickedButtonIndex:sheet.cancelButtonIndex animated:NO];
	self.currentActionSheet = nil;
}

- (void)showAlertWithMessage:(NSString *)message {
	[[[TGAlertView alloc] initWithTitle:nil message:message cancelButtonTitle:TGStr_Common_OK()
						  okButtonTitle:nil
						completionBlock:nil] show];
}

- (void)jumpToMessage:(int64_t)messageId {
	__weak typeof(self) weakSelf = self;
	[TGMessageService messagePropertiesWithChatId:self.chatId
										messageId:messageId
									   completion:^(TDMessageProperties *properties, TDError *error) {
										__strong typeof(weakSelf) strongSelf = weakSelf;
										if (!strongSelf)
											return;
										if (error != nil || !properties) {
											[strongSelf showAlertWithMessage:
													TGStr_ChatEvents_MessageNoLongerInChat()];
											return;
										}
										[strongSelf openChatFocusingMessage:messageId];
									}];
}

- (void)openChatFocusingMessage:(int64_t)messageId {
	UINavigationController *navigation = self.navigationController;
	int64_t chatId = self.chatId;
	for (UIViewController *existing in navigation.viewControllers) {
		if (![existing isKindOfClass:[TGChatViewController class]])
			continue;
		TGChatViewController *chat = (TGChatViewController *)existing;
		if (chat.chatId != chatId)
			continue;
		[navigation popToViewController:existing animated:YES];
		[chat scrollToMessageId:messageId];
		return;
	}

	NSString *chatTitle = self.chatTitle;
	TGChatViewController *controller = [[TGChatViewController alloc] init];
	controller.chatId = chatId;
	controller.chatTitle = chatTitle.length ? chatTitle : TGStr_ChatList_UnnamedChat();
	controller.group = YES;
	controller.focusMessageId = messageId;
	[navigation pushViewController:controller animated:YES];
}

- (void)reportNotSpamForMessage:(int64_t)messageId {
	__weak typeof(self) weakSelf = self;
	TGClient *client = [TGClient shared];
	[client
		reportAntiSpamFalsePositiveForMessage:messageId
									   inChat:self.chatId
								   completion:^(TDError *error) {
									   __strong typeof(weakSelf) strongSelf = weakSelf;
									   if (!strongSelf)
										   return;
									   if (error) {
										   [strongSelf showAlertWithMessage:
											   TGStr_ChatEvents_DeletionCouldNotBeReported()];
										   return;
									   }
									   [strongSelf markReported:@[ [NSNumber numberWithLongLong:messageId] ]];
									   [strongSelf showAlertWithMessage:
										   TGStr_Group_AdminLog_AntiSpamFalsePositiveReportedText()];
								   }];
}

- (void)spamBannerPressed {
	NSArray *reportable = [self reportableEvents];
	if (!reportable.count)
		return;

	TGChatEventsSpamViewController *controller = [[TGChatEventsSpamViewController alloc]
		initWithEntries:reportable
				 chatId:self.chatId];
	__weak typeof(self) weakSelf = self;
	controller.completion = ^(NSArray *reportedMessageIds) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf markReported:reportedMessageIds];
	};
	[self.navigationController pushViewController:controller animated:YES];
}

- (void)markReported:(NSArray *)messageIds {
	if (!messageIds.count)
		return;
	for (NSInteger index = 0; index < self.events.count; index++) {
		NSDictionary *event = self.events[index];
		NSNumber *messageId = TGEventsNumber(event, @"messageId");
		if (!messageId || ![messageIds containsObject:messageId])
			continue;
		NSMutableDictionary *updated = [NSMutableDictionary dictionaryWithDictionary:event];
		[updated setObject:[NSNumber numberWithBool:NO] forKey:@"canReportNotSpam"];
		[self.events replaceObjectAtIndex:index withObject:updated];
	}
	[self redraw];
}

- (void)presentFilter {
	TGChatEventsFilterViewController *controller = [[TGChatEventsFilterViewController alloc]
		initWithFilters:self.filters
		 administrators:self.administrators
				userIds:self.userIds];
	__weak typeof(self) weakSelf = self;
	controller.completion = ^(NSArray *filters, NSArray *userIds) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.filters = filters;
		strongSelf.userIds = userIds;
		[strongSelf reload];
	};

	UINavigationController *navigation =
		[[UINavigationController alloc] initWithRootViewController:controller];
	[[TGTheme shared] styleNavigationBar:navigation.navigationBar];
	[self presentViewController:navigation animated:YES completion:nil];
}

@end
