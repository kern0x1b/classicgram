#import "TDError.h"
#import "TGProfileBoostsViewController.h"
#import "TGProfileBoostsListBridge.h"
#import "TGProfileBoostsModels.h"
#import "TGProfileBoostsFields.h"
#import "TGClient+ChatState.h"
#import "TGClient+Channels.h"
#import "TGClient+Notifications.h"
#import "TGContactsService.h"
#import "TGProfileService.h"
#import "TGPremiumService.h"
#import "TGBoosterPageMerge.h"
#import "TGProfileViewControllerInternal.h"
#import "TGProfileStyle.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGAlertView.h"
#import "TGDateUtils.h"
#import "TGPremiumDerivation.h"
#import "TDLib.h"
#import "TGChatService.h"

static const NSInteger kBoostersPageLimit = 50;

@interface TGProfileBoostsViewController () <TGProfileBoostsListHandler>

@property (nonatomic, strong) TGProfileBoostsListBridge *list;
@property (nonatomic, strong) TDChatBoostStatus *boostStatus;
@property (nonatomic, strong) NSArray *boosters;
@property (nonatomic, copy) NSString *boostersOffset;
@property (nonatomic, assign) BOOL boostersPending;
@property (nonatomic, assign) BOOL boostersExhausted;
@property (nonatomic, assign) NSInteger boostersGeneration;
@property (nonatomic, strong) NSString *boostLink;
@property (nonatomic, strong) TDChatBoostLevelFeatures *nextLevelFeatures;
@property (nonatomic, strong) NSArray<TDChatBoostLevelFeatures *> *featureTable;

@end

@implementation TGProfileBoostsViewController

- (instancetype)init {
	TGProfileBoostsListBridge *list = [[TGProfileBoostsListBridge alloc] init];
	self = [super initWithBridge:list];
	if (!self)
		return nil;
	self.list = list;
	list.handler = self;
	_boosters = @[];
	_featureTable = @[];
	return self;
}

- (void)showLoadError {
	[[[TGAlertView alloc] initWithTitle:nil message:TGStr_Login_UnknownError() delegate:nil cancelButtonTitle:TGStr_Common_OK() otherButtonTitles:nil] show];
}

- (void)reload {
	__weak typeof(self) weakSelf = self;
	[TGPremiumService chatBoostStatusWithChatId:self.chatId completion:^(TDChatBoostStatus *status, TDError *error) {
		if (error || !status) {
			[weakSelf showLoadError];
			return;
		}
		weakSelf.boostStatus = status;
		[weakSelf refreshLists];
		[weakSelf loadNextLevelFeatures];
	}];
	[TGPremiumService chatBoostFeaturesWithIsChannel:self.channel completion:^(TDChatBoostFeatures *features, TDError *error) {
		if (error || !features) {
			[weakSelf showLoadError];
			return;
		}
		weakSelf.featureTable = features.features;
		[weakSelf refreshLists];
	}];
	[TGProfileService boostLinkForChat:self.chatId
						 completion:^(NSString *link, BOOL isPublic, TDError *error) {
							 if (error) {
								 [weakSelf showLoadError];
								 return;
							 }
							 weakSelf.boostLink = TGProfileText(link);
							 [weakSelf refreshLists];
						 }];
	self.boostersGeneration++;
	self.boosters = @[];
	self.boostersOffset = @"";
	self.boostersExhausted = NO;
	self.boostersPending = NO;
	[self loadMoreBoosters];
}

- (void)loadModelsWithCompletion:(void (^)(TGProfileBoostsModels *container, NSError *error))completion {
	[self reload];
	if (completion) {
		TGProfileBoostsModels *container = [[TGProfileBoostsModels alloc] init];
		NSDictionary *modelsByList = [self modelsByList];
		container.summaryRows = modelsByList[@"summaryRows"];
		container.actionRows = modelsByList[@"actionRows"];
		container.boosterRows = modelsByList[@"boosterRows"];
		container.featureRows = modelsByList[@"featureRows"];
		completion(container, nil);
	}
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
	[TGProfileService boostsForChat:self.chatId
					   onlyGiftCodes:NO
							  offset:offset
							   limit:kBoostersPageLimit
						  completion:^(NSArray *boosts, NSString *nextOffset,
							  NSInteger totalCount, TDError *error) {
							  TGProfileBoostsViewController *strongSelf = weakSelf;
							  if (!strongSelf || strongSelf.boostersGeneration != generation)
								  return;
							  strongSelf.boostersPending = NO;
							  if (error) {
								  [strongSelf showLoadError];
								  return;
							  }
							  NSString *next = [nextOffset isKindOfClass:[NSString class]]
								  ? nextOffset
								  : nil;
							  NSArray *merged = TGBoostersWithPageAppended(strongSelf.boosters, boosts);
							  if (!merged || !next.length || [next isEqualToString:offset]) {
								  strongSelf.boostersExhausted = YES;
								  if (!merged)
									  return;
							  }
							  strongSelf.boostersOffset = next;
							  strongSelf.boosters = merged;
							  [strongSelf refreshLists];
						  }];
}

