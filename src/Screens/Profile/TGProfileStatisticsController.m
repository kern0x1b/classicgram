#import "TDError.h"
#import "TGProfileStatisticsController.h"
#import "TGProfileStatisticsScreen.h"

#import "TGClient.h"
#import "TGClient+Channels.h"
#import "TGClient+ChatState.h"
#import "TGClient+Contacts.h"
#import "TGDateUtils.h"
#import "TGFlattenChannels.h"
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

static const NSInteger kStatsChartRowHeight = 128;
static const NSInteger kStatsPosterRowHeight = 49;

static NSDictionary *TGStatsEntry(NSArray *list, NSInteger index) {
	id raw = index < (NSInteger)list.count ? list[(NSUInteger)index] : nil;
	return [raw isKindOfClass:[NSDictionary class]] ? raw : @{};
}

@interface TGProfileStatisticsController () <TGProfileStatisticsScreenSource>
@property (nonatomic, strong) NSArray *values;
@property (nonatomic, strong) NSArray *topSenders;
@property (nonatomic, strong) NSArray *topAdmins;
@property (nonatomic, strong) NSArray *topInviters;
@property (nonatomic, strong) NSArray *graphs;
@property (nonatomic, strong) NSArray *recentInteractions;
@property (nonatomic, strong) NSArray *boosters;
@property (nonatomic, strong) NSDictionary *boostStatus;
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
	__block __weak TGProfileStatisticsController *source = nil;
	self = [super initWithBuilder:^{ return TGProfileStatisticsScreenBuild(source); } style:TGProfileStatisticsScreenStyle()];
	if (self) {
		source = self;
		_values = @[];
		_topSenders = @[];
		_topAdmins = @[];
		_topInviters = @[];
		_graphs = @[];
		_recentInteractions = @[];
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
	[[[UIAlertView alloc] initWithTitle:nil message:TGStr_Login_UnknownError() delegate:nil cancelButtonTitle:TGStr_Common_OK() otherButtonTitles:nil] show];
}

