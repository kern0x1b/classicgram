#import "TGProfileStatisticsViewController.h"
#import "TGProfileStatisticsListBridge.h"
#import "TGStatisticsRowModel.h"
#import "TDError.h"
#import "TDLib.h"
#import "TGChannelsDerivation.h"
#import "TGClient.h"
#import "TGClient+ChatState.h"
#import "TGContactsService.h"
#import "TGDateUtils.h"
#import "TGPremiumService.h"
#import "TGProfileService.h"
#import "TGLocalization.h"
#import "TGMessageStatisticsViewController.h"
#import "TGProfileStyle.h"
#import "TGProfileViewController.h"
#import "TGProfileViewControllerInternal.h"
#import "TGStoryStatisticsViewController.h"
#import "TGStrings.h"
#import "TGTheme.h"
#import "TGUserDisplayName.h"
#import "TGAlertView.h"

static NSString *TGStatsValueText(double value) {
	return (value == floor(value))
		? [NSString stringWithFormat:@"%lld", (long long)value]
		: [NSString stringWithFormat:@"%.2f", value];
}

static NSString *TGStatsGrowthText(double growth) {
	if (fabs(growth) < 0.005)
		return nil;
	return [NSString stringWithFormat:@"%@%.2f%%", (growth > 0 ? @"+" : @""), growth];
}

static NSString *TGStatsDetailText(TDStatisticalValue *value) {
	NSString *valueText = TGStatsValueText(value.value);
	NSString *growth = TGStatsGrowthText(value.growthRatePercentage);
	return growth ? [NSString stringWithFormat:@"%@  %@", valueText, growth] : valueText;
}

static long long TGStatsStoryId(TDChatStatisticsInteractionInfo *info) {
	if (![info.objectType isKindOfClass:TDChatStatisticsObjectTypeStory.class])
		return 0;
	return ((TDChatStatisticsObjectTypeStory *)info.objectType).storyId;
}

static long long TGStatsMessageId(TDChatStatisticsInteractionInfo *info) {
	if (![info.objectType isKindOfClass:TDChatStatisticsObjectTypeMessage.class])
		return 0;
	return ((TDChatStatisticsObjectTypeMessage *)info.objectType).messageId;
}

static NSArray<NSNumber *> *TGStatsUserIds(TDChatStatistics *stats) {
	if (stats.kind != TDChatStatisticsKindChatStatisticsSupergroup)
		return @[];
	TDChatStatisticsSupergroup *supergroup = (TDChatStatisticsSupergroup *)stats;
	NSMutableOrderedSet<NSNumber *> *userIds = [NSMutableOrderedSet orderedSet];
	for (TDChatStatisticsMessageSenderInfo *info in supergroup.topSenders)
		[userIds addObject:@(info.userId)];
	for (TDChatStatisticsAdministratorActionsInfo *info in supergroup.topAdministrators)
		[userIds addObject:@(info.userId)];
	for (TDChatStatisticsInviterInfo *info in supergroup.topInviters)
		[userIds addObject:@(info.userId)];
	return userIds.array;
}

@interface TGProfileStatisticsViewController () <TGProfileStatisticsListHandler>
@property (nonatomic, strong) TGProfileStatisticsListBridge *list;
@property (nonatomic, strong) TDChatStatistics *statistics;
@property (nonatomic, strong) NSDictionary<NSNumber *, NSString *> *peopleNames;
@property (nonatomic, strong) NSArray *boosters;
@property (nonatomic, strong) TDChatBoostStatus *boostStatus;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, strong) NSString *loadError;
@property (nonatomic, assign) NSInteger mode;
@property (nonatomic, strong) NSArray *chartPoints;
@property (nonatomic, strong) NSString *chartLeftDate;
@property (nonatomic, strong) NSString *chartRightDate;
@property (nonatomic, strong) NSString *chartError;
@property (nonatomic, strong) NSMutableArray *extraGraphs;
@end

@implementation TGProfileStatisticsViewController