- (void)loadNextLevelFeatures {
	NSInteger next = self.boostStatus.level + 1;
	__weak typeof(self) weakSelf = self;
	[TGProfileService boostLevelFeaturesForChannel:self.channel
										  level:next
									 completion:^(TDChatBoostLevelFeatures *features, TDError *error) {
										 if (error) {
											 [weakSelf showLoadError];
											 return;
										 }
										 if (!features)
											 return;
										 weakSelf.nextLevelFeatures = features;
										 [weakSelf refreshLists];
									 }];
}

+ (NSString *)summaryOfFeatures:(TDChatBoostLevelFeatures *)features {
	if (!features)
		return nil;
	NSMutableArray *parts = [NSMutableArray array];
	if (features.storyPerDayCount > 0)
		[parts addObject:TGStr_ChannelBoost_SummaryStoriesPerDay(features.storyPerDayCount)];
	if (features.customEmojiReactionCount > 0)
		[parts addObject:TGStr_ChannelBoost_SummaryCustomReactions(features.customEmojiReactionCount)];
	if (features.accentColorCount > 0)
		[parts addObject:TGStr_ChannelBoost_SummaryNameColours(features.accentColorCount)];
	if (features.canSetEmojiStatus)
		[parts addObject:TGStr_ChannelBoost_SummaryEmojiStatus()];
	if (features.canSetCustomBackground)
		[parts addObject:TGStr_ChannelBoost_SummaryCustomBackground()];
	if (!parts.count)
		return nil;
	return [parts componentsJoinedByString:@", "];
}

- (void)openProfileForUserId:(int64_t)userId named:(NSString *)name {
	__weak typeof(self) weakSelf = self;
	[TGContactsService privateChatWithUser:userId completion:^(int64_t chatId, TDError *error) {
		TGProfileBoostsViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[TGProfileViewController showProfileForChatId:chatId
											   userId:userId
												title:name
										 inNavigation:strongSelf.navigationController];
	}];
}

#pragma mark - list models

- (NSArray *)summaryModels {
	NSMutableArray *rows = [NSMutableArray array];
	TDChatBoostStatus *status = self.boostStatus;
	if (!status)
		return rows;
	[rows addObject:@{@"identifier": @"summary.level", @"title": TGStr_Stats_Boosts_Level(),
		@"detail": [NSString stringWithFormat:@"%ld", (long)status.level]}];
	[rows addObject:@{@"identifier": @"summary.boosts", @"title": TGStr_Stats_Boosts_ExistingBoosts(),
		@"detail": [NSString stringWithFormat:@"%ld", (long)status.boostCount]}];
	NSInteger next = status.nextLevelBoostCount;
	NSInteger current = status.boostCount;
	if (next > current)
		[rows addObject:@{@"identifier": @"summary.toNext", @"title": TGStr_Stats_Boosts_BoostsToLevelUp(),
			@"detail": TGStr_ChannelBoost_MoreToNextLevel((long)(next - current))}];
	NSInteger premium = status.premiumMemberCount;
	if (premium > 0)
		[rows addObject:@{@"identifier": @"summary.premium",
			@"title": self.channel ? TGStr_Stats_Boosts_PremiumSubscribers() : TGStr_Stats_Boosts_PremiumMembers(),
			@"detail": TGStr_ChannelBoost_PremiumMembersCountFormat((long)premium, (long)status.premiumMemberPercentage)}];
	return rows;
}

- (NSArray *)actionModels {
	if (!self.boostStatus)
		return @[];
	BOOL boosted = self.boostStatus.appliedSlotIds.count > 0;
	NSMutableArray *rows = [NSMutableArray array];
	[rows addObject:@{@"identifier": @"actions.boost",
		@"title": boosted ? TGStr_ChannelBoost_BoostAgain() : TGStr_ChannelBoost_BoostChannel(),
		@"hasAction": @YES}];
	if (self.boostLink.length)
		[rows addObject:@{@"identifier": @"actions.copy", @"title": TGStr_ChannelBoost_CopyLink(), @"hasAction": @YES}];
	return rows;
}

- (NSArray *)boosterModels {
	NSMutableArray *rows = [NSMutableArray array];
	[self.boosters enumerateObjectsUsingBlock:^(id raw, NSUInteger index, BOOL *stop) {
		NSDictionary *entry = [raw isKindOfClass:[NSDictionary class]] ? raw : @{};
		NSString *name = TGProfileText(entry[@"name"]);
		int64_t userId = TGProfileInt64(entry[@"user_id"]);
		if (!name && userId)
			name = TGProfileText([TGContactsService nameForUserId:userId]);
		NSString *source = TGProfileText(entry[@"source"]);
		NSInteger count = [entry[@"count"] isKindOfClass:[NSNumber class]]
			? [entry[@"count"] integerValue]
			: 0;
		NSString *title = name ?: ([source isEqualToString:@"giveaway"] ? TGStr_Message_Giveaway() : TGStr_Stats_Boosts_Unclaimed());
		NSString *detail = count > 1 ? TGStr_Stats_Boosts_Boosts(count) : source;
		NSMutableDictionary *row = [NSMutableDictionary dictionaryWithDictionary:@{
			@"identifier": [NSString stringWithFormat:@"booster.%lu", (unsigned long)index],
			@"title": title,
			@"hasAction": @(userId != 0),
			@"userId": @(userId)
		}];
		if (detail)
			row[@"detail"] = detail;
		[rows addObject:row];
	}];
	return rows;
}

