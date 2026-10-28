#import "TDError.h"
#import "TGProfileBoostsController.h"
#import "TGProfileBoostsScreen.h"
#import "TGTableRow.h"
#import "TGClient+Contacts.h"
#import "TGClient+ChatState.h"
#import "TGClient+Channels.h"
#import "TGClient+Notifications.h"
#import "TGBoosterPageMerge.h"
#import "TGProfileViewControllerInternal.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGAlertView.h"
#import "TGDateUtils.h"

@interface TGProfileBoostsController () <TGProfileBoostsScreenSource>

@property (nonatomic, strong) NSDictionary *status;
@property (nonatomic, strong) NSArray *boosters;
@property (nonatomic, copy) NSString *boostersOffset;
@property (nonatomic, assign) BOOL boostersPending;
@property (nonatomic, assign) BOOL boostersExhausted;
@property (nonatomic, assign) NSInteger boostersGeneration;
@property (nonatomic, strong) NSString *boostLink;
@property (nonatomic, strong) NSDictionary *nextLevelFeatures;
@property (nonatomic, strong) NSArray *featureTable;

@end

static const NSInteger kBoostersPageLimit = 50;

@implementation TGProfileBoostsController

- (instancetype)init {
	__block __weak TGProfileBoostsController *source = nil;
	self = [super initWithBuilder:^{ return TGProfileBoostsScreenBuild(source); } style:TGProfileBoostsScreenStyle()];
	if (!self)
		return nil;
	source = self;
	_boosters = @[];
	_featureTable = @[];
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	[self reload];
}

- (void)showLoadError {
	[[[UIAlertView alloc] initWithTitle:nil message:TGStr_Login_UnknownError() delegate:nil cancelButtonTitle:TGStr_Common_OK() otherButtonTitles:nil] show];
}

- (void)reload {
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] boostStatusForChat:self.chatId completion:^(NSDictionary *status, TDError *error) {
		if (error) {
			[weakSelf showLoadError];
			return;
		}
		if ([status isKindOfClass:[NSDictionary class]])
			weakSelf.status = status;
		[weakSelf refreshScreen];
		[weakSelf loadNextLevelFeatures];
	}];
	[[TGClient shared] boostLevelFeatureTableForChannel:self.channel
											 completion:^(NSArray *levels,
												 NSDictionary *minimums, TDError *error) {
												 if (error) {
				[weakSelf showLoadError];
				return;
			}
			weakSelf.featureTable = [levels isKindOfClass:[NSArray class]] ? levels : @[];
												 [weakSelf refreshScreen];
											 }];
	[[TGClient shared] boostLinkForChat:self.chatId
							 completion:^(NSString *link, BOOL isPublic, TDError *error) {
								 if (error) {
			[weakSelf showLoadError];
			return;
		}
		weakSelf.boostLink = TGProfileText(link);
								 [weakSelf refreshScreen];
							 }];
	self.boostersGeneration++;
	self.boosters = @[];
	self.boostersOffset = @"";
	self.boostersExhausted = NO;
	self.boostersPending = NO;
	[self loadMoreBoosters];
}

- (void)loadMoreBoosters {
	if (self.boostersPending || self.boostersExhausted)
		return;
	self.boostersPending = YES;
	NSString *offset = [self.boostersOffset isKindOfClass:[NSString class]]
		? self.boostersOffset
		: @"";
	NSInteger generation = self.boostersGeneration;
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] boostsForChat:self.chatId
					   onlyGiftCodes:NO
							  offset:offset
							   limit:kBoostersPageLimit
						  completion:^(NSArray *boosts, NSString *nextOffset,
							  NSInteger totalCount, TDError *error) {
							  TGProfileBoostsController *strongSelf = weakSelf;
							  if (!strongSelf || strongSelf.boostersGeneration != generation)
								  return;
							  strongSelf.boostersPending = NO;
							  if (error) {
								  [strongSelf showLoadError];
								  return;
							  }
							  NSString *next = [nextOffset isKindOfClass:[NSString class]]
								  ? nextOffset
								  : @"";
							  NSArray *merged = TGBoostersWithPageAppended(strongSelf.boosters, boosts);
							  if (!merged || !next.length || [next isEqualToString:offset]) {
								  strongSelf.boostersExhausted = YES;
								  if (!merged)
									  return;
							  }
							  strongSelf.boostersOffset = next;
							  strongSelf.boosters = merged;
							  [strongSelf refreshScreen];
						  }];
}

