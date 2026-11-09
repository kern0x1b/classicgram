#import "TDError.h"
#import "TDLib.h"
#import "TGChannelsDerivation.h"
#import "TGProfileStatisticsController.h"
#import "TGProfileStatisticsScreen.h"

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
#import "TGTableChartData.h"
#import "TGTableRankedBarData.h"
#import "TGTableRow.h"
#import "TGTableSection.h"
#import "TGTheme.h"
#import "TGUserDisplayName.h"
#import "TGAlertView.h"

static const NSInteger kStatsChartRowHeight = 128;
static const NSInteger kStatsPosterRowHeight = 49;

static NSDictionary *TGStatsEntry(NSArray *list, NSInteger index) {
	id raw = index < (NSInteger)list.count ? list[(NSUInteger)index] : nil;
	return [raw isKindOfClass:[NSDictionary class]] ? raw : @{};
}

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

static void TGStatsAddValueRow(NSMutableArray<TGTableRow *> *rows, NSString *title, TDStatisticalValue *value) {
	if (!value)
		return;
	NSString *valueText = TGStatsValueText(value.value);
	NSString *growth = TGStatsGrowthText(value.growthRatePercentage);
	NSString *detail = growth ? [NSString stringWithFormat:@"%@  %@", valueText, growth] : valueText;
	[rows addObject:[TGTableRow valueRowWithIdentifier:[NSString stringWithFormat:@"overview_%lu", (unsigned long)rows.count]
												  title:title
												 detail:detail
											   copyable:NO]];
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

@interface TGProfileStatisticsController () <TGProfileStatisticsScreenSource>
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

@implementation TGProfileStatisticsController

- (instancetype)init {
	self = [super init];
	if (self) {
		_boosters = @[];
		_chartPoints = @[];
		_extraGraphs = [NSMutableArray array];
	}
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	[self reload];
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
	[self refreshScreen];
}

#pragma mark - loading

- (void)showLoadError {
	[[[TGAlertView alloc] initWithTitle:nil message:TGStr_Login_UnknownError() delegate:nil cancelButtonTitle:TGStr_Common_OK() otherButtonTitles:nil] show];
}

- (void)reload {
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
									 return;
								 }
								 [weakSelf loadPeopleNamesForStatistics:stats];
							 }];

	[TGPremiumService chatBoostStatusWithChatId:self.chatId completion:^(TDChatBoostStatus *status, TDError *error) {
		if (error || !status) {
			[weakSelf showLoadError];
			return;
		}
		weakSelf.boostStatus = status;
		[weakSelf refreshScreen];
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
							  [weakSelf refreshScreen];
						  }];
}

- (void)loadPeopleNamesForStatistics:(TDChatStatistics *)stats {
	NSArray<NSNumber *> *userIds = TGStatsUserIds(stats);
	if (!userIds.count) {
		[self finishLoadWithStatistics:stats names:@{} error:nil];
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
				return;
			}
			names[userId] = TGUserDisplayName(user.rawJSON);
			pending--;
			if (pending)
				return;
			[weakSelf finishLoadWithStatistics:stats names:names error:nil];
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
	[self refreshScreen];
}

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
	NSString *title = TGProfileText(descriptor[@"title"]) ?: @"";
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
			[self refreshScreen];
			return;
		}
		[self.extraGraphs addObject:@{
			@"title" : title,
			@"points" : resolved[@"points"],
			@"leftDate" : resolved[@"leftDate"] ?: @"",
			@"rightDate" : resolved[@"rightDate"] ?: @"",
		}];
		[self refreshScreen];
		return;
	}
	if (isPrimary) {
		self.chartPoints = @[];
		self.chartError = TGStr_Stats_Graph_CouldNotLoad(error ?: TGStr_Stats_Graph_LoadFailed());
		[self refreshScreen];
		return;
	}
	[self.extraGraphs addObject:@{
		@"title" : title,
		@"error" : error ?: TGStr_Stats_Graph_LoadFailed(),
	}];
	[self refreshScreen];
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

#pragma mark - sections