- (NSArray *)featureModels {
	NSMutableArray *rows = [NSMutableArray array];
	[self.featureTable enumerateObjectsUsingBlock:^(TDChatBoostLevelFeatures *features, NSUInteger index, BOOL *stop) {
		NSString *summary = [TGProfileBoostsViewController summaryOfFeatures:features];
		NSMutableDictionary *row = [NSMutableDictionary dictionaryWithDictionary:@{
			@"identifier": [NSString stringWithFormat:@"feature.%lu", (unsigned long)index],
			@"title": TGStr_ChannelBoost_Level([@(features.level) stringValue])
		}];
		if (summary.length)
			row[@"detail"] = summary;
		[rows addObject:row];
	}];
	return rows;
}

- (NSDictionary *)modelsByList {
	return @{
		@"summaryRows": [self summaryModels],
		@"actionRows": [self actionModels],
		@"boosterRows": [self boosterModels],
		@"featureRows": [self featureModels]
	};
}

- (void)refreshLists {
	self.list.summaryRowsModels = [self summaryModels];
	self.list.actionRowsModels = [self actionModels];
	self.list.boosterRowsModels = [self boosterModels];
	self.list.featureRowsModels = [self featureModels];
	[self refreshScreen];
}

#pragma mark - screen state

- (BOOL)hasStatus {
	return self.boostStatus != nil;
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
	if (!self.boostStatus)
		return TGStr_Channel_NotificationLoading();
	NSString *base = self.channel
		? TGStr_ChannelBoost_SummaryFooterChannel()
		: TGStr_ChannelBoost_SummaryFooterGroup();
	NSString *next = [TGProfileBoostsViewController summaryOfFeatures:self.nextLevelFeatures];
	if (!next.length)
		return base;
	return TGStr_ChannelBoost_SummaryFooterNextLevel(base, (long)(self.boostStatus.level + 1), next);
}

#pragma mark - selection

- (void)selectSummaryRowsModel:(NSDictionary *)model {
}

- (void)selectFeatureRowsModel:(NSDictionary *)model {
}

- (void)selectActionRowsModel:(NSDictionary *)model {
	NSString *identifier = TGProfileBoostsIdentifier(model);
	if ([identifier isEqualToString:@"actions.boost"])
		[self boostNow];
	else if ([identifier isEqualToString:@"actions.copy"])
		[self copyBoostLink];
}

- (void)selectBoosterRowsModel:(NSDictionary *)model {
	int64_t userId = TGProfileInt64([model objectForKey:@"userId"]);
	if (!userId)
		return;
	[self openProfileForUserId:userId named:TGProfileBoostsTitle(model)];
}

- (void)copyBoostLink {
	if (!self.boostLink.length)
		return;
	[UIPasteboard generalPasteboard].string = self.boostLink;
	[[[TGAlertView alloc] initWithTitle:nil message:TGStr_ChannelBoost_BoostLinkCopied()
							   delegate:nil
					  cancelButtonTitle:TGStr_Common_OK()
					  otherButtonTitles:nil] show];
}

#pragma mark - boosting

- (void)boostNow {
	__weak typeof(self) weakSelf = self;
	[TGProfileService channelBoostSlotsWithCompletion:^(NSArray<TDChatBoostSlot *> *slots, TDError *error) {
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
		for (TDChatBoostSlot *slot in slots) {
			NSNumber *slotId = @(slot.slotId);
			if (slot.currentlyBoostedChatId == 0) {
				if (!freeSlotId)
					freeSlotId = slotId;
			} else if (TGPremiumBoostSlotIsReassignable(slot.currentlyBoostedChatId, slot.cooldownUntilDate, now) && slot.currentlyBoostedChatId != self.chatId) {
				if (!reassignSlotId) {
					reassignSlotId = slotId;
					reassignFromChatId = slot.currentlyBoostedChatId;
				}
			} else {
				hasCommittedSlot = YES;
				NSTimeInterval cooldown = (NSTimeInterval)slot.cooldownUntilDate;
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
	[[[TGAlertView alloc] initWithTitle:nil
								message:message
							   delegate:nil
					  cancelButtonTitle:TGStr_Common_OK()
					  otherButtonTitles:nil] show];
}

- (void)confirmReassignFromChatId:(int64_t)fromChatId thenApplyBoostWithSlotId:(NSNumber *)slotId {
	__weak typeof(self) weakSelf = self;
	NSString *fromName = fromChatId ? TGProfileText([TGChatService titleForChatId:fromChatId]) : nil;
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
	[TGProfileService boostChat:self.chatId withSlotIds:@[ slotId ] completion:^(NSArray *updated, TDError *error) {
		if (error) {
			[[[TGAlertView alloc] initWithTitle:nil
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