- (void)loadNextLevelFeatures {
	NSInteger next = [self numberForKey:@"level"] + 1;
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] boostLevelFeaturesForChannel:self.channel
											  level:next
										 completion:^(NSDictionary *features, TDError *error) {
			if (error) {
				[weakSelf showLoadError];
				return;
			}
											 if (![features isKindOfClass:[NSDictionary class]])
												 return;
											 weakSelf.nextLevelFeatures = features;
											 [weakSelf refreshScreen];
										 }];
}

- (NSInteger)numberForKey:(NSString *)key {
	id value = self.status[key];
	return [value isKindOfClass:[NSNumber class]] ? [value integerValue] : 0;
}

+ (NSString *)summaryOfFeatures:(NSDictionary *)features {
	if (![features isKindOfClass:[NSDictionary class]])
		return nil;
	NSMutableArray *parts = [NSMutableArray array];
	NSInteger stories = [features[@"story_per_day_count"] isKindOfClass:[NSNumber class]]
		? [features[@"story_per_day_count"] integerValue]
		: 0;
	if (stories > 0)
		[parts addObject:TGStr_ChannelBoost_SummaryStoriesPerDay(stories)];
	NSInteger reactions =
		[features[@"custom_emoji_reaction_count"] isKindOfClass:[NSNumber class]]
		? [features[@"custom_emoji_reaction_count"] integerValue]
		: 0;
	if (reactions > 0)
		[parts addObject:TGStr_ChannelBoost_SummaryCustomReactions(reactions)];
	NSInteger colours = [features[@"accent_color_count"] isKindOfClass:[NSNumber class]]
		? [features[@"accent_color_count"] integerValue]
		: 0;
	if (colours > 0)
		[parts addObject:TGStr_ChannelBoost_SummaryNameColours(colours)];
	if (TGProfileBool(features[@"can_set_emoji_status"]))
		[parts addObject:TGStr_ChannelBoost_SummaryEmojiStatus()];
	if (TGProfileBool(features[@"can_set_custom_background"]))
		[parts addObject:TGStr_ChannelBoost_SummaryCustomBackground()];
	if (!parts.count)
		return nil;
	return [parts componentsJoinedByString:@", "];
}

- (void)openProfileForUserId:(int64_t)userId named:(NSString *)name {
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] privateChatWithUser:userId completion:^(int64_t chatId, TDError *error) {
		TGProfileBoostsController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[TGProfileViewController showProfileForChatId:chatId
											   userId:userId
												title:name
										 inNavigation:strongSelf.navigationController];
	}];
}

- (void)openBoosterAtRow:(NSInteger)row {
	if (row < 0 || row >= (NSInteger)self.boosters.count)
		return;
	id raw = self.boosters[row];
	if (![raw isKindOfClass:[NSDictionary class]])
		return;
	int64_t userId = TGProfileInt64([raw objectForKey:@"user_id"]);
	if (!userId)
		return;
	NSString *name = TGProfileText([raw objectForKey:@"name"])
		?: TGProfileText([[TGClient shared] nameForUserId:userId]);
	[self openProfileForUserId:userId named:name];
}

- (BOOL)hasStatus {
	return self.status != nil;
}

- (BOOL)hasBoosters {
	return self.boosters.count > 0;
}

- (BOOL)hasFeatureRows {
	return self.featureTable.count > 0;
}

- (BOOL)canLoadMoreBoosters {
	return !self.boostersExhausted && self.boosters.count > 0;
}

- (NSString *)summaryFooter {
	if (!self.status)
		return TGStr_Channel_NotificationLoading();
	NSString *base = self.channel
		? TGStr_ChannelBoost_SummaryFooterChannel()
		: TGStr_ChannelBoost_SummaryFooterGroup();
	NSString *next = [TGProfileBoostsController
		summaryOfFeatures:self.nextLevelFeatures];
	if (!next.length)
		return base;
	return TGStr_ChannelBoost_SummaryFooterNextLevel(base, (long)([self numberForKey:@"level"] + 1), next);
}