- (void)reload {
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] statisticsForChat:self.chatId
								  isDark:NO
							  completion:^(NSDictionary *stats, TDError *error) {
								  weakSelf.loaded = YES;
								  if ([stats isKindOfClass:[NSDictionary class]]) {
									  weakSelf.loadError = nil;
									  id values = stats[@"values"];
									  id senders = stats[@"top_senders"];
									  id graphs = stats[@"graphs"];
									  weakSelf.values = [values isKindOfClass:[NSArray class]] ? values : @[];
									  weakSelf.topSenders = [senders isKindOfClass:[NSArray class]] ? senders : @[];
									  weakSelf.graphs = [graphs isKindOfClass:[NSArray class]] ? graphs : @[];
									  id admins = stats[@"top_administrators"];
									  id inviters = stats[@"top_inviters"];
									  weakSelf.topAdmins = [admins isKindOfClass:[NSArray class]] ? admins : @[];
									  weakSelf.topInviters = [inviters isKindOfClass:[NSArray class]] ? inviters : @[];
									  id recentInteractions = stats[@"recent_interactions"];
									  weakSelf.recentInteractions = [recentInteractions isKindOfClass:[NSArray class]] ? recentInteractions : @[];
								  } else {
									  weakSelf.loadError = error.message.length ? error.message : TGStr_Stats_LoadFailed();
								  }
								  [weakSelf loadGraphs];
								  [weakSelf refreshScreen];
							  }];

	[[TGClient shared] boostStatusForChat:self.chatId completion:^(NSDictionary *status, TDError *error) {
		if (error) {
		[weakSelf showLoadError];
		return;
	}
	if ([status isKindOfClass:[NSDictionary class]])
			weakSelf.boostStatus = status;
		[weakSelf refreshScreen];
	}];
	[[TGClient shared] boostsForChat:self.chatId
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

- (void)loadGraphs {
	self.extraGraphs = [NSMutableArray array];
	NSArray *graphs = self.graphs;
	for (NSInteger i = 0; i < (NSInteger)graphs.count; i++) {
		id entry = graphs[(NSUInteger)i];
		if ([entry isKindOfClass:[NSDictionary class]])
			[self resolveGraph:entry isPrimary:(i == 0)];
	}
}

- (void)resolveGraph:(NSDictionary *)graph isPrimary:(BOOL)isPrimary {
	NSString *title = TGProfileText(graph[@"title"]) ?: @"";
	NSString *error = TGProfileText(graph[@"error"]);
	if (error) {
		[self applyGraphPoints:nil error:error title:title isPrimary:isPrimary];
		return;
	}
	NSString *json = TGProfileText(graph[@"json"]);
	if (json) {
		[self applyGraphPoints:[self pointsFromGraphJson:json] error:nil title:title isPrimary:isPrimary];
		return;
	}
	NSString *token = TGProfileText(graph[@"token"]);
	if (!token)
		return;
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] statisticalGraphForChat:self.chatId
										 token:token
									   zoomAtX:0
									completion:^(NSDictionary *loaded, TDError *error) {
										NSString *loadedError = error ? TGProfileText(error.message) : ([loaded isKindOfClass:[NSDictionary class]] ? TGProfileText(loaded[@"error"]) : nil);
										NSString *loadedJson = [loaded isKindOfClass:[NSDictionary class]] ? TGProfileText(loaded[@"json"]) : nil;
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
	NSDictionary *resolved = TGChPointsFromGraphJson(json, 30);
	if (!resolved)
		return nil;
	NSNumber *firstX = [resolved[@"firstX"] isKindOfClass:[NSNumber class]] ? resolved[@"firstX"] : nil;
	NSNumber *lastX = [resolved[@"lastX"] isKindOfClass:[NSNumber class]] ? resolved[@"lastX"] : nil;
	return @{
		@"points" : resolved[@"points"],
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

	TGTableSection *overview = [TGTableSection sectionWithIdentifier:@"overview"
															  header:self.values.count ? TGStr_Stats_MessageOverview() : nil
															  footer:nil];
	for (NSInteger index = 0; index < (NSInteger)self.values.count; index++) {
		NSDictionary *entry = TGStatsEntry(self.values, index);
		NSString *title = TGProfileText(entry[@"title"]) ?: (TGProfileText(entry[@"key"]) ?: @"");
		NSString *growth = [self growthTextFor:entry];
		NSString *detail = growth ? [NSString stringWithFormat:@"%@  %@", [self valueTextFor:entry], growth] : [self valueTextFor:entry];
		[overview addRow:[TGTableRow valueRowWithIdentifier:[NSString stringWithFormat:@"overview_%ld", (long)index]
													  title:title
													 detail:detail
												   copyable:NO]];
	}
	if (overview.rows.count)
		[sections addObject:overview];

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

	if (self.channelChat && self.recentInteractions.count) {
		__weak typeof(self) weakSelf = self;
		TGTableSection *recent = [TGTableSection sectionWithIdentifier:@"recent" header:TGStr_Stats_RecentPostsTitle() footer:nil];
		for (NSInteger index = 0; index < (NSInteger)self.recentInteractions.count; index++) {
			NSDictionary *entry = TGStatsEntry(self.recentInteractions, index);
			long long storyId = [entry[@"story_id"] isKindOfClass:[NSNumber class]] ? [entry[@"story_id"] longLongValue] : 0;
			long long messageId = [entry[@"message_id"] isKindOfClass:[NSNumber class]] ? [entry[@"message_id"] longLongValue] : 0;
			NSString *title = storyId ? TGStr_Stats_RecentPostStory(storyId) : TGStr_Stats_RecentPostMessage(messageId);
			TGTableRow *row = [TGTableRow subtitleRowWithIdentifier:[NSString stringWithFormat:@"recent_%ld", (long)index]
															  title:title
														   subtitle:[self recentInteractionSummaryFor:entry]
															 action:^{ [weakSelf openRecentInteractionAtRow:index]; }];
			row.disclosed = YES;
			[recent addRow:row];
		}
		[sections addObject:recent];
	}
}

- (void)addPeopleSections:(NSMutableArray *)sections {
	__weak typeof(self) weakSelf = self;
	if (self.topSenders.count) {
		NSInteger largest = [self largestSenderCount];
		TGTableSection *posters = [TGTableSection sectionWithIdentifier:@"posters"
																 header:TGStr_Stats_GroupTopPostersTitle()
																 footer:nil];
		for (NSInteger index = 0; index < (NSInteger)self.topSenders.count; index++) {
			NSDictionary *entry = TGStatsEntry(self.topSenders, index);
			int64_t userId = TGProfileInt64(entry[@"user_id"]);
			NSString *name = [self nameForEntry:entry userId:userId];
			NSInteger messages = [entry[@"sent_message_count"] isKindOfClass:[NSNumber class]] ? [entry[@"sent_message_count"] integerValue] : 0;
			NSInteger characters = [entry[@"average_character_count"] isKindOfClass:[NSNumber class]] ? [entry[@"average_character_count"] integerValue] : 0;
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
	[self addPeopleSection:sections identifier:@"admins" header:TGStr_Stats_GroupTopAdminsTitle()
					people:self.topAdmins section:1];
	[self addPeopleSection:sections identifier:@"inviters" header:TGStr_Stats_GroupTopInvitersTitle()
					people:self.topInviters section:2];
}

- (void)addPeopleSection:(NSMutableArray *)sections
			  identifier:(NSString *)identifier
				  header:(NSString *)header
				  people:(NSArray *)people
				 section:(NSInteger)section {
	if (!people.count)
		return;
	__weak typeof(self) weakSelf = self;
	TGTableSection *list = [TGTableSection sectionWithIdentifier:identifier header:header footer:nil];
	for (NSInteger index = 0; index < (NSInteger)people.count; index++) {
		NSDictionary *entry = TGStatsEntry(people, index);
		int64_t userId = TGProfileInt64(entry[@"user_id"]);
		NSString *name = [self nameForEntry:entry userId:userId];
		dispatch_block_t action = userId ? ^{ [weakSelf openProfileForUserId:userId name:name]; } : nil;
		[list addRow:[TGTableRow subtitleRowWithIdentifier:[NSString stringWithFormat:@"%@_%ld", identifier, (long)index]
													 title:name
												  subtitle:[self peopleSummaryFor:entry section:section]
													action:action]];
	}
	[sections addObject:list];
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

- (NSString *)nameForEntry:(NSDictionary *)entry userId:(int64_t)userId {
	NSString *clientName = TGProfileText([[TGClient shared] nameForUserId:userId]) ?: @"";
	return TGProfileText(entry[@"name"]) ?: clientName;
}

#pragma mark - text

- (NSString *)peopleSummaryFor:(NSDictionary *)entry section:(NSInteger)section {
	NSMutableArray *parts = [NSMutableArray array];
	if (section == 1) {
		NSArray *keys = @[ @"deleted_message_count", @"banned_user_count", @"restricted_user_count" ];
		for (NSInteger i = 0; i < keys.count; i++) {
			id raw = [entry objectForKey:keys[i]];
			NSInteger value = [raw isKindOfClass:[NSNumber class]] ? [raw integerValue] : 0;
			if (value <= 0)
				continue;
			NSString *text = nil;
			if (i == 0)
				text = TGStr_Stats_GroupTopAdminDeletions(value);
			else if (i == 1)
				text = TGStr_Stats_GroupTopAdminBans(value);
			else
				text = TGStr_Stats_GroupTopAdminRestrictions(value);
			[parts addObject:text];
		}
	} else if (section == 2) {
		id raw = [entry objectForKey:@"added_member_count"];
		NSInteger value = [raw isKindOfClass:[NSNumber class]] ? [raw integerValue] : 0;
		if (value > 0)
			[parts addObject:TGStr_Stats_GroupTopInviterInvites(value)];
	}
	return parts.count ? [parts componentsJoinedByString:@", "] : nil;
}

- (NSArray *)boostSummaryRows {
	if (![self.boostStatus isKindOfClass:[NSDictionary class]])
		return @[];
	NSMutableArray *rows = [NSMutableArray array];
	NSInteger level = [self.boostStatus[@"level"] isKindOfClass:[NSNumber class]] ? [self.boostStatus[@"level"] integerValue] : 0;
	NSInteger count = [self.boostStatus[@"boost_count"] isKindOfClass:[NSNumber class]] ? [self.boostStatus[@"boost_count"] integerValue] : 0;
	NSInteger next = [self.boostStatus[@"next_level_boost_count"] isKindOfClass:[NSNumber class]] ? [self.boostStatus[@"next_level_boost_count"] integerValue] : 0;
	[rows addObject:@[ TGStr_Stats_Boosts_Level(), [NSString stringWithFormat:@"%ld", (long)level] ]];
	[rows addObject:@[ TGStr_Stats_Boosts_ExistingBoosts(), [NSString stringWithFormat:@"%ld", (long)count] ]];
	if (next > count)
		[rows addObject:@[ TGStr_Stats_Boosts_BoostsToLevelUp(), TGStr_Stats_Boosts_MoreToNextLevel((long)(next - count)) ]];
	return rows;
}

- (NSString *)valueTextFor:(NSDictionary *)entry {
	double value = [entry[@"value"] isKindOfClass:[NSNumber class]] ? [entry[@"value"] doubleValue] : 0;
	return (value == floor(value))
		? [NSString stringWithFormat:@"%lld", (long long)value]
		: [NSString stringWithFormat:@"%.2f", value];
}

- (NSString *)growthTextFor:(NSDictionary *)entry {
	double growth = [entry[@"growth"] isKindOfClass:[NSNumber class]] ? [entry[@"growth"] doubleValue] : 0;
	if (fabs(growth) < 0.005)
		return nil;
	return [NSString stringWithFormat:@"%@%.2f%%", (growth > 0 ? @"+" : @""), growth];
}

- (NSInteger)largestSenderCount {
	NSInteger largest = 0;
	for (id entry in self.topSenders) {
		if (![entry isKindOfClass:[NSDictionary class]])
			continue;
		id count = [entry objectForKey:@"sent_message_count"];
		NSInteger value = [count isKindOfClass:[NSNumber class]] ? [count integerValue] : 0;
		if (value > largest)
			largest = value;
	}
	return largest;
}

- (NSString *)recentInteractionSummaryFor:(NSDictionary *)entry {
	NSMutableArray *parts = [NSMutableArray array];
	NSInteger views = [entry[@"view_count"] isKindOfClass:[NSNumber class]] ? [entry[@"view_count"] integerValue] : 0;
	NSInteger shares = [entry[@"forward_count"] isKindOfClass:[NSNumber class]] ? [entry[@"forward_count"] integerValue] : 0;
	NSInteger reactions = [entry[@"reaction_count"] isKindOfClass:[NSNumber class]] ? [entry[@"reaction_count"] integerValue] : 0;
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
	NSDictionary *entry = TGStatsEntry(self.recentInteractions, row);
	UINavigationController *navigation = self.navigationController;
	if (!navigation)
		return;
	long long storyId = [entry[@"story_id"] isKindOfClass:[NSNumber class]] ? [entry[@"story_id"] longLongValue] : 0;
	if (storyId) {
		TGStoryStatisticsViewController *stats = [[TGStoryStatisticsViewController alloc] init];
		stats.chatId = self.chatId;
		stats.storyId = (NSInteger)storyId;
		[navigation pushViewController:stats animated:YES];
		return;
	}
	long long messageId = [entry[@"message_id"] isKindOfClass:[NSNumber class]] ? [entry[@"message_id"] longLongValue] : 0;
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
	[[TGClient shared] privateChatWithUser:userId completion:^(int64_t chatId, TDError *error) {
		[TGProfileViewController showProfileForChatId:chatId
											   userId:userId
												title:name
										 inNavigation:navigation];
	}];
}

@end