- (instancetype)init {
	TGProfileStatisticsListBridge *list = [[TGProfileStatisticsListBridge alloc] init];
	self = [super initWithBridge:list];
	if (!self)
		return nil;
	_list = list;
	list.handler = self;
	_boosters = @[];
	_chartPoints = @[];
	_extraGraphs = [NSMutableArray array];
	return self;
}

- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	[[TGTheme shared] styleNavigationBar:self.navigationController.navigationBar];
}

#pragma mark - mode

- (NSArray *)modeTitles {
	if (self.channelChat)
		return @[ TGStr_Stats_Growth(), TGStr_Stats_Boosts() ];
	return @[ TGStr_Stats_Growth(), TGStr_Stats_GroupMembers(), TGStr_Stats_Boosts() ];
}

- (NSArray *)modeValues {
	if (self.channelChat)
		return @[ @0, @2 ];
	return @[ @0, @1, @2 ];
}

- (NSInteger)modeIndex {
	return (NSInteger)[[self modeValues] indexOfObject:@(self.mode)];
}

- (void)selectMode:(NSInteger)index {
	NSArray *values = [self modeValues];
	if (index < 0 || index >= (NSInteger)values.count)
		return;
	NSInteger mode = [values[(NSUInteger)index] integerValue];
	if (self.mode == mode)
		return;
	self.mode = mode;
	[self refreshListModels];
}

#pragma mark - loading

- (void)showLoadError {
	[[[TGAlertView alloc] initWithTitle:nil message:TGStr_Login_UnknownError() delegate:nil cancelButtonTitle:TGStr_Common_OK() otherButtonTitles:nil] show];
}