- (NSArray *)summaryRows {
	NSMutableArray *rows = [NSMutableArray array];
	if (!self.status)
		return rows;
	[rows addObject:[TGTableRow valueRowWithIdentifier:@"summary.level" title:TGStr_Stats_Boosts_Level()
		detail:[NSString stringWithFormat:@"%ld", (long)[self numberForKey:@"level"]] copyable:NO]];
	[rows addObject:[TGTableRow valueRowWithIdentifier:@"summary.boosts" title:TGStr_Stats_Boosts_ExistingBoosts()
		detail:[NSString stringWithFormat:@"%ld", (long)[self numberForKey:@"boost_count"]] copyable:NO]];
	NSInteger next = [self numberForKey:@"next_level_boost_count"];
	NSInteger current = [self numberForKey:@"boost_count"];
	if (next > current)
		[rows addObject:[TGTableRow valueRowWithIdentifier:@"summary.toNext" title:TGStr_Stats_Boosts_BoostsToLevelUp()
			detail:TGStr_ChannelBoost_MoreToNextLevel((long)(next - current)) copyable:NO]];
	NSInteger premium = [self numberForKey:@"premium_member_count"];
	if (premium > 0)
		[rows addObject:[TGTableRow valueRowWithIdentifier:@"summary.premium"
			title:(self.channel ? TGStr_Stats_Boosts_PremiumSubscribers() : TGStr_Stats_Boosts_PremiumMembers())
			detail:TGStr_ChannelBoost_PremiumMembersCountFormat((long)premium, (long)[self numberForKey:@"premium_member_percentage"])
			copyable:NO]];
	return rows;
}

- (NSArray *)actionRows {
	if (!self.status)
		return @[];
	__weak typeof(self) weakSelf = self;
	BOOL boosted = TGProfileBool(self.status[@"is_boosted"]);
	NSMutableArray *rows = [NSMutableArray array];
	[rows addObject:[TGTableRow actionRowWithIdentifier:@"actions.boost"
		title:(boosted ? TGStr_ChannelBoost_BoostAgain() : TGStr_ChannelBoost_BoostChannel())
		enabled:YES action:^{ [weakSelf boostNow]; }]];
	if (self.boostLink.length)
		[rows addObject:[TGTableRow actionRowWithIdentifier:@"actions.copy" title:TGStr_ChannelBoost_CopyLink()
			enabled:YES action:^{ [weakSelf copyBoostLink]; }]];
	return rows;
}

- (void)copyBoostLink {
	if (!self.boostLink.length)
		return;
	[UIPasteboard generalPasteboard].string = self.boostLink;
	[[[UIAlertView alloc] initWithTitle:nil message:TGStr_ChannelBoost_BoostLinkCopied()
							   delegate:nil
					  cancelButtonTitle:TGStr_Common_OK()
					  otherButtonTitles:nil] show];
}

- (NSArray *)boosterRows {
	NSMutableArray *rows = [NSMutableArray array];
	__weak typeof(self) weakSelf = self;
	[self.boosters enumerateObjectsUsingBlock:^(id raw, NSUInteger index, BOOL *stop) {
		NSDictionary *entry = [raw isKindOfClass:[NSDictionary class]] ? raw : @{};
		NSString *name = TGProfileText(entry[@"name"]);
		int64_t userId = TGProfileInt64(entry[@"user_id"]);
		if (!name && userId)
			name = TGProfileText([[TGClient shared] nameForUserId:userId]);
		NSString *source = TGProfileText(entry[@"source"]);
		NSInteger count = [entry[@"count"] isKindOfClass:[NSNumber class]]
			? [entry[@"count"] integerValue]
			: 0;
		NSString *title = name ?: ([source isEqualToString:@"giveaway"] ? TGStr_Message_Giveaway() : TGStr_Stats_Boosts_Unclaimed());
		NSString *detail = count > 1 ? TGStr_Stats_Boosts_Boosts(count) : source;
		NSString *identifier = [NSString stringWithFormat:@"booster.%lu", (unsigned long)index];
		TGTableRow *row = [TGTableRow valueRowWithIdentifier:identifier title:title detail:detail copyable:NO];
		if (userId)
			row = [row tappedWith:^{ [weakSelf openBoosterAtRow:(NSInteger)index]; }];
		[rows addObject:row];
	}];
	return rows;
}

- (NSArray *)featureRows {
	NSMutableArray *rows = [NSMutableArray array];
	[self.featureTable enumerateObjectsUsingBlock:^(id level, NSUInteger index, BOOL *stop) {
		NSDictionary *features = [level isKindOfClass:[NSDictionary class]] ? level : @{};
		NSInteger number = [features[@"level"] isKindOfClass:[NSNumber class]]
			? [features[@"level"] integerValue]
			: ((NSInteger)index + 1);
		NSString *identifier = [NSString stringWithFormat:@"feature.%lu", (unsigned long)index];
		[rows addObject:[TGTableRow valueRowWithIdentifier:identifier
			title:TGStr_ChannelBoost_Level([@(number) stringValue])
			detail:[TGProfileBoostsController summaryOfFeatures:features]
			copyable:NO]];
	}];
	return rows;
}