- (NSArray *)statisticsSections {
	if (!self.loaded) {
		TGTableSection *loading = [TGTableSection sectionWithIdentifier:@"loading" header:nil footer:nil];
		loading.loading = YES;
		loading.loadingFooter = TGStr_Channel_NotificationLoading();
		return @[ loading ];
	}

	NSMutableArray *sections = [NSMutableArray array];
	if (self.mode == 1)
		[self addPeopleSections:sections];
	else if (self.mode == 2)
		[self addBoostSections:sections];
	else
		[self addGrowthSections:sections];

	NSInteger rows = 0;
	for (TGTableSection *section in sections)
		rows += (NSInteger)section.rows.count;
	if (!rows) {
		TGTableSection *empty = [TGTableSection sectionWithIdentifier:@"empty" header:nil footer:nil];
		if (self.loadError.length) {
			empty.loadFailed = YES;
			empty.loadFailedFooter = self.loadError;
		} else if (self.mode == 2) {
			empty.emptyFooter = TGStr_Stats_Boosts_NoBoostersYet();
		}
		[sections addObject:empty];
	}
	return sections;
}

- (void)addGrowthSections:(NSMutableArray *)sections {
	if (self.chartPoints.count > 1) {
		TGTableSection *chart = [TGTableSection sectionWithIdentifier:@"chart" header:nil footer:nil];
		[chart addRow:[TGTableRow componentRowWithIdentifier:@"chart_row" height:kStatsChartRowHeight
														data:[TGTableChartData dataWithPoints:self.chartPoints
																					 leftDate:self.chartLeftDate
																					rightDate:self.chartRightDate]]];
		[sections addObject:chart];
	} else if (self.chartError.length) {
		TGTableSection *chart = [TGTableSection sectionWithIdentifier:@"chart" header:nil footer:nil];
		[chart addRow:[[TGTableRow valueRowWithIdentifier:@"chart_error" title:self.chartError detail:nil copyable:NO]
			withTitleTone:TGTableRowToneMuted]];
		[sections addObject:chart];
	}

	TDChatStatisticsChannel *channel = [self channelStatistics];
	TDChatStatisticsSupergroup *supergroup = [self supergroupStatistics];
	NSMutableArray<TGTableRow *> *overviewRows = [NSMutableArray array];
	if (channel) {
		TGStatsAddValueRow(overviewRows, TGStr_Stats_Followers(), channel.memberCount);
		TGStatsAddValueRow(overviewRows, TGStr_Stats_MeanViews(), channel.meanMessageViewCount);
		TGStatsAddValueRow(overviewRows, TGStr_Stats_MeanShares(), channel.meanMessageShareCount);
		TGStatsAddValueRow(overviewRows, TGStr_Stats_MeanReactions(), channel.meanMessageReactionCount);
		TGStatsAddValueRow(overviewRows, TGStr_Stats_MeanStoryViews(), channel.meanStoryViewCount);
		TGStatsAddValueRow(overviewRows, TGStr_Stats_MeanStoryShares(), channel.meanStoryShareCount);
		TGStatsAddValueRow(overviewRows, TGStr_Stats_MeanStoryReactions(), channel.meanStoryReactionCount);
		[overviewRows addObject:[TGTableRow valueRowWithIdentifier:[NSString stringWithFormat:@"overview_%lu", (unsigned long)overviewRows.count]
															  title:TGStr_Stats_Notifications()
															 detail:TGStatsValueText(channel.enabledNotificationsPercentage)
														   copyable:NO]];
	} else if (supergroup) {
		TGStatsAddValueRow(overviewRows, TGStr_Stats_Members(), supergroup.memberCount);
		TGStatsAddValueRow(overviewRows, TGStr_Stats_Messages(), supergroup.messageCount);
		TGStatsAddValueRow(overviewRows, TGStr_Stats_ViewingMembers(), supergroup.viewerCount);
		TGStatsAddValueRow(overviewRows, TGStr_Stats_PostingMembers(), supergroup.senderCount);
	}
	if (overviewRows.count) {
		TGTableSection *overview = [TGTableSection sectionWithIdentifier:@"overview"
																  header:TGStr_Stats_MessageOverview()
																  footer:nil];
		for (TGTableRow *row in overviewRows)
			[overview addRow:row];
		[sections addObject:overview];
	}

	for (NSInteger index = 0; index < (NSInteger)self.extraGraphs.count; index++) {
		NSDictionary *graph = self.extraGraphs[(NSUInteger)index];
		TGTableSection *section = [TGTableSection sectionWithIdentifier:[NSString stringWithFormat:@"graph_%ld", (long)index]
																 header:TGProfileText(graph[@"title"])
																 footer:nil];
		NSArray *points = [graph[@"points"] isKindOfClass:[NSArray class]] ? graph[@"points"] : nil;
		if (points.count) {
			[section addRow:[TGTableRow componentRowWithIdentifier:[NSString stringWithFormat:@"graph_row_%ld", (long)index]
															height:kStatsChartRowHeight
															  data:[TGTableChartData dataWithPoints:points
																						   leftDate:TGProfileText(graph[@"leftDate"])
																						  rightDate:TGProfileText(graph[@"rightDate"])]]];
		} else {
			[section addRow:[[TGTableRow valueRowWithIdentifier:[NSString stringWithFormat:@"graph_error_%ld", (long)index]
														  title:TGStr_Stats_Graph_CouldNotLoad(TGProfileText(graph[@"error"]) ?: @"")
														 detail:nil
													   copyable:NO] withTitleTone:TGTableRowToneMuted]];
		}
		[sections addObject:section];
	}

	if (channel.recentInteractions.count) {
		__weak typeof(self) weakSelf = self;
		TGTableSection *recent = [TGTableSection sectionWithIdentifier:@"recent" header:TGStr_Stats_RecentPostsTitle() footer:nil];
		for (NSInteger index = 0; index < (NSInteger)channel.recentInteractions.count; index++) {
			TDChatStatisticsInteractionInfo *info = channel.recentInteractions[(NSUInteger)index];
			long long storyId = TGStatsStoryId(info);
			long long messageId = TGStatsMessageId(info);
			NSString *title = storyId ? TGStr_Stats_RecentPostStory(storyId) : TGStr_Stats_RecentPostMessage(messageId);
			TGTableRow *row = [TGTableRow subtitleRowWithIdentifier:[NSString stringWithFormat:@"recent_%ld", (long)index]
															  title:title
														   subtitle:[self recentInteractionSummaryFor:info]
															 action:^{ [weakSelf openRecentInteractionAtRow:index]; }];
			row.disclosed = YES;
			[recent addRow:row];
		}
		[sections addObject:recent];
	}
}