- (void)loadModelsWithCompletion:(void (^)(TGProfileStatisticsModels *container, NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[TGProfileService statisticsForChat:self.chatId
								 isDark:NO
							 completion:^(TDChatStatistics *stats, TDError *error) {
								 BOOL known = stats.kind == TDChatStatisticsKindChatStatisticsChannel
									 || stats.kind == TDChatStatisticsKindChatStatisticsSupergroup;
								 if (!stats || !known) {
									 [weakSelf finishLoadWithStatistics:nil
														   names:nil
														   error:error.message.length ? error.message : TGStr_Stats_LoadFailed()];
									 completion([weakSelf statisticsContainer], nil);
									 return;
								 }
								 [weakSelf loadPeopleNamesForStatistics:stats completion:completion];
							 }];

	[TGPremiumService chatBoostStatusWithChatId:self.chatId completion:^(TDChatBoostStatus *status, TDError *error) {
		if (error || !status) {
			[weakSelf showLoadError];
			return;
		}
		weakSelf.boostStatus = status;
		[weakSelf refreshListModels];
	}];
	[TGProfileService boostsForChat:self.chatId
					   onlyGiftCodes:NO
							  offset:@""
							   limit:20
						  completion:^(NSArray *boosts, NSString *nextOffset, NSInteger totalCount, TDError *error) {
		if (error) {
			[weakSelf showLoadError];
			return;
		}
		weakSelf.boosters = [boosts isKindOfClass:[NSArray class]] ? boosts : @[];
		[weakSelf refreshListModels];
	}];
}

- (void)loadPeopleNamesForStatistics:(TDChatStatistics *)stats completion:(void (^)(TGProfileStatisticsModels *container, NSError *error))completion {
	NSArray<NSNumber *> *userIds = TGStatsUserIds(stats);
	if (!userIds.count) {
		[self finishLoadWithStatistics:stats names:@{} error:nil];
		completion([self statisticsContainer], nil);
		return;
	}
	__weak typeof(self) weakSelf = self;
	NSMutableDictionary<NSNumber *, NSString *> *names = [NSMutableDictionary dictionary];
	__block NSInteger pending = (NSInteger)userIds.count;
	__block BOOL failed = NO;
	for (NSNumber *userId in userIds) {
		[TGProfileService userInfo:userId.longLongValue completion:^(TDUser *user, TDError *error) {
			if (failed)
				return;
			if (error || !user) {
				failed = YES;
				[weakSelf finishLoadWithStatistics:nil
											 names:nil
											 error:error.message.length ? error.message : TGStr_Stats_LoadFailed()];
				completion([weakSelf statisticsContainer], nil);
				return;
			}
			names[userId] = TGUserDisplayName(user.rawJSON);
			pending--;
			if (pending)
				return;
			[weakSelf finishLoadWithStatistics:stats names:names error:nil];
			completion([weakSelf statisticsContainer], nil);
		}];
	}
}

- (void)finishLoadWithStatistics:(TDChatStatistics *)stats
						   names:(NSDictionary<NSNumber *, NSString *> *)names
						   error:(NSString *)error {
	self.loaded = YES;
	if (stats) {
		self.loadError = nil;
		self.statistics = stats;
		self.peopleNames = names;
	} else {
		self.statistics = nil;
		self.peopleNames = nil;
		self.loadError = error;
	}
	[self loadGraphs];
	[self refreshListModels];
}

#pragma mark - graphs

- (TDChatStatisticsChannel *)channelStatistics {
	if (self.statistics.kind != TDChatStatisticsKindChatStatisticsChannel)
		return nil;
	return (TDChatStatisticsChannel *)self.statistics;
}

- (TDChatStatisticsSupergroup *)supergroupStatistics {
	if (self.statistics.kind != TDChatStatisticsKindChatStatisticsSupergroup)
		return nil;
	return (TDChatStatisticsSupergroup *)self.statistics;
}

- (NSArray *)graphDescriptors {
	NSMutableArray *graphs = [NSMutableArray array];
	TDChatStatisticsChannel *channel = [self channelStatistics];
	TDChatStatisticsSupergroup *supergroup = [self supergroupStatistics];
	if (channel) {
		TGChannelsAddGraph(graphs, @"member_count_graph", TGStr_Stats_Growth(), channel.memberCountGraph);
		TGChannelsAddGraph(graphs, @"join_graph", TGStr_Stats_Followers(), channel.joinGraph);
		TGChannelsAddGraph(graphs, @"mute_graph", TGStr_Stats_Notifications(), channel.muteGraph);
		TGChannelsAddGraph(graphs, @"view_count_by_hour_graph", TGStr_Stats_ViewsByHour(), channel.viewCountByHourGraph);
		TGChannelsAddGraph(graphs, @"view_count_by_source_graph", TGStr_Stats_ViewsBySource(), channel.viewCountBySourceGraph);
		TGChannelsAddGraph(graphs, @"join_by_source_graph", TGStr_Stats_NewFollowersBySource(), channel.joinBySourceGraph);
		TGChannelsAddGraph(graphs, @"language_graph", TGStr_Stats_Languages(), channel.languageGraph);
		TGChannelsAddGraph(graphs, @"message_interaction_graph", TGStr_Stats_Interactions(), channel.messageInteractionGraph);
		TGChannelsAddGraph(graphs, @"message_reaction_graph", TGStr_Stats_Reactions(), channel.messageReactionGraph);
		TGChannelsAddGraph(graphs, @"story_interaction_graph", TGStr_Stats_StoryInteractions(), channel.storyInteractionGraph);
		TGChannelsAddGraph(graphs, @"story_reaction_graph", TGStr_Stats_StoryReactions(), channel.storyReactionGraph);
		TGChannelsAddGraph(graphs, @"instant_view_interaction_graph", TGStr_Stats_InstantViewInteractions(), channel.instantViewInteractionGraph);
	} else if (supergroup) {
		TGChannelsAddGraph(graphs, @"member_count_graph", TGStr_Stats_Growth(), supergroup.memberCountGraph);
		TGChannelsAddGraph(graphs, @"join_graph", TGStr_Stats_NewMembers(), supergroup.joinGraph);
		TGChannelsAddGraph(graphs, @"join_by_source_graph", TGStr_Stats_NewMembersBySource(), supergroup.joinBySourceGraph);
		TGChannelsAddGraph(graphs, @"language_graph", TGStr_Stats_Languages(), supergroup.languageGraph);
		TGChannelsAddGraph(graphs, @"message_content_graph", TGStr_Stats_Messages(), supergroup.messageContentGraph);
		TGChannelsAddGraph(graphs, @"action_graph", TGStr_Stats_Actions(), supergroup.actionGraph);
		TGChannelsAddGraph(graphs, @"day_graph", TGStr_Stats_TimeOfDay(), supergroup.dayGraph);
		TGChannelsAddGraph(graphs, @"week_graph", TGStr_Stats_DayOfWeek(), supergroup.weekGraph);
	}
	return graphs;
}

- (void)loadGraphs {
	self.extraGraphs = [NSMutableArray array];
	NSArray *graphs = [self graphDescriptors];
	for (NSInteger i = 0; i < (NSInteger)graphs.count; i++)
		[self resolveGraph:graphs[(NSUInteger)i] isPrimary:(i == 0)];
}

- (void)resolveGraph:(NSDictionary *)descriptor isPrimary:(BOOL)isPrimary {
	NSString *title = TGProfileText(descriptor[@"title"]);
	TDStatisticalGraph *graph = descriptor[@"graph"];
	NSString *error = TGProfileText(TGChannelsGraphError(graph));
	if (error) {
		[self applyGraphPoints:nil error:error title:title isPrimary:isPrimary];
		return;
	}
	NSString *json = TGProfileText(TGChannelsGraphJson(graph));
	if (json) {
		[self applyGraphPoints:[self pointsFromGraphJson:json] error:nil title:title isPrimary:isPrimary];
		return;
	}
	NSString *token = TGProfileText(TGChannelsGraphToken(graph));
	if (!token)
		return;
	__weak typeof(self) weakSelf = self;
	[TGProfileService statisticalGraphForChat:self.chatId
									 token:token
									  zoomAtX:0
								 completion:^(TDStatisticalGraph *loaded, TDError *error) {
									 NSString *loadedError = error ? TGProfileText(error.message) : TGProfileText(TGChannelsGraphError(loaded));
									 NSString *loadedJson = TGProfileText(TGChannelsGraphJson(loaded));
									 NSDictionary *points = loadedJson ? [weakSelf pointsFromGraphJson:loadedJson] : nil;
									 NSString *finalError = loadedError ?: (points ? nil : TGStr_Stats_Graph_LoadFailed());
									 [weakSelf applyGraphPoints:points error:finalError title:title isPrimary:isPrimary];
								 }];
}

- (void)applyGraphPoints:(NSDictionary *)resolved error:(NSString *)error title:(NSString *)title isPrimary:(BOOL)isPrimary {
	if (resolved) {
		if (isPrimary) {
			self.chartError = nil;
			self.chartPoints = resolved[@"points"];
			self.chartLeftDate = resolved[@"leftDate"];
			self.chartRightDate = resolved[@"rightDate"];
			[self refreshListModels];
			return;
		}
		[self.extraGraphs addObject:@{
			@"title" : title,
			@"points" : resolved[@"points"],
			@"leftDate" : resolved[@"leftDate"] ?: @"",
			@"rightDate" : resolved[@"rightDate"] ?: @"",
		}];
		[self refreshListModels];
		return;
	}
	if (isPrimary) {
		self.chartPoints = @[];
		self.chartError = TGStr_Stats_Graph_CouldNotLoad(error ?: TGStr_Stats_Graph_LoadFailed());
		[self refreshListModels];
		return;
	}
	[self.extraGraphs addObject:@{
		@"title" : title,
		@"error" : error ?: TGStr_Stats_Graph_LoadFailed(),
	}];
	[self refreshListModels];
}

- (NSDictionary *)pointsFromGraphJson:(NSString *)json {
	NSNumber *firstX = nil;
	NSNumber *lastX = nil;
	NSArray *points = TGChannelsPointsFromGraphJson(json, 30, &firstX, &lastX);
	if (!points)
		return nil;
	return @{
		@"points" : points,
		@"leftDate" : firstX ? [self dayTextFor:firstX] : @"",
		@"rightDate" : lastX ? [self dayTextFor:lastX] : @"",
	};
}

- (NSString *)dayTextFor:(id)milliseconds {
	if (![milliseconds isKindOfClass:[NSNumber class]])
		return @"";
	return [TGDateUtils stringForDayOfMonth:(int)([milliseconds doubleValue] / 1000.0)
								 dayOfMonth:NULL];
}

#pragma mark - derived

- (BOOL)loading {
	return !self.loaded;
}

- (BOOL)didFail {
	return self.loadError.length > 0;
}

- (BOOL)showEmpty {
	if (!self.loaded)
		return NO;
	if (self.loadError.length)
		return YES;
	return self.mode == 2 && self.statistics == nil;
}

#pragma mark - models

- (void)addValueRow:(NSMutableArray *)models section:(NSString *)section identifier:(NSString *)identifier title:(NSString *)title value:(TDStatisticalValue *)value {
	if (!value)
		return;
	[models addObject:[TGStatisticsRowModel valueWithIdentifier:identifier section:section title:title detail:TGStatsDetailText(value) error:NO]];
}

- (TGProfileStatisticsModels *)statisticsContainer {
	TGProfileStatisticsModels *container = [[TGProfileStatisticsModels alloc] init];
	container.models = [self statisticsModels];
	return container;
}

- (NSArray *)statisticsModels {
	if (!self.loaded)
		return @[];

	NSMutableArray *models = [NSMutableArray array];
	if (self.mode == 1)
		[self addPeopleModels:models];
	else if (self.mode == 2)
		[self addBoostModels:models];
	else
		[self addGrowthModels:models];
	return models;
}

- (void)addGrowthModels:(NSMutableArray *)models {
	if (self.chartPoints.count > 1) {
		[models addObject:[TGStatisticsRowModel chartWithIdentifier:@"chart" section:@""
			points:self.chartPoints left:self.chartLeftDate right:self.chartRightDate]];
	} else if (self.chartError.length) {
		[models addObject:[TGStatisticsRowModel valueWithIdentifier:@"chart_error" section:@""
			title:self.chartError detail:nil error:YES]];
	}

	TDChatStatisticsChannel *channel = [self channelStatistics];
	TDChatStatisticsSupergroup *supergroup = [self supergroupStatistics];
	NSString *overviewHeader = TGStr_Stats_MessageOverview();
	NSMutableArray *overview = [NSMutableArray array];
	if (channel) {
		[self addValueRow:overview section:overviewHeader identifier:@"overview_0" title:TGStr_Stats_Followers() value:channel.memberCount];
		[self addValueRow:overview section:overviewHeader identifier:@"overview_1" title:TGStr_Stats_MeanViews() value:channel.meanMessageViewCount];
		[self addValueRow:overview section:overviewHeader identifier:@"overview_2" title:TGStr_Stats_MeanShares() value:channel.meanMessageShareCount];
		[self addValueRow:overview section:overviewHeader identifier:@"overview_3" title:TGStr_Stats_MeanReactions() value:channel.meanMessageReactionCount];
		[self addValueRow:overview section:overviewHeader identifier:@"overview_4" title:TGStr_Stats_MeanStoryViews() value:channel.meanStoryViewCount];
		[self addValueRow:overview section:overviewHeader identifier:@"overview_5" title:TGStr_Stats_MeanStoryShares() value:channel.meanStoryShareCount];
		[self addValueRow:overview section:overviewHeader identifier:@"overview_6" title:TGStr_Stats_MeanStoryReactions() value:channel.meanStoryReactionCount];
		[overview addObject:[TGStatisticsRowModel valueWithIdentifier:[NSString stringWithFormat:@"overview_%lu", (unsigned long)overview.count]
			section:overviewHeader title:TGStr_Stats_Notifications() detail:TGStatsValueText(channel.enabledNotificationsPercentage) error:NO]];
	} else if (supergroup) {
		[self addValueRow:overview section:overviewHeader identifier:@"overview_0" title:TGStr_Stats_Members() value:supergroup.memberCount];
		[self addValueRow:overview section:overviewHeader identifier:@"overview_1" title:TGStr_Stats_Messages() value:supergroup.messageCount];
		[self addValueRow:overview section:overviewHeader identifier:@"overview_2" title:TGStr_Stats_ViewingMembers() value:supergroup.viewerCount];
		[self addValueRow:overview section:overviewHeader identifier:@"overview_3" title:TGStr_Stats_PostingMembers() value:supergroup.senderCount];
	}
	[models addObjectsFromArray:overview];

	for (NSInteger index = 0; index < (NSInteger)self.extraGraphs.count; index++) {
		NSDictionary *graph = self.extraGraphs[(NSUInteger)index];
		NSString *header = TGProfileText(graph[@"title"]);
		NSArray *points = [graph[@"points"] isKindOfClass:[NSArray class]] ? graph[@"points"] : nil;
		if (points.count) {
			[models addObject:[TGStatisticsRowModel chartWithIdentifier:[NSString stringWithFormat:@"graph_%ld", (long)index]
				section:header points:points left:TGProfileText(graph[@"leftDate"]) right:TGProfileText(graph[@"rightDate"])]];
		} else {
			[models addObject:[TGStatisticsRowModel valueWithIdentifier:[NSString stringWithFormat:@"graph_error_%ld", (long)index]
				section:header title:TGStr_Stats_Graph_CouldNotLoad(TGProfileText(graph[@"error"]) ?: @"") detail:nil error:YES]];
		}
	}

	if (channel.recentInteractions.count) {
		NSString *header = TGStr_Stats_RecentPostsTitle();
		for (NSInteger index = 0; index < (NSInteger)channel.recentInteractions.count; index++) {
			TDChatStatisticsInteractionInfo *info = channel.recentInteractions[(NSUInteger)index];
			long long storyId = TGStatsStoryId(info);
			long long messageId = TGStatsMessageId(info);
			NSString *title = storyId ? TGStr_Stats_RecentPostStory(storyId) : TGStr_Stats_RecentPostMessage(messageId);
			[models addObject:[TGStatisticsRowModel recentWithIdentifier:[NSString stringWithFormat:@"recent_%ld", (long)index]
				section:header title:title subtitle:[self recentInteractionSummaryFor:info] index:index]];
		}
	}
}

- (void)addPeopleModels:(NSMutableArray *)models {
	TDChatStatisticsSupergroup *supergroup = [self supergroupStatistics];
	if (supergroup.topSenders.count) {
		NSInteger largest = [self largestSenderCount];
		NSString *header = TGStr_Stats_GroupTopPostersTitle();
		for (NSInteger index = 0; index < (NSInteger)supergroup.topSenders.count; index++) {
			TDChatStatisticsMessageSenderInfo *info = supergroup.topSenders[(NSUInteger)index];
			int64_t userId = info.userId;
			NSString *name = self.peopleNames[@(userId)];
			NSInteger messages = info.sentMessageCount;
			NSInteger characters = info.averageCharacterCount;
			double fraction = (largest > 0 && messages > 0) ? (double)messages / (double)largest : 0;
			[models addObject:[TGStatisticsRowModel posterWithIdentifier:[NSString stringWithFormat:@"poster_%ld", (long)index]
				section:header name:name subtitle:characters > 0 ? TGStr_Stats_GroupTopPosterChars(characters) : nil
				count:messages > 0 ? [NSString stringWithFormat:@"%ld", (long)messages] : @""
				fraction:fraction userId:userId tappable:userId != 0]];
		}
	}
	if (supergroup.topAdministrators.count) {
		NSString *header = TGStr_Stats_GroupTopAdminsTitle();
		for (NSInteger index = 0; index < (NSInteger)supergroup.topAdministrators.count; index++) {
			TDChatStatisticsAdministratorActionsInfo *info = supergroup.topAdministrators[(NSUInteger)index];
			[models addObject:[TGStatisticsRowModel personWithIdentifier:[NSString stringWithFormat:@"admins_%ld", (long)index]
				section:header title:self.peopleNames[@(info.userId)] subtitle:[self administratorSummaryFor:info] userId:info.userId]];
		}
	}
	if (supergroup.topInviters.count) {
		NSString *header = TGStr_Stats_GroupTopInvitersTitle();
		for (NSInteger index = 0; index < (NSInteger)supergroup.topInviters.count; index++) {
			TDChatStatisticsInviterInfo *info = supergroup.topInviters[(NSUInteger)index];
			[models addObject:[TGStatisticsRowModel personWithIdentifier:[NSString stringWithFormat:@"inviters_%ld", (long)index]
				section:header title:self.peopleNames[@(info.userId)] subtitle:[self inviterSummaryFor:info] userId:info.userId]];
		}
	}
}

- (void)addBoostModels:(NSMutableArray *)models {
	NSArray *summary = [self boostSummaryRows];
	for (NSInteger index = 0; index < (NSInteger)summary.count; index++) {
		NSArray *pair = summary[(NSUInteger)index];
		[models addObject:[TGStatisticsRowModel valueWithIdentifier:[NSString stringWithFormat:@"boost_status_%ld", (long)index]
			section:@"" title:pair[0] detail:pair.count > 1 ? pair[1] : nil error:NO]];
	}
	if (self.boosters.count) {
		NSString *header = TGStr_Stats_BoostedBy();
		for (NSInteger index = 0; index < (NSInteger)self.boosters.count; index++) {
			NSDictionary *entry = [self boostEntryAtIndex:index];
			NSString *title = [self boosterTitleForEntry:entry];
			NSInteger count = [entry[@"count"] isKindOfClass:[NSNumber class]] ? [entry[@"count"] integerValue] : 0;
			[models addObject:[TGStatisticsRowModel valueWithIdentifier:[NSString stringWithFormat:@"booster_%ld", (long)index]
				section:header title:title detail:count > 1 ? [NSString stringWithFormat:@"%ld", (long)count] : nil error:NO]];
		}
	}
}

- (NSDictionary *)boostEntryAtIndex:(NSInteger)index {
	id raw = index < (NSInteger)self.boosters.count ? self.boosters[(NSUInteger)index] : nil;
	return [raw isKindOfClass:[NSDictionary class]] ? raw : @{};
}

- (NSString *)boosterTitleForEntry:(NSDictionary *)entry {
	BOOL unclaimed = [entry[@"is_unclaimed"] isKindOfClass:[NSNumber class]] && [entry[@"is_unclaimed"] boolValue];
	NSString *name = nil;
	if (!unclaimed) {
		name = TGProfileText(entry[@"name"]);
		if (!name) {
			int64_t userId = TGProfileInt64(entry[@"user_id"]);
			name = userId ? TGProfileText([TGContactsService nameForUserId:userId]) : nil;
		}
	}
	NSString *source = TGProfileText(entry[@"source"]);
	if (unclaimed)
		return TGStr_Stats_Boosts_Unclaimed();
	if (name)
		return name;
	return [source isEqualToString:@"giveaway"] ? TGStr_Message_Giveaway() : TGStr_Stats_Boosts_Unclaimed();
}

- (void)refreshListModels {
	self.list.models = [self statisticsModels];
	[self refreshScreen];
}

#pragma mark - selection

- (void)selectModel:(TGStatisticsRowModel *)model {
	if (model.isRecent) {
		[self openRecentInteractionAtRow:model.rowIndex];
		return;
	}
	if (model.userId)
		[self openProfileForUserId:model.userId name:model.title];
}

#pragma mark - text

- (NSString *)administratorSummaryFor:(TDChatStatisticsAdministratorActionsInfo *)info {
	NSMutableArray *parts = [NSMutableArray array];
	NSInteger deletions = info.deletedMessageCount;
	NSInteger bans = info.bannedUserCount;
	NSInteger restrictions = info.restrictedUserCount;
	if (deletions > 0)
		[parts addObject:TGStr_Stats_GroupTopAdminDeletions(deletions)];
	if (bans > 0)
		[parts addObject:TGStr_Stats_GroupTopAdminBans(bans)];
	if (restrictions > 0)
		[parts addObject:TGStr_Stats_GroupTopAdminRestrictions(restrictions)];
	return parts.count ? [parts componentsJoinedByString:@", "] : nil;
}

- (NSString *)inviterSummaryFor:(TDChatStatisticsInviterInfo *)info {
	NSInteger invites = info.addedMemberCount;
	return invites > 0 ? TGStr_Stats_GroupTopInviterInvites(invites) : nil;
}

- (NSArray *)boostSummaryRows {
	TDChatBoostStatus *status = self.boostStatus;
	if (!status)
		return @[];
	NSMutableArray *rows = [NSMutableArray array];
	NSInteger level = status.level;
	NSInteger count = status.boostCount;
	NSInteger next = status.nextLevelBoostCount;
	[rows addObject:@[ TGStr_Stats_Boosts_Level(), [NSString stringWithFormat:@"%ld", (long)level] ]];
	[rows addObject:@[ TGStr_Stats_Boosts_ExistingBoosts(), [NSString stringWithFormat:@"%ld", (long)count] ]];
	if (next > count)
		[rows addObject:@[ TGStr_Stats_Boosts_BoostsToLevelUp(), TGStr_Stats_Boosts_MoreToNextLevel((long)(next - count)) ]];
	return rows;
}

- (NSInteger)largestSenderCount {
	NSInteger largest = 0;
	for (TDChatStatisticsMessageSenderInfo *info in [self supergroupStatistics].topSenders) {
		if (info.sentMessageCount > largest)
			largest = info.sentMessageCount;
	}
	return largest;
}

- (NSString *)recentInteractionSummaryFor:(TDChatStatisticsInteractionInfo *)info {
	NSMutableArray *parts = [NSMutableArray array];
	NSInteger views = info.viewCount;
	NSInteger shares = info.forwardCount;
	NSInteger reactions = info.reactionCount;
	if (views > 0)
		[parts addObject:TGStr_Stats_RecentPostViews(views)];
	if (shares > 0)
		[parts addObject:TGStr_Stats_RecentPostShares(shares)];
	if (reactions > 0)
		[parts addObject:TGStr_Stats_RecentPostReactions(reactions)];
	return parts.count ? [parts componentsJoinedByString:@", "] : nil;
}

#pragma mark - navigation

- (void)openRecentInteractionAtRow:(NSInteger)row {
	NSArray<TDChatStatisticsInteractionInfo *> *interactions = [self channelStatistics].recentInteractions;
	if (row < 0 || row >= (NSInteger)interactions.count)
		return;
	TDChatStatisticsInteractionInfo *info = interactions[(NSUInteger)row];
	UINavigationController *navigation = self.navigationController;
	if (!navigation)
		return;
	long long storyId = TGStatsStoryId(info);
	if (storyId) {
		TGStoryStatisticsViewController *stats = [[TGStoryStatisticsViewController alloc] init];
		stats.chatId = self.chatId;
		stats.storyId = (NSInteger)storyId;
		[navigation pushViewController:stats animated:YES];
		return;
	}
	long long messageId = TGStatsMessageId(info);
	if (!messageId)
		return;
	TGMessageStatisticsViewController *stats = [[TGMessageStatisticsViewController alloc] init];
	stats.chatId = self.chatId;
	stats.messageId = messageId;
	[navigation pushViewController:stats animated:YES];
}

- (void)openProfileForUserId:(int64_t)userId name:(NSString *)name {
	UINavigationController *navigation = self.navigationController;
	if (!navigation)
		return;
	[TGContactsService privateChatWithUser:userId completion:^(int64_t chatId, TDError *error) {
		[TGProfileViewController showProfileForChatId:chatId
											   userId:userId
												title:name
										 inNavigation:navigation];
	}];
}

@end
