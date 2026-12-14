#import "TGPremiumListViewController.h"
#import "TGPremiumGiftCode.h"
#import "TGPremiumListListBridge.h"
#import "TGPremiumListFields.h"
#import "TDError.h"
#import "TGFriendlyError.h"
#import "TGPremiumViewControllerInternal.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGDateUtils.h"
#import "TGPremiumService.h"
#import "TGChatService.h"
#import "TGPremiumDerivation.h"
#import "TDLib.h"
#import "TGClient+ChatList.h"
#import "TGClient+ChatState.h"
#import "TGClient+Notifications.h"
#import "TGTheme.h"
#import "TGAlertView.h"
#import "TGActionSheet.h"
#import "TGBusinessMessageViewController.h"
#import "TGBusinessLocationController.h"
#import "TGBusinessLocationScreenBridge.h"
#import "TGBusinessOpeningHoursViewController.h"
#import "TGBusinessChatLinksViewController.h"
#import "TGBusinessStartPageController.h"
#import "TGBusinessStartPageScreenBridge.h"
#import "TGBusinessConnectedBotViewController.h"
#import "TGPrepaidGiveawayViewController.h"
#import "TGQuickReplyListViewController.h"
#import "TGContactsService.h"

static NSString *TGPremiumBoostSourceTitle(TDChatBoostSource *source) {
	switch (source.kind) {
		case TDChatBoostSourceKindChatBoostSourceGiveaway:
			return TGStr_Message_Giveaway();
		case TDChatBoostSourceKindChatBoostSourcePremium:
			return TGStr_Premium_Title();
		case TDChatBoostSourceKindChatBoostSourceGiftCode:
			return TGStr_GiftLink_Title();
		case TDChatBoostSourceKindUnknown:
			return @"";
	}
}

static int64_t TGPremiumBoostSourceUserId(TDChatBoostSource *source) {
	if ([source isKindOfClass:TDChatBoostSourcePremium.class])
		return ((TDChatBoostSourcePremium *)source).userId;
	if ([source isKindOfClass:TDChatBoostSourceGiftCode.class])
		return ((TDChatBoostSourceGiftCode *)source).userId;
	if ([source isKindOfClass:TDChatBoostSourceGiveaway.class])
		return ((TDChatBoostSourceGiveaway *)source).userId;
	return 0;
}

static NSArray<NSString *> *TGPremiumBoostLevelLines(TDChatBoostLevelFeatures *level) {
	NSMutableArray<NSString *> *lines = [NSMutableArray array];
	if (level.storyPerDayCount > 0)
		[lines addObject:TGStr_ChannelBoost_Table_StoriesPerDay(level.storyPerDayCount)];
	if (level.customEmojiReactionCount > 0)
		[lines addObject:TGStr_ChannelBoost_Table_CustomReactions(level.customEmojiReactionCount)];
	if (level.titleColorCount > 0)
		[lines addObject:TGStr_ChannelBoost_Table_NameColor(level.titleColorCount)];
	if (level.accentColorCount > 0)
		[lines addObject:TGStr_ChannelBoost_Table_ProfileColor(level.accentColorCount)];
	if (level.chatThemeBackgroundCount > 0)
		[lines addObject:TGStr_ChannelBoost_Table_Wallpaper(level.chatThemeBackgroundCount)];
	if (level.canSetCustomBackground)
		[lines addObject:TGStr_ChannelBoost_Table_CustomWallpaper()];
	if (level.canSetEmojiStatus)
		[lines addObject:TGStr_ChannelBoost_Table_EmojiStatus()];
	if (level.canSetCustomEmojiStickerSet)
		[lines addObject:TGStr_GroupBoost_Table_Group_EmojiPack()];
	if (level.canRecognizeSpeech)
		[lines addObject:TGStr_GroupBoost_Table_Group_VoiceToText()];
	if (level.canEnableAutomaticTranslation)
		[lines addObject:TGStr_ChannelBoost_Table_AutoTranslate()];
	return lines;
}