- (void)addPeopleSections:(NSMutableArray *)sections {
	__weak typeof(self) weakSelf = self;
	TDChatStatisticsSupergroup *supergroup = [self supergroupStatistics];
	if (supergroup.topSenders.count) {
		NSInteger largest = [self largestSenderCount];
		TGTableSection *posters = [TGTableSection sectionWithIdentifier:@"posters"
																 header:TGStr_Stats_GroupTopPostersTitle()
																 footer:nil];
		for (NSInteger index = 0; index < (NSInteger)supergroup.topSenders.count; index++) {
			TDChatStatisticsMessageSenderInfo *info = supergroup.topSenders[(NSUInteger)index];
			int64_t userId = info.userId;
			NSString *name = self.peopleNames[@(userId)];
			NSInteger messages = info.sentMessageCount;
			NSInteger characters = info.averageCharacterCount;
			double fraction = (largest > 0 && messages > 0) ? (double)messages / (double)largest : 0;
			TGTableRankedBarData *data = [TGTableRankedBarData dataWithName:name
																   subtitle:characters > 0 ? TGStr_Stats_GroupTopPosterChars(characters) : nil
																	  count:messages > 0 ? [NSString stringWithFormat:@"%ld", (long)messages] : @""
																   fraction:fraction
																	 userId:userId];
			TGTableRow *row = [TGTableRow componentRowWithIdentifier:[NSString stringWithFormat:@"poster_%ld", (long)index]
															  height:kStatsPosterRowHeight
																data:data];
			if (userId)
				row = [row tappedWith:^{ [weakSelf openProfileForUserId:userId name:name]; }];
			[posters addRow:row];
		}
		[sections addObject:posters];
	}
	if (supergroup.topAdministrators.count) {
		TGTableSection *admins = [TGTableSection sectionWithIdentifier:@"admins"
																header:TGStr_Stats_GroupTopAdminsTitle()
																footer:nil];
		for (NSInteger index = 0; index < (NSInteger)supergroup.topAdministrators.count; index++) {
			TDChatStatisticsAdministratorActionsInfo *info = supergroup.topAdministrators[(NSUInteger)index];
			[admins addRow:[self personRowWithIdentifier:[NSString stringWithFormat:@"admins_%ld", (long)index]
												  userId:info.userId
												subtitle:[self administratorSummaryFor:info]]];
		}
		[sections addObject:admins];
	}
	if (supergroup.topInviters.count) {
		TGTableSection *inviters = [TGTableSection sectionWithIdentifier:@"inviters"
																  header:TGStr_Stats_GroupTopInvitersTitle()
																  footer:nil];
		for (NSInteger index = 0; index < (NSInteger)supergroup.topInviters.count; index++) {
			TDChatStatisticsInviterInfo *info = supergroup.topInviters[(NSUInteger)index];
			[inviters addRow:[self personRowWithIdentifier:[NSString stringWithFormat:@"inviters_%ld", (long)index]
													userId:info.userId
												  subtitle:[self inviterSummaryFor:info]]];
		}
		[sections addObject:inviters];
	}
}