- (void)boostNow {
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] channelBoostSlotsWithCompletion:^(NSArray *slots, TDError *error) {
		if (error) {
		[weakSelf showLoadError];
		return;
	}
	if (![slots isKindOfClass:[NSArray class]])
			slots = @[];
		NSNumber *freeSlotId = nil;
		NSNumber *reassignSlotId = nil;
		int64_t reassignFromChatId = 0;
		BOOL hasCommittedSlot = NO;
		NSTimeInterval now = [[NSDate date] timeIntervalSince1970];
		NSTimeInterval earliestCooldownDate = 0;
		for (id raw in slots) {
			if (![raw isKindOfClass:[NSDictionary class]])
				continue;
			NSDictionary *slot = raw;
			id slotId = slot[@"slot_id"];
			if (![slotId isKindOfClass:[NSNumber class]])
				continue;
			if (TGProfileBool(slot[@"is_free"])) {
				if (!freeSlotId)
					freeSlotId = slotId;
			} else if (TGProfileBool(slot[@"is_reassignable"]) && TGProfileInt64(slot[@"currently_boosted_chat_id"]) != self.chatId) {
				if (!reassignSlotId) {
					reassignSlotId = slotId;
					reassignFromChatId = TGProfileInt64(slot[@"currently_boosted_chat_id"]);
				}
			} else {
				hasCommittedSlot = YES;
				NSTimeInterval cooldown = (NSTimeInterval)TGProfileInt64(slot[@"cooldown_until_date"]);
				if (cooldown > now && (earliestCooldownDate == 0 || cooldown < earliestCooldownDate))
					earliestCooldownDate = cooldown;
			}
		}
		if (freeSlotId) {
			[weakSelf applyBoostWithSlotId:freeSlotId];
			return;
		}
		if (!reassignSlotId) {
			[weakSelf showNoAvailableSlotsAlertForCommittedSlots:hasCommittedSlot availableAgainDate:earliestCooldownDate];
			return;
		}
		[weakSelf confirmReassignFromChatId:reassignFromChatId thenApplyBoostWithSlotId:reassignSlotId];
	}];
}

- (void)showNoAvailableSlotsAlertForCommittedSlots:(BOOL)hasCommittedSlot availableAgainDate:(NSTimeInterval)availableAgainDate {
	NSString *message;
	if (hasCommittedSlot) {
		message = availableAgainDate > 0
			? TGStr_ChannelBoost_Error_SlotsInCooldownDateText([TGDateUtils stringForUntil:(int)availableAgainDate])
			: TGStr_ChannelBoost_Error_SlotsInCooldownText();
	} else {
		message = TGStr_ChannelBoost_Error_PremiumNeededText();
	}
	[[[UIAlertView alloc] initWithTitle:nil
								message:message
							   delegate:nil
					  cancelButtonTitle:TGStr_Common_OK()
					  otherButtonTitles:nil] show];
}

- (void)confirmReassignFromChatId:(int64_t)fromChatId thenApplyBoostWithSlotId:(NSNumber *)slotId {
	__weak typeof(self) weakSelf = self;
	NSString *fromName = fromChatId ? TGProfileText([[TGClient shared] titleForChatId:fromChatId]) : nil;
	if (!fromName.length)
		fromName = TGStr_ChannelBoost_AnotherChat();
	NSString *message = TGStr_ChannelBoost_ReassignConfirmText(fromName);
	TGAlertView *confirm = [[TGAlertView alloc]
			initWithTitle:nil
				  message:message
		cancelButtonTitle:TGStr_Common_Cancel()
			okButtonTitle:TGStr_ChannelBoost_BoostAgain()
		  completionBlock:^(bool okButtonPressed) {
			  if (okButtonPressed)
				  [weakSelf applyBoostWithSlotId:slotId];
		  }];
	[confirm show];
}

- (void)applyBoostWithSlotId:(NSNumber *)slotId {
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] boostChat:self.chatId withSlotIds:@[ slotId ] completion:^(NSArray *updated, TDError *error) {
		if (error) {
			[[[UIAlertView alloc] initWithTitle:nil
										message:TGStr_ChannelBoost_TheBoostCouldNotBeApplied()
									   delegate:nil
							  cancelButtonTitle:TGStr_Common_OK()
							  otherButtonTitles:nil] show];
			return;
		}
		[weakSelf reload];
	}];
}

@end