static NSString *TGPremiumGiveawayStatusText(TDGiveawayInfo *info, int64_t chatId) {
	if ([info isKindOfClass:TDGiveawayInfoOngoing.class]) {
		TDGiveawayInfoOngoing *running = (TDGiveawayInfoOngoing *)info;
		TDGiveawayParticipantStatus *status = running.status;
		NSString *channelTitle = [TGChatService titleForChatId:chatId];
		NSString *statusText = nil;
		if ([status isKindOfClass:TDGiveawayParticipantStatusAlreadyWasMember.class]) {
			int32_t joinedChatDate = ((TDGiveawayParticipantStatusAlreadyWasMember *)status).joinedChatDate;
			statusText = TGStr_Chat_Giveaway_Info_NotAllowedJoinedEarly(TGPremiumDateText(@(joinedChatDate)));
		} else if ([status isKindOfClass:TDGiveawayParticipantStatusAdministrator.class]) {
			int64_t adminChatId = ((TDGiveawayParticipantStatusAdministrator *)status).chatId;
			NSString *adminChatTitle = adminChatId ? [TGChatService titleForChatId:adminChatId] : channelTitle;
			statusText = TGStr_Chat_Giveaway_Info_NotAllowedAdmin(adminChatTitle);
		} else if ([status isKindOfClass:TDGiveawayParticipantStatusDisallowedCountry.class]) {
			statusText = TGStr_Chat_Giveaway_Info_NotAllowedCountry();
		} else {
			statusText = TGStr_Chat_Giveaway_Info_Participating(channelTitle);
		}
		if (running.isEnded)
			statusText = [statusText stringByAppendingFormat:@" %@", TGStr_Chat_Giveaway_Info_AlmostOver()];
		return statusText;
	}
	TDGiveawayInfoCompleted *finished = (TDGiveawayInfoCompleted *)info;
	NSString *statusText = TGStr_Chat_Giveaway_Info_DidntWin();
	if (finished.wasRefunded) {
		statusText = TGStr_Chat_Giveaway_Info_Refunded();
	} else if (finished.isWinner && finished.giftCode.length) {
		statusText = TGStr_Chat_Giveaway_Info_Won(TGStr_Chat_Giveaway_Info_ViewPrize());
	} else if (finished.isWinner && finished.wonStarCount > 0) {
		statusText = TGStr_Chat_Giveaway_Info_Won(TGStr_Chat_Giveaway_Info_Stars_Stars((NSInteger)finished.wonStarCount));
	} else if (finished.isWinner) {
		statusText = [TGStr_Chat_Giveaway_Info_Won(@"") stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
	}
	return statusText;
}

@interface TGPremiumListViewController () <TGPremiumListListHandler>
@property (nonatomic, assign) NSInteger mode;
@property (nonatomic, assign) int64_t chatId;
@property (nonatomic, strong) NSMutableArray *rows;
@property (nonatomic, strong) NSString *nextOffset;
@property (nonatomic, strong) NSString *statusText;
@property (nonatomic, assign) BOOL loading;
@property (nonatomic, assign) int64_t sheetChatId;
@property (nonatomic, strong) TGPremiumListListBridge *list;
@property (nonatomic, copy) void (^loadCompletion)(TGPremiumListModels *container, NSError *error);
@end

@implementation TGPremiumListViewController

- (id)initWithMode:(NSInteger)mode chatId:(int64_t)chatId title:(NSString *)title {
	TGPremiumListListBridge *list = [[TGPremiumListListBridge alloc] init];
	self = [super initWithBridge:list];
	if (self) {
		self.list = list;
		list.handler = self;
		_mode = mode;
		_chatId = chatId;
		_rows = [[NSMutableArray alloc] init];
		_nextOffset = @"";
		_statusText = TGStr_Channel_NotificationLoading();
		self.title = title;
	}
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	if (self.navigationController.navigationBar)
		[[TGTheme shared] styleNavigationBar:self.navigationController.navigationBar];
}

- (void)addRowWithTitle:(NSString *)title
				 detail:(NSString *)detail
				   kind:(NSInteger)kind
				payload:(id)payload {
	NSMutableDictionary *row = [NSMutableDictionary dictionaryWithCapacity:5];
	row[@"title"] = title.length ? title : @" ";
	row[@"detail"] = detail.length ? detail : nil;
	row[@"kind"] = @(kind);
	row[@"identifier"] = [NSString stringWithFormat:@"section1_%lu", (unsigned long)self.rows.count];
	if (payload)
		row[@"payload"] = payload;
	[self.rows addObject:row];
}

- (void)finishedWithEmptyText:(NSString *)text {
	self.loading = NO;
	self.statusText = self.rows.count ? @"" : text;
	[self rowsReady];
}

- (void)rowsReady {
	if (self.loadCompletion) {
		void (^completion)(TGPremiumListModels *, NSError *) = self.loadCompletion;
		self.loadCompletion = nil;
		TGPremiumListModels *container = [[TGPremiumListModels alloc] init];
		container.models = [self.rows copy];
		completion(container, nil);
		return;
	}
	self.list.models = [self.rows copy];
	[self refreshScreen];
}

- (void)load {
	if (self.loading)
		return;
	self.loading = YES;
	switch (self.mode) {
		case TGPremiumListGiftCodes:
			[self loadGiftCodes];
			break;
		case TGPremiumListGiveaways:
			[self loadGiveaways];
			break;
		case TGPremiumListBoostLevels:
			[self loadBoosts];
			break;
		case TGPremiumListBoosters:
			[self loadBoosters];
			break;
		case TGPremiumListBusiness:
			[self loadBusinessFeatures];
			break;
	}
}

- (void)loadGiftCodes {
	__weak typeof(self) weakSelf = self;
	[TGPremiumService giftCodeMessagesWithCompletion:^(NSArray<TDMessage *> *messages, TDError *error) {
		if (error != nil) {
			[weakSelf.rows removeAllObjects];
			[weakSelf finishedWithEmptyText:TGFriendlyErrorText(error.message, TGStr_Premium_DetailsLoadFailed())];
			return;
		}
		if (!weakSelf)
			return;
		[weakSelf.rows removeAllObjects];
		for (TDMessage *message in messages) {
			TDMessagePremiumGiftCode *gift = [message.content isKindOfClass:TDMessagePremiumGiftCode.class] ? (TDMessagePremiumGiftCode *)message.content : nil;
			TDMessageGiveawayPrizeStars *prize = [message.content isKindOfClass:TDMessageGiveawayPrizeStars.class] ? (TDMessageGiveawayPrizeStars *)message.content : nil;
			NSString *code = gift ? gift.code : nil;
			NSMutableString *detail = [NSMutableString string];
			if (prize.starCount > 0)
				[detail appendString:TGStr_PeerInfo_Bot_Balance_Stars((NSInteger)prize.starCount)];
			else if (gift.monthCount > 0)
				[detail appendString:TGStr_Premium_Gift_Months(gift.monthCount)];
			else if (gift.dayCount > 0)
				[detail appendString:TGStr_Premium_Gift_Days(gift.dayCount)];
			if (gift.isUnclaimed || prize.isUnclaimed) {
				NSString *unclaimed = TGStr_Stats_Boosts_Unclaimed();
				[detail appendString:detail.length ? [NSString stringWithFormat:@" · %@", unclaimed] : unclaimed];
			}
			NSString *date = TGPremiumDateText(@(message.date));
			if (date.length)
				[detail appendString:detail.length ? [NSString stringWithFormat:@" · %@", date] : date];
			NSString *title = code.length ? code : TGStr_Premium_StarPrize();
			[weakSelf addRowWithTitle:title
							   detail:detail
								 kind:code.length ? TGPremiumRowTappable : TGPremiumRowPlain
							  payload:message];
		}
		[weakSelf finishedWithEmptyText:TGStr_Premium_NoGiftCodesHaveBeenSentToThis()];
	}];
}

- (void)loadGiveaways {
	__weak typeof(self) weakSelf = self;
	[TGPremiumService enteredGiveawaysWithLimit:20 completion:^(NSArray<TDMessage *> *messages, NSArray<TDGiveawayInfo *> *infos, TDError *error) {
		if (error != nil) {
			[weakSelf.rows removeAllObjects];
			[weakSelf finishedWithEmptyText:TGFriendlyErrorText(error.message, TGStr_Premium_DetailsLoadFailed())];
			return;
		}
		if (!weakSelf)
			return;
		[weakSelf.rows removeAllObjects];
		[messages enumerateObjectsUsingBlock:^(TDMessage *message, NSUInteger index, BOOL *stop) {
			NSString *title = [TGChatService titleForChatId:message.chatId];
			if (!title.length)
				title = TGStr_Channel_Setup_Title();
			TDGiveawayInfo *info = infos[index];
			NSString *status = TGPremiumGiveawayStatusText(info, message.chatId);
			if (!status.length)
				status = [info isKindOfClass:TDGiveawayInfoOngoing.class] ? TGStr_Premium_Ongoing() : TGStr_BackgroundTasks_MediaFinished();
			[weakSelf addRowWithTitle:title
							   detail:status
								 kind:TGPremiumRowTappable
							  payload:message];
		}];
		[weakSelf finishedWithEmptyText:
				TGStr_Premium_ThisAccountHasNotEnteredAnyGiveaway()];
	}];
}

- (void)loadBoosts {
	__weak typeof(self) weakSelf = self;
	[TGPremiumService availableBoostSlotsWithCompletion:^(TDChatBoostSlots *result, TDError *error) {
		if (error != nil) {
			[weakSelf.rows removeAllObjects];
			[weakSelf finishedWithEmptyText:TGFriendlyErrorText(error.message, TGStr_Premium_DetailsLoadFailed())];
			return;
		}
		if (!weakSelf)
			return;
		[weakSelf.rows removeAllObjects];
		[weakSelf addRowWithTitle:TGStr_Premium_BoostSlots()
							detail:@""
							  kind:TGPremiumRowLevel
						   payload:nil];
		for (TDChatBoostSlot *slot in result.slots) {
			int64_t slotChat = slot.currentlyBoostedChatId;
			NSString *title = TGStr_Premium_SlotNumbered((int)slot.slotId);
			if (slotChat == 0) {
				[weakSelf addRowWithTitle:title detail:TGStr_Tour_Title6()
									 kind:TGPremiumRowPlain
								  payload:slot];
				continue;
			}
			NSString *detail;
			if (TGPremiumBoostSlotIsReassignable(slotChat, slot.cooldownUntilDate, [[NSDate date] timeIntervalSince1970])) {
				detail = TGStr_Premium_InUseCanBeMoved();
			} else {
				NSTimeInterval cooldown = slot.cooldownUntilDate;
				detail = cooldown > [[NSDate date] timeIntervalSince1970]
					? [NSString stringWithFormat:@"%@ · %@",
						TGStr_Premium_InUse(),
						TGStr_Channel_AdminLog_MessageRestrictedUntil([TGDateUtils stringForUntil:(int)cooldown])]
					: TGStr_Premium_InUse();
			}
			[weakSelf addRowWithTitle:title detail:detail
								 kind:TGPremiumRowTappable
							  payload:slot];
			NSInteger index = weakSelf.rows.count - 1;
			[TGChatService titleForChatId:slotChat completion:^(NSString *chatTitle, TDError *error) {
				if (!weakSelf || index >= weakSelf.rows.count || !chatTitle.length)
					return;
				NSMutableDictionary *row = weakSelf.rows[index];
				row[@"title"] = chatTitle;
				[weakSelf refreshScreen];
			}];
		}
		[weakSelf loadBoostLevelsAfterSlots];
	}];
}

- (void)loadBoostLevelsAfterSlots {
	__weak typeof(self) weakSelf = self;
	[TGPremiumService chatBoostFeaturesWithIsChannel:YES completion:^(TDChatBoostFeatures *features, TDError *error) {
		if (error != nil) {
			[weakSelf.rows removeAllObjects];
			[weakSelf finishedWithEmptyText:TGFriendlyErrorText(error.message, TGStr_Premium_DetailsLoadFailed())];
			return;
		}
		if (!weakSelf)
			return;
		[weakSelf addRowWithTitle:TGStr_Premium_WhatBoostsUnlock()
						   detail:@""
							 kind:TGPremiumRowLevel
						  payload:nil];
		for (TDChatBoostLevelFeatures *level in features.features) {
			[weakSelf addRowWithTitle:TGStr_ChannelBoost_Level([@(level.level) stringValue])
							   detail:@""
								 kind:TGPremiumRowLevel
							  payload:nil];
			for (NSString *line in TGPremiumBoostLevelLines(level)) {
				[weakSelf addRowWithTitle:line
								   detail:@""
									 kind:TGPremiumRowPlain
								  payload:nil];
			}
		}
		[weakSelf finishedWithEmptyText:TGStr_Premium_TheBoostLevelTableIsUnavailable()];
	}];
}

- (void)loadBoosters {
	__weak typeof(self) weakSelf = self;
	void (^received)(TDFoundChatBoosts *, TDError *) = ^(TDFoundChatBoosts *page, TDError *error) {
		if (error != nil) {
			[weakSelf.rows removeAllObjects];
			[weakSelf finishedWithEmptyText:TGFriendlyErrorText(error.message, TGStr_Premium_DetailsLoadFailed())];
			return;
		}
		if (!weakSelf)
			return;
		if (weakSelf.rows.count && [weakSelf.rows.lastObject[@"kind"] integerValue] == TGPremiumRowLoadMore)
			[weakSelf.rows removeLastObject];
		for (TDChatBoost *boost in page.boosts) {
			int64_t userId = TGPremiumBoostSourceUserId(boost.source);
			NSString *name = userId ? [TGContactsService nameForUserId:userId] : nil;
			BOOL unclaimed = [boost.source isKindOfClass:TDChatBoostSourceGiveaway.class] && ((TDChatBoostSourceGiveaway *)boost.source).isUnclaimed;
			if (!name.length)
				name = unclaimed ? TGStr_Notification_PremiumPrize_Unclaimed() : TGStr_Premium_Booster();
			NSString *source = TGPremiumBoostSourceTitle(boost.source);
			NSInteger count = boost.countValue;
			NSMutableString *detail = [NSMutableString string];
			if (count > 1)
				[detail appendString:TGStr_Stats_Boosts_TabBoosts(count)];
			if (source.length)
				[detail appendString:detail.length ? [NSString stringWithFormat:@" · %@", source] : source];
			[weakSelf addRowWithTitle:name detail:detail kind:TGPremiumRowPlain payload:nil];
		}
		NSString *next = page.nextOffset;
		weakSelf.nextOffset = next;
		if (next.length && weakSelf.rows.count) {
			NSString *showMore = TGStr_ChatList_Search_ShowMore();
			[weakSelf addRowWithTitle:showMore detail:@"" kind:TGPremiumRowLoadMore payload:nil];
		}
		NSInteger total = page.totalCount;
		if (total > 0)
			weakSelf.title = TGStr_Stats_Boosts_Boosters(total);
		[weakSelf finishedWithEmptyText:TGStr_Stats_Boosts_NoBoostersYet()];
	};
	[TGPremiumService chatBoostsWithChatId:self.chatId onlyGiftCodes:NO offset:self.nextOffset limit:20 completion:received];
}

- (void)loadBusinessFeatures {
	__weak typeof(self) weakSelf = self;
	[TGPremiumService businessFeaturesWithCompletion:^(NSArray<TDBusinessFeature *> *features, TDError *error) {
		if (error != nil) {
			[weakSelf.rows removeAllObjects];
			[weakSelf finishedWithEmptyText:TGFriendlyErrorText(error.message, TGStr_Premium_DetailsLoadFailed())];
			return;
		}
		if (!weakSelf)
			return;
		[weakSelf.rows removeAllObjects];
		for (TDBusinessFeature *feature in features) {
			NSString *title = TGPremiumBusinessTitle(feature);
			NSString *subtitle = TGPremiumBusinessSubtitle(feature);
			[weakSelf addRowWithTitle:title
							   detail:subtitle
								 kind:subtitle.length ? TGPremiumRowTappable : TGPremiumRowPlain
							  payload:feature];
		}
		[weakSelf finishedWithEmptyText:TGStr_Premium_TheBusinessFeatureListIsUnavailable()];
	}];
}

- (NSString *)screenTitle {
	return self.title;
}

- (BOOL)isLoadingWithoutRows {
	return self.loading && !self.rows.count;
}

- (void)loadModelsWithCompletion:(void (^)(TGPremiumListModels *container, NSError *error))completion {
	self.loadCompletion = completion;
	[self load];
}

- (void)selectModel:(NSDictionary *)model {
	if ([model[@"kind"] integerValue] == TGPremiumRowLoadMore) {
		[self load];
		return;
	}
	[self tapRow:model identifier:model[@"identifier"]];
}

- (NSString *)statusText {
	return _statusText;
}

- (void)tapRow:(NSDictionary *)row identifier:(NSString *)identifier {
	id payload = row[@"payload"];
	switch (self.mode) {
		case TGPremiumListGiftCodes:
			[self showGiftCode:payload];
			break;
		case TGPremiumListGiveaways:
			[self showGiveaway:payload];
			break;
		case TGPremiumListBoostLevels:
			[self showSlotActions:payload identifier:identifier];
			break;
		case TGPremiumListBusiness: {
			if ([payload isKindOfClass:TDBusinessFeature.class]) {
				switch (((TDBusinessFeature *)payload).kind) {
					case TDBusinessFeatureKindBusinessFeatureGreetingMessage: {
						TGBusinessMessageViewController *editor = [[TGBusinessMessageViewController alloc]
							initWithKind:TGBusinessMessageGreeting];
						[self.navigationController pushViewController:editor animated:YES];
						return;
					}
					case TDBusinessFeatureKindBusinessFeatureAwayMessage: {
						TGBusinessMessageViewController *editor = [[TGBusinessMessageViewController alloc]
							initWithKind:TGBusinessMessageAway];
						[self.navigationController pushViewController:editor animated:YES];
						return;
					}
					case TDBusinessFeatureKindBusinessFeatureLocation: {
						TGBusinessLocationController *editor = [[TGBusinessLocationController alloc] initWithBridge:[[TGBusinessLocationScreenBridge alloc] init]];
						[self.navigationController pushViewController:editor animated:YES];
						return;
					}
					case TDBusinessFeatureKindBusinessFeatureOpeningHours: {
						TGBusinessOpeningHoursViewController *editor = [[TGBusinessOpeningHoursViewController alloc] init];
						[self.navigationController pushViewController:editor animated:YES];
						return;
					}
					case TDBusinessFeatureKindBusinessFeatureAccountLinks: {
						TGBusinessChatLinksViewController *editor = [[TGBusinessChatLinksViewController alloc] init];
						[self.navigationController pushViewController:editor animated:YES];
						return;
					}
					case TDBusinessFeatureKindBusinessFeatureStartPage: {
						TGBusinessStartPageController *editor = [[TGBusinessStartPageController alloc] initWithBridge:[[TGBusinessStartPageScreenBridge alloc] init]];
						[self.navigationController pushViewController:editor animated:YES];
						return;
					}
					case TDBusinessFeatureKindBusinessFeatureBots: {
						TGBusinessConnectedBotViewController *editor = [[TGBusinessConnectedBotViewController alloc] init];
						[self.navigationController pushViewController:editor animated:YES];
						return;
					}
					case TDBusinessFeatureKindBusinessFeatureQuickReplies: {
						TGQuickReplyListViewController *list = [[TGQuickReplyListViewController alloc] initWithChatId:0];
						[self.navigationController pushViewController:list animated:YES];
						return;
					}
				}
			}
			TGAlertView *alert = [TGAlertView alloc];
			alert = [alert initWithTitle:row[@"title"]
								 message:row[@"detail"]
					   cancelButtonTitle:TGStr_Common_OK()
						   okButtonTitle:nil
						 completionBlock:nil];
			[alert show];
			break;
		}
		case TGPremiumListBoosters:
			break;
	}
}

- (void)showGiftCode:(TDMessage *)message {
	TDMessagePremiumGiftCode *gift = [message.content isKindOfClass:TDMessagePremiumGiftCode.class] ? (TDMessagePremiumGiftCode *)message.content : nil;
	NSString *code = gift ? gift.code : nil;
	if (!code.length)
		return;
	__weak typeof(self) weakSelf = self;
	TGPremiumPresentGiftCode(code, ^{
		[weakSelf load];
	});
}

- (void)showGiveaway:(TDMessage *)entry {
	int64_t messageId = entry.identifier;
	int64_t chatId = entry.chatId;
	NSString *title = [TGChatService titleForChatId:chatId];
	if (!title.length)
		title = TGStr_Message_Giveaway();
	[TGPremiumService giveawayInfoWithChatId:chatId messageId:messageId completion:^(TDGiveawayInfo *info, TDError *error) {
		NSString *message = nil;
		if (error != nil) {
			message = TGStr_Premium_ThisGiveawayCouldNotBeLoaded();
		} else {
			NSMutableString *text = [NSMutableString string];
			NSString *status = TGPremiumGiveawayStatusText(info, chatId);
			if (status.length)
				[text appendString:status];
			if ([info isKindOfClass:TDGiveawayInfoOngoing.class]) {
				NSString *created = TGPremiumDateText(@(((TDGiveawayInfoOngoing *)info).creationDate));
				if (created.length)
					[text appendFormat:@"%@%@", text.length ? @"\n" : @"", TGStr_Premium_StartedDate(created)];
			} else {
				TDGiveawayInfoCompleted *finished = (TDGiveawayInfoCompleted *)info;
				NSString *winners = TGPremiumDateText(@(finished.actualWinnersSelectionDate));
				if (winners.length)
					[text appendFormat:@"%@%@", text.length ? @"\n" : @"", TGStr_Premium_WinnersPickedDate(winners)];
				if (finished.winnerCount > 0)
					[text appendFormat:@"\n%@", TGStr_Notification_GiveawayWinnersCount(finished.winnerCount)];
			}
			message = text.length ? text : TGStr_Premium_NoDetailsForThisGiveaway();
		}
		TGAlertView *alert = [TGAlertView alloc];
		alert = [alert initWithTitle:title
							 message:message
				   cancelButtonTitle:TGStr_Common_OK()
					   okButtonTitle:nil
					 completionBlock:nil];
		[alert show];
	}];
}

- (void)showSlotActions:(TDChatBoostSlot *)slot identifier:(NSString *)identifier {
	int64_t slotChat = slot.currentlyBoostedChatId;
	if (slotChat == 0)
		return;
	self.sheetChatId = slotChat;

	__weak typeof(self) weakSelf = self;
	TGActionSheetAction *statusAction = [[TGActionSheetAction alloc] initWithTitle:TGStr_Stats_Boosts() action:nil];
	statusAction.handler = ^{
		[weakSelf showBoostStatusForChat:slotChat];
	};
	TGActionSheetAction *boostersAction = [[TGActionSheetAction alloc] initWithTitle:TGStr_Premium_WhoBoosted() action:nil];
	boostersAction.handler = ^{
		[weakSelf pushBoostersForChat:slotChat];
	};
	TGActionSheetAction *linkAction = [[TGActionSheetAction alloc] initWithTitle:TGStr_ChannelBoost_CopyLink() action:nil];
	linkAction.handler = ^{
		[weakSelf copyBoostLinkForChat:slotChat];
	};
	NSArray *actions = @[
		statusAction,
		boostersAction,
		linkAction,
		[[TGActionSheetAction alloc] initWithTitle:TGStr_Common_Cancel() action:nil
											  type:TGActionSheetActionTypeCancel]
	];

	TGActionSheet *sheet = [[TGActionSheet alloc]
		initWithTitle:nil
			  actions:actions
		  actionBlock:nil
			   target:nil];
	[sheet tg_showFromRect:[self rectForRowWithIdentifier:identifier] inView:self.tableView];
}

- (void)pushBoostersForChat:(int64_t)chatId {
	TGPremiumListViewController *list = [[TGPremiumListViewController alloc]
		initWithMode:TGPremiumListBoosters
			  chatId:chatId
			   title:TGStr_Stats_Boosts()];
	[self.navigationController pushViewController:list animated:YES];
}

- (void)copyBoostLinkForChat:(int64_t)chatId {
	[TGPremiumService chatBoostLinkWithChatId:chatId completion:^(TDChatBoostLink *result, TDError *error) {
		NSString *url = error == nil ? result.link : nil;
		NSString *title = nil;
		NSString *message = nil;
		if (url.length) {
			[[UIPasteboard generalPasteboard] setString:url];
			NSString *note = result.isPublic ? @"" : TGStr_Premium_ThisChatIsPrivateSoTheLinkOnlyWorks();
			title = TGStr_ChannelBoost_BoostLinkCopied();
			message = [NSString stringWithFormat:@"%@%@", url, note];
		} else {
			title = TGStr_Error_Boost_Link();
			message = TGFriendlyErrorText(error.message, TGStr_Premium_TheBoostLinkCouldNotBeFetched());
		}
		TGAlertView *alert = [TGAlertView alloc];
		alert = [alert initWithTitle:title
							 message:message
				   cancelButtonTitle:TGStr_Common_OK()
					   okButtonTitle:nil
					 completionBlock:nil];
		[alert show];
	}];
}

- (void)showBoostStatusForChat:(int64_t)chatId {
	__weak typeof(self) weakSelf = self;
	[TGPremiumService chatBoostStatusWithChatId:chatId completion:^(TDChatBoostStatus *status, TDError *error) {
		NSString *message = nil;
		NSArray<TDPrepaidGiveaway *> *prepaidGiveaways = nil;
		if (error != nil) {
			message = TGFriendlyErrorText(error.message, TGStr_Premium_TheBoostStatusCouldNotBeFetched());
		} else {
			NSMutableString *text = [NSMutableString string];
			[text appendString:TGStr_ChannelBoost_Level([@(status.level) stringValue])];
			[text appendFormat:@"\n%@", TGStr_Stats_Boosts_TabBoosts(status.boostCount)];
			NSInteger next = status.nextLevelBoostCount;
			NSInteger current = status.boostCount;
			if (next > current)
				[text appendFormat:@"\n%d %@", (int)(next - current), TGStr_Stats_Boosts_BoostsToLevelUp()];
			NSInteger gifted = status.giftCodeBoostCount;
			if (gifted > 0)
				[text appendFormat:@"\n%@", TGStr_Stats_Boosts_TabGifts(gifted)];
			NSInteger premiumMembers = status.premiumMemberCount;
			if (premiumMembers > 0)
				[text appendFormat:@"\n%d %@ (%.1f%%)", (int)premiumMembers, TGStr_Stats_Boosts_PremiumMembers(), status.premiumMemberPercentage];
			if (status.appliedSlotIds.count)
				[text appendFormat:@"\n%@", TGStr_ChannelBoost_YouBoostedOtherChannelText()];
			if (status.prepaidGiveaways.count) {
				prepaidGiveaways = status.prepaidGiveaways;
				[text appendFormat:@"\n%d %@", (int)status.prepaidGiveaways.count, TGStr_Stats_Boosts_PrepaidGiveawaysTitle()];
			}
			message = text;
		}
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (prepaidGiveaways.count) {
			void (^launched)(bool) = ^(bool launch) {
				__strong typeof(weakSelf) innerSelf = weakSelf;
				if (!innerSelf || !launch)
					return;
				[innerSelf pushPrepaidGiveawaysForChat:chatId list:prepaidGiveaways];
			};
			TGAlertView *alert = [TGAlertView alloc];
			alert = [alert initWithTitle:TGStr_Stats_Boosts()
								 message:message
					   cancelButtonTitle:TGStr_Common_OK()
						   okButtonTitle:TGStr_BoostGift_StartGiveaway()
						 completionBlock:launched];
			[alert show];
			return;
		}
		TGAlertView *alert = [TGAlertView alloc];
		alert = [alert initWithTitle:TGStr_Stats_Boosts()
							 message:message
				   cancelButtonTitle:TGStr_Common_OK()
					   okButtonTitle:nil
					 completionBlock:nil];
		[alert show];
	}];
}

- (void)pushPrepaidGiveawaysForChat:(int64_t)chatId list:(NSArray *)prepaidGiveaways {
	TGPrepaidGiveawayViewController *picker = [[TGPrepaidGiveawayViewController alloc]
		initWithChatId:chatId
			 giveaways:prepaidGiveaways];
	[self.navigationController pushViewController:picker animated:YES];
}

@end