- (TGTableRow *)personRowWithIdentifier:(NSString *)identifier userId:(int64_t)userId subtitle:(NSString *)subtitle {
	__weak typeof(self) weakSelf = self;
	NSString *name = self.peopleNames[@(userId)];
	dispatch_block_t action = userId ? ^{ [weakSelf openProfileForUserId:userId name:name]; } : nil;
	return [TGTableRow subtitleRowWithIdentifier:identifier title:name subtitle:subtitle action:action];
}

- (void)addBoostSections:(NSMutableArray *)sections {
	NSArray *summary = [self boostSummaryRows];
	if (summary.count) {
		TGTableSection *status = [TGTableSection sectionWithIdentifier:@"boost_status" header:nil footer:nil];
		for (NSInteger index = 0; index < (NSInteger)summary.count; index++) {
			NSArray *pair = summary[(NSUInteger)index];
			[status addRow:[TGTableRow valueRowWithIdentifier:[NSString stringWithFormat:@"boost_status_%ld", (long)index]
														title:pair[0]
													   detail:pair.count > 1 ? pair[1] : nil
													 copyable:NO]];
		}
		[sections addObject:status];
	}
	if (self.boosters.count) {
		TGTableSection *boosters = [TGTableSection sectionWithIdentifier:@"boosters" header:TGStr_Stats_BoostedBy() footer:nil];
		for (NSInteger index = 0; index < (NSInteger)self.boosters.count; index++) {
			NSDictionary *entry = TGStatsEntry(self.boosters, index);
			BOOL unclaimed = [entry[@"is_unclaimed"] isKindOfClass:[NSNumber class]] && [entry[@"is_unclaimed"] boolValue];
			NSString *name = nil;
			if (!unclaimed) {
				name = TGProfileText(entry[@"name"]);
				if (!name) {
					int64_t userId = TGProfileInt64(entry[@"user_id"]);
					name = userId ? TGProfileText([[TGClient shared] nameForUserId:userId]) : nil;
				}
			}
			NSString *source = TGProfileText(entry[@"source"]);
			NSString *title = unclaimed
				? TGStr_Stats_Boosts_Unclaimed()
				: (name ?: ([source isEqualToString:@"giveaway"] ? TGStr_Message_Giveaway() : TGStr_Stats_Boosts_Unclaimed()));
			NSInteger count = [entry[@"count"] isKindOfClass:[NSNumber class]] ? [entry[@"count"] integerValue] : 0;
			[boosters addRow:[TGTableRow valueRowWithIdentifier:[NSString stringWithFormat:@"booster_%ld", (long)index]
														  title:title
														 detail:count > 1 ? [NSString stringWithFormat:@"%ld", (long)count] : nil
													   copyable:NO]];
		}
		[sections addObject:boosters];
	}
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
