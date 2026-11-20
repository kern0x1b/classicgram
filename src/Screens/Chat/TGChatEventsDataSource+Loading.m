#import "TGChatEventsDataSourceInternal.h"

#import "TGChatEventsFields.h"
#import "TGChatEventsViewController.h"
#import "TGClient.h"
#import "TGClient+ChatManagement.h"
#import "TGClient+Messages.h"
#import "TGChatService.h"
#import "TGGroupService.h"

static const NSInteger kTGChatEventsPageSize = 50;
static const NSTimeInterval kTGChatEventsSearchDelay = 0.4;

@implementation TGChatEventsDataSource (Loading)

- (void)loadAdministrators {
	int64_t chatId = self.controller.chatId;
	if (chatId == 0)
		return;
	__weak typeof(self) weakSelf = self;
	[TGGroupService administratorsForChat:chatId
								  completion:^(NSArray *administrators, TDError *error) {
									  __strong typeof(weakSelf) strongSelf = weakSelf;
									  if (!strongSelf)
										  return;
									  strongSelf.administrators = error ? nil : administrators;
								  }];
}

- (void)loadChatKind {
	int64_t chatId = self.controller.chatId;
	if (chatId == 0)
		return;
	__weak typeof(self) weakSelf = self;
	[TGChatService canSendInChat:chatId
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
	[self loadNextPage];
	[self redraw];
}

- (void)loadNextPage {
	if (self.loading || self.exhausted)
		return;
	int64_t chatId = self.controller.chatId;
	if (chatId == 0) {
		self.loaded = YES;
		self.failed = YES;
		return;
	}

	self.loading = YES;
	NSInteger generation = self.loadGeneration;
	long long from = self.oldestEventId;
	__weak typeof(self) weakSelf = self;
	[TGChatService eventLogForChat:chatId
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

@end
