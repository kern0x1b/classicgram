#import "TGClient+ChatState.h"
#import "TGClient+Private.h"
#import "TGClient+TDSenders.h"
#import "TGClient+UserStatus.h"
#import "TDLib.h"
#import "TGLocalization.h"
#import "TGStrings.h"

static const NSUInteger kUSOnlineProbeLimit = 20;
static const NSTimeInterval kUSOnlineCacheTtl = 60.0;

static NSMutableDictionary *TGUSOnlineCache(void) {
	static NSMutableDictionary *cache = nil;
	if (!cache)
		cache = [[NSMutableDictionary alloc] init];
	return cache;
}

static NSArray<NSNumber *> *TGUSMemberIds(NSArray<TDChatMember *> *members) {
	NSMutableArray<NSNumber *> *ids = [NSMutableArray array];
	for (TDChatMember *member in members) {
		TDMessageSender *sender = member.memberId;
		if (sender.kind == TDMessageSenderKindMessageSenderUser)
			[ids addObject:@(((TDMessageSenderUser *)sender).userId)];
	}
	return ids;
}

static NSArray<NSNumber *> *TGUSRecentCustomEmojiIds(TDEmojiStatuses *statuses) {
	NSMutableArray<NSNumber *> *ids = [NSMutableArray array];
	for (TDEmojiStatus *status in statuses.emojiStatuses) {
		if (status.type.kind == TDEmojiStatusTypeKindEmojiStatusTypeCustomEmoji)
			[ids addObject:@(((TDEmojiStatusTypeCustomEmoji *)status.type).customEmojiId)];
	}
	return ids;
}

static NSDictionary<NSNumber *, TDSticker *> *TGUSStickersByCustomEmojiId(TDStickers *result) {
	NSMutableDictionary<NSNumber *, TDSticker *> *byId = [NSMutableDictionary dictionary];
	for (TDSticker *sticker in result.stickers) {
		TDStickerFullType *fullType = sticker.fullType;
		if (fullType.kind != TDStickerFullTypeKindStickerFullTypeCustomEmoji)
			continue;
		int64_t emojiId = ((TDStickerFullTypeCustomEmoji *)fullType).customEmojiId;
		if (emojiId)
			byId[@(emojiId)] = sticker;
	}
	return byId;
}

static NSString *TGUSErrorText(TDError *error) {
	return error.message.length ? error.message : nil;
}

static NSMutableDictionary *TGAccentColorRGBCache(void) {
	static NSMutableDictionary *cache = nil;
	if (!cache)
		cache = [NSMutableDictionary dictionary];
	return cache;
}

static NSMutableArray *TGAccentColorAvailableIdsCache(void) {
	static NSMutableArray *ids = nil;
	if (!ids)
		ids = [NSMutableArray array];
	return ids;
}

static NSMutableDictionary *TGProfileAccentColorGradientCache(void) {
	static NSMutableDictionary *cache = nil;
	if (!cache)
		cache = [NSMutableDictionary dictionary];
	return cache;
}

static NSMutableArray *TGProfileAccentColorAvailableIdsCache(void) {
	static NSMutableArray *ids = nil;
	if (!ids)
		ids = [NSMutableArray array];
	return ids;
}

@implementation TGClient (UserStatus)

#pragma mark - chat lifecycle

- (void)openChat:(int64_t)chatId {
	self.openChatId = chatId;
	[self tdOpenChatWithChatId:chatId completion:nil];
}

- (void)closeChat:(int64_t)chatId {
	if (self.openChatId == chatId)
		self.openChatId = 0;
	[self tdCloseChatWithChatId:chatId completion:nil];
}

#pragma mark - last seen

- (void)statusInfoForUser:(int64_t)userId
			   completion:(void (^)(TGUserPresence *))completion {
	if (!completion)
		return;
	[self tdGetUserWithUserId:userId completion:^(TDUser *user, TDError *error) {
		completion(error ? nil : [TGUserPresence presenceForStatus:user.status]);
	}];
}

- (TGUserPresence *)cachedPresenceForUserId:(int64_t)userId {
	NSDictionary *record = self.userRecordsById[@(userId)];
	TDUser *user = [record isKindOfClass:NSDictionary.class] ? [TDUser objectWithJSON:record] : nil;
	return user ? [TGUserPresence presenceForStatus:user.status] : nil;
}

- (void)setSelfOnline:(BOOL)online {
	[self tdSetOptionWithName:@"online" value:[[TDOptionValueBoolean alloc] initWithValue:online] completion:nil];
}

- (void)countOnlineAmong:(NSArray *)userIds
					   index:(NSUInteger)index
					 running:(NSInteger)running
				  completion:(void (^)(NSInteger online))completion {
	if (index >= userIds.count || index >= kUSOnlineProbeLimit) {
		completion(running);
		return;
	}
	int64_t userId = [userIds[index] longLongValue];
	__weak typeof(self) weakSelf = self;
	[self tdGetUserWithUserId:userId completion:^(TDUser *user, TDError *error) {
		NSInteger next = running;
		if (!error && [TGUserPresence presenceForStatus:user.status].isOnline)
			next++;
		[weakSelf countOnlineAmong:userIds index:index + 1 running:next completion:completion];
	}];
}

- (void)groupOnlineSummaryForChat:(int64_t)chatId
					   completion:(void (^)(NSString *, NSInteger, NSInteger))completion {
	if (!completion)
		return;
	__weak typeof(self) weakSelf = self;

	NSDictionary *cached = TGUSOnlineCache()[@(chatId)];
	if (cached &&
		[[NSDate date] timeIntervalSinceReferenceDate] -
				[cached[@"at"] doubleValue] <
			kUSOnlineCacheTtl) {
		completion(cached[@"text"], [cached[@"members"] integerValue], [cached[@"online"] integerValue]);
		return;
	}

	void (^answer)(NSInteger, NSArray *) = ^(NSInteger members, NSArray *memberIds) {
		[weakSelf countOnlineAmong:memberIds
							 index:0
						   running:0
						completion:^(NSInteger online) {
							NSString *membersText = TGStr_Conversation_StatusMembers(members);
							NSString *onlineText = TGStr_Conversation_StatusOnline(online);
							NSString *text = online > 0
								? [NSString stringWithFormat:@"%@, %@", membersText, onlineText]
								: membersText;
							TGUSOnlineCache()[@(chatId)] = @{
								@"text" : text,
								@"members" : @(members),
								@"online" : @(online),
								@"at" : @([[NSDate date] timeIntervalSinceReferenceDate]),
							};
							completion(text, members, online);
						}];
	};

	[self tdGetChatWithChatId:chatId completion:^(TDChat *chat, TDError *error) {
		if (error) {
			completion(@"", 0, 0);
			return;
		}
		TDChatType *type = chat.type;
		if (type.kind == TDChatTypeKindChatTypeBasicGroup) {
			[weakSelf tdGetBasicGroupFullInfoWithBasicGroupId:((TDChatTypeBasicGroup *)type).basicGroupId
				completion:^(TDBasicGroupFullInfo *full, TDError *fullError) {
					if (fullError) {
						completion(@"", 0, 0);
						return;
					}
					NSArray<NSNumber *> *ids = TGUSMemberIds(full.members);
					answer(ids.count, ids);
				}];
			return;
		}
		if (type.kind == TDChatTypeKindChatTypeSupergroup) {
			int64_t supergroupId = ((TDChatTypeSupergroup *)type).supergroupId;
			[weakSelf tdGetSupergroupFullInfoWithSupergroupId:supergroupId
				completion:^(TDSupergroupFullInfo *full, TDError *fullError) {
					if (fullError) {
						completion(@"", 0, 0);
						return;
					}
					NSInteger members = full.memberCount;
					[weakSelf tdGetSupergroupMembersWithSupergroupId:supergroupId
						filter:[[TDSupergroupMembersFilterRecent alloc] init]
						offset:0
						limit:50
						completion:^(TDChatMembers *result, TDError *membersError) {
							answer(members, TGUSMemberIds(result.members));
						}];
				}];
			return;
		}
		completion(@"", 0, 0);
	}];
}

#pragma mark - emoji status

- (void)iconForEmojiStatus:(TDEmojiStatus *)emojiStatus
				completion:(void (^)(TGEmojiBadge *))completion {
	TDEmojiStatusType *type = emojiStatus.type;
	int64_t customEmojiId = 0;
	NSString *giftTitle = nil;
	if (type.kind == TDEmojiStatusTypeKindEmojiStatusTypeCustomEmoji) {
		customEmojiId = ((TDEmojiStatusTypeCustomEmoji *)type).customEmojiId;
	} else if (type.kind == TDEmojiStatusTypeKindEmojiStatusTypeUpgradedGift) {
		customEmojiId = ((TDEmojiStatusTypeUpgradedGift *)type).modelCustomEmojiId;
		giftTitle = ((TDEmojiStatusTypeUpgradedGift *)type).giftTitle;
	}
	if (!customEmojiId) {
		completion(nil);
		return;
	}
	int32_t expires = emojiStatus.expirationDate;
	[self tdGetCustomEmojiStickersWithCustomEmojiIds:@[ @(customEmojiId) ]
		completion:^(TDStickers *result, TDError *error) {
			completion([TGEmojiBadge badgeWithCustomEmojiId:customEmojiId
													expires:expires
												  giftTitle:giftTitle
													sticker:result.stickers.firstObject]);
		}];
}

- (void)iconForBotVerification:(TDBotVerification *)verification
					completion:(void (^)(TGEmojiBadge *))completion {
	int64_t customEmojiId = verification.iconCustomEmojiId;
	int64_t botUserId = verification.botUserId;
	if (!customEmojiId || !botUserId) {
		completion(nil);
		return;
	}
	__weak typeof(self) weakSelf = self;
	[self tdGetCustomEmojiStickersWithCustomEmojiIds:@[ @(customEmojiId) ]
		completion:^(TDStickers *result, TDError *error) {
			TGEmojiBadge *badge = [TGEmojiBadge badgeWithCustomEmojiId:customEmojiId
															   expires:0
															 giftTitle:nil
															   sticker:result.stickers.firstObject];
			NSString *botName = [weakSelf nameForUserId:botUserId];
			badge.botName = botName.length ? botName : @"";
			badge.verificationDescription = verification.customDescription.text ?: @"";
			completion(badge);
		}];
}

- (void)botVerificationForUser:(int64_t)userId
					completion:(void (^)(TGEmojiBadge *))completion {
	if (!completion)
		return;
	__weak typeof(self) weakSelf = self;
	[self tdGetUserFullInfoWithUserId:userId completion:^(TDUserFullInfo *full, TDError *error) {
		if (error) {
			completion(nil);
			return;
		}
		[weakSelf iconForBotVerification:full.botVerification completion:completion];
	}];
}

- (void)botVerificationForChat:(int64_t)chatId
					completion:(void (^)(TGEmojiBadge *))completion {
	if (!completion)
		return;
	__weak typeof(self) weakSelf = self;
	[self tdGetChatWithChatId:chatId completion:^(TDChat *chat, TDError *error) {
		TDChatType *type = chat.type;
		if (error || type.kind != TDChatTypeKindChatTypeSupergroup) {
			completion(nil);
			return;
		}
		[weakSelf tdGetSupergroupFullInfoWithSupergroupId:((TDChatTypeSupergroup *)type).supergroupId
			completion:^(TDSupergroupFullInfo *full, TDError *fullError) {
				if (fullError) {
					completion(nil);
					return;
				}
				[weakSelf iconForBotVerification:full.botVerification completion:completion];
			}];
	}];
}

- (void)emojiStatusForUser:(int64_t)userId
				completion:(void (^)(TGEmojiBadge *))completion {
	if (!completion)
		return;
	__weak typeof(self) weakSelf = self;
	[self tdGetUserWithUserId:userId completion:^(TDUser *user, TDError *error) {
		if (error) {
			completion(nil);
			return;
		}
		[weakSelf iconForEmojiStatus:user.emojiStatus completion:completion];
	}];
}

- (void)emojiStatusForChat:(int64_t)chatId
				completion:(void (^)(TGEmojiBadge *))completion {
	if (!completion)
		return;
	__weak typeof(self) weakSelf = self;
	[self tdGetChatWithChatId:chatId completion:^(TDChat *chat, TDError *error) {
		if (error) {
			completion(nil);
			return;
		}
		[weakSelf iconForEmojiStatus:chat.emojiStatus completion:completion];
	}];
}

- (void)customEmojiIconsForIds:(NSArray<NSNumber *> *)ids
					completion:(void (^)(NSDictionary<NSNumber *, TGEmojiBadge *> *))completion {
	if (!completion)
		return;
	NSMutableArray<NSNumber *> *emojiIds = [NSMutableArray array];
	for (NSNumber *one in ids ?: @[]) {
		if (one.longLongValue)
			[emojiIds addObject:one];
	}
	if (!emojiIds.count) {
		completion(@{});
		return;
	}
	[self tdGetCustomEmojiStickersWithCustomEmojiIds:emojiIds completion:^(TDStickers *result, TDError *error) {
		NSMutableDictionary<NSNumber *, TGEmojiBadge *> *out = [NSMutableDictionary dictionary];
		for (TDSticker *sticker in result.stickers) {
			TDStickerFullType *fullType = sticker.fullType;
			if (fullType.kind != TDStickerFullTypeKindStickerFullTypeCustomEmoji)
				continue;
			int64_t emojiId = ((TDStickerFullTypeCustomEmoji *)fullType).customEmojiId;
			if (emojiId)
				out[@(emojiId)] = [TGEmojiBadge badgeWithCustomEmojiId:emojiId expires:0 giftTitle:nil sticker:sticker];
		}
		completion(out);
	}];
}

- (void)badgesForEmojiIds:(NSArray<NSNumber *> *)ids
			   completion:(void (^)(NSArray<TGEmojiBadge *> *))completion {
	if (!ids.count) {
		completion(@[]);
		return;
	}
	[self tdGetCustomEmojiStickersWithCustomEmojiIds:ids completion:^(TDStickers *result, TDError *error) {
		NSDictionary<NSNumber *, TDSticker *> *byId = TGUSStickersByCustomEmojiId(result);
		NSMutableArray<TGEmojiBadge *> *icons = [NSMutableArray array];
		for (NSNumber *emojiId in ids) {
			TDSticker *sticker = byId[emojiId];
			if (sticker)
				[icons addObject:[TGEmojiBadge badgeWithCustomEmojiId:emojiId.longLongValue
															  expires:0
															giftTitle:nil
															  sticker:sticker]];
		}
		completion(icons);
	}];
}

- (void)pickableEmojiStatusIconsWithCompletion:(void (^)(NSArray<TGEmojiBadge *> *))completion {
	if (!completion)
		return;
	__weak typeof(self) weakSelf = self;
	[self tdGetThemedEmojiStatusesWithCompletion:^(TDEmojiStatusCustomEmojis *themed, TDError *themedError) {
		[weakSelf tdGetRecentEmojiStatusesWithCompletion:^(TDEmojiStatuses *recent, TDError *recentError) {
			[weakSelf tdGetDefaultEmojiStatusesWithCompletion:^(TDEmojiStatusCustomEmojis *defaults, TDError *defaultError) {
				NSArray<NSNumber *> *ids = TGUserStatusMergePickableEmojiIds(themed.customEmojiIds,
					TGUSRecentCustomEmojiIds(recent), defaults.customEmojiIds, 40);
				[weakSelf badgesForEmojiIds:ids completion:completion];
			}];
		}];
	}];
}

- (void)pickableChatEmojiStatusIconsForChat:(int64_t)chatId
								  completion:(void (^)(NSArray<TGEmojiBadge *> *))completion {
	if (!completion)
		return;
	__weak typeof(self) weakSelf = self;
	[self tdGetThemedChatEmojiStatusesWithCompletion:^(TDEmojiStatusCustomEmojis *themed, TDError *themedError) {
		[weakSelf tdGetDefaultChatEmojiStatusesWithCompletion:^(TDEmojiStatusCustomEmojis *defaults, TDError *defaultError) {
			[weakSelf tdGetDisallowedChatEmojiStatusesWithCompletion:^(TDEmojiStatusCustomEmojis *disallowed, TDError *disallowedError) {
				NSSet<NSNumber *> *disallowedIds = [NSSet setWithArray:disallowed.customEmojiIds ?: @[]];
				NSMutableArray<NSNumber *> *ids = [NSMutableArray array];
				for (NSNumber *emojiId in TGUserStatusMergePickableEmojiIds(themed.customEmojiIds, @[],
						 defaults.customEmojiIds, 40)) {
					if (![disallowedIds containsObject:emojiId])
						[ids addObject:emojiId];
				}
				[weakSelf badgesForEmojiIds:ids completion:completion];
			}];
		}];
	}];
}

- (void)setMyEmojiStatusCustomEmojiId:(int64_t)customEmojiId
					   expirationDate:(int32_t)expirationDate
						   completion:(void (^)(BOOL, NSString *))completion {
	TDEmojiStatus *status = customEmojiId
		? [[TDEmojiStatus alloc] initWithType:[[TDEmojiStatusTypeCustomEmoji alloc] initWithCustomEmojiId:customEmojiId]
							   expirationDate:expirationDate]
		: nil;
	[self tdSetEmojiStatusWithEmojiStatus:status completion:^(TDOk *ok, TDError *error) {
		if (completion)
			completion(!error, TGUSErrorText(error));
	}];
}

- (void)setChatEmojiStatusCustomEmojiId:(int64_t)customEmojiId
						 expirationDate:(int32_t)expirationDate
								forChat:(int64_t)chatId
							 completion:(void (^)(BOOL, NSString *))completion {
	TDEmojiStatus *status = customEmojiId
		? [[TDEmojiStatus alloc] initWithType:[[TDEmojiStatusTypeCustomEmoji alloc] initWithCustomEmojiId:customEmojiId]
							   expirationDate:expirationDate]
		: nil;
	[self tdSetChatEmojiStatusWithChatId:chatId emojiStatus:status completion:^(TDOk *ok, TDError *error) {
		if (completion)
			completion(!error, TGUSErrorText(error));
	}];
}

#pragma mark - badges

- (void)badgesForUser:(int64_t)userId
		   completion:(void (^)(TGPeerBadges *))completion {
	if (!completion)
		return;
	[self tdGetUserWithUserId:userId completion:^(TDUser *user, TDError *error) {
		completion([TGPeerBadges badgesWithVerification:user.verificationStatus isPremium:user.isPremium]);
	}];
}

- (void)badgesForChat:(int64_t)chatId
		   completion:(void (^)(TGPeerBadges *))completion {
	if (!completion)
		return;
	__weak typeof(self) weakSelf = self;
	[self tdGetChatWithChatId:chatId completion:^(TDChat *chat, TDError *error) {
		TDChatType *type = chat.type;
		if (error) {
			completion([TGPeerBadges badgesWithVerification:nil isPremium:NO]);
			return;
		}
		if (type.kind == TDChatTypeKindChatTypeSupergroup) {
			[weakSelf tdGetSupergroupWithSupergroupId:((TDChatTypeSupergroup *)type).supergroupId
				completion:^(TDSupergroup *supergroup, TDError *supergroupError) {
					completion([TGPeerBadges badgesWithVerification:supergroup.verificationStatus isPremium:NO]);
				}];
			return;
		}
		if (type.kind == TDChatTypeKindChatTypePrivate || type.kind == TDChatTypeKindChatTypeSecret) {
			int64_t userId = type.kind == TDChatTypeKindChatTypePrivate
				? ((TDChatTypePrivate *)type).userId
				: ((TDChatTypeSecret *)type).userId;
			[weakSelf tdGetUserWithUserId:userId completion:^(TDUser *user, TDError *userError) {
				completion([TGPeerBadges badgesWithVerification:user.verificationStatus isPremium:user.isPremium]);
			}];
			return;
		}
		completion([TGPeerBadges badgesWithVerification:nil isPremium:NO]);
	}];
}

#pragma mark - accent colours

NSString *const TGAccentColorCatalogDidChangeNotification =
	@"TGAccentColorCatalogDidChangeNotification";

- (void)handleUpdateAccentColors:(NSDictionary *)update {
	TDUpdateAccentColors *typed = [TDUpdateAccentColors objectWithJSON:update];
	NSMutableDictionary *cache = TGAccentColorRGBCache();
	for (TDAccentColor *colour in typed.colors) {
		if (colour.lightThemeColors.count)
			cache[@(colour.identifier)] = colour.lightThemeColors[0];
	}
	NSArray *ids = typed.availableAccentColorIds;
	if (ids.count) {
		NSMutableArray *available = TGAccentColorAvailableIdsCache();
		[available removeAllObjects];
		[available addObjectsFromArray:ids];
	}
	[[NSNotificationCenter defaultCenter]
		postNotificationName:TGAccentColorCatalogDidChangeNotification
					  object:nil];
}

- (void)handleUpdateProfileAccentColors:(NSDictionary *)update {
	TDUpdateProfileAccentColors *typed = [TDUpdateProfileAccentColors objectWithJSON:update];
	NSMutableDictionary *cache = TGProfileAccentColorGradientCache();
	for (TDProfileAccentColor *colour in typed.colors) {
		NSArray<NSNumber *> *background = colour.lightThemeColors.backgroundColors;
		if (background.count < 1)
			continue;
		cache[@(colour.identifier)] =
			background.count >= 2 ? @[ background[0], background[1] ]
								  : @[ background[0], background[0] ];
	}
	NSArray *ids = typed.availableAccentColorIds;
	if (ids.count) {
		NSMutableArray *available = TGProfileAccentColorAvailableIdsCache();
		[available removeAllObjects];
		[available addObjectsFromArray:ids];
	}
	[[NSNotificationCenter defaultCenter]
		postNotificationName:TGAccentColorCatalogDidChangeNotification
					  object:nil];
}

+ (NSNumber *)rgbForAccentColorId:(NSInteger)colorId {
	NSNumber *pushed = TGAccentColorRGBCache()[@(colorId)];
	if (pushed)
		return pushed;
	static const NSInteger builtIn[7] = {
		0xCC5049, 0xD67722, 0x955CDB, 0x40A920, 0x309EBA, 0x368AD1, 0xC7508B};
	NSInteger index = colorId < 0 ? 0 : colorId % 7;
	return @(builtIn[index]);
}

- (NSNumber *)cachedAccentRgbForSenderId:(int64_t)senderId {
	NSDictionary *record = self.userRecordsById[@(senderId)];
	id accentId = [record isKindOfClass:NSDictionary.class] ? record[@"accent_color_id"] : nil;
	if (![accentId isKindOfClass:NSNumber.class])
		return nil;
	return [TGClient rgbForAccentColorId:[accentId integerValue]];
}

+ (NSArray *)profileGradientForColorId:(NSInteger)colorId {
	if (colorId < 0)
		return nil;
	NSArray *pushed = TGProfileAccentColorGradientCache()[@(colorId)];
	if (pushed.count == 2)
		return pushed;
	static const NSInteger tops[7] = {
		0xE15052, 0xE0802B, 0xA05FF3, 0x27A910, 0x27ACCE, 0x3391D4, 0xDD4371};
	static const NSInteger bottoms[7] = {
		0xF41C2F, 0xFAC534, 0xF48FFF, 0xA7DC57, 0x82E8D6, 0x7DD3F0, 0xF9BFC8};
	NSInteger index = colorId % 7;
	return @[ @(tops[index]), @(bottoms[index]) ];
}

+ (NSArray *)pickableAccentColorIds {
	NSArray *pushed = TGAccentColorAvailableIdsCache();
	if (pushed.count)
		return pushed;
	return @[ @0, @1, @2, @3, @4, @5, @6 ];
}

+ (NSArray *)pickableProfileAccentColorIds {
	NSArray *pushed = TGProfileAccentColorAvailableIdsCache();
	if (pushed.count)
		return pushed;
	return @[ @0, @1, @2, @3, @4, @5, @6 ];
}

- (void)accentColorsForChat:(int64_t)chatId
				 completion:(void (^)(TDChat *))completion {
	if (!completion)
		return;
	[self tdGetChatWithChatId:chatId completion:^(TDChat *chat, TDError *error) {
		completion(error ? nil : chat);
	}];
}

- (void)myAccentColorsWithCompletion:(void (^)(TDUser *))completion {
	if (!completion)
		return;
	[self tdGetMeWithCompletion:^(TDUser *me, TDError *error) {
		completion(error ? nil : me);
	}];
}

- (void)setMyAccentColorId:(NSInteger)colorId
	backgroundCustomEmojiId:(int64_t)customEmojiId
				 completion:(void (^)(BOOL))completion {
	[self tdSetAccentColorWithAccentColorId:(int32_t)colorId backgroundCustomEmojiId:customEmojiId
								 completion:^(TDOk *ok, TDError *error) {
									 if (completion)
										 completion(!error);
								 }];
}

- (void)setMyProfileAccentColorId:(NSInteger)colorId
		  backgroundCustomEmojiId:(int64_t)customEmojiId
					   completion:(void (^)(BOOL))completion {
	[self tdSetProfileAccentColorWithProfileAccentColorId:(int32_t)colorId
						   profileBackgroundCustomEmojiId:customEmojiId
											   completion:^(TDOk *ok, TDError *error) {
												   if (completion)
													   completion(!error);
											   }];
}

- (void)setChatAccentColorId:(NSInteger)colorId
	 backgroundCustomEmojiId:(int64_t)customEmojiId
					 forChat:(int64_t)chatId
				  completion:(void (^)(BOOL))completion {
	[self tdSetChatAccentColorWithChatId:chatId accentColorId:(int32_t)colorId
				 backgroundCustomEmojiId:customEmojiId
							  completion:^(TDOk *ok, TDError *error) {
								  if (completion)
									  completion(!error);
							  }];
}

- (void)setChatProfileAccentColorId:(NSInteger)colorId
			backgroundCustomEmojiId:(int64_t)customEmojiId
							forChat:(int64_t)chatId
						 completion:(void (^)(BOOL))completion {
	[self tdSetChatProfileAccentColorWithChatId:chatId profileAccentColorId:(int32_t)colorId
				 profileBackgroundCustomEmojiId:customEmojiId
									 completion:^(TDOk *ok, TDError *error) {
										 if (completion)
											 completion(!error);
									 }];
}

#pragma mark - account switch

- (void)resetUserStatusCachesForAccountSwitch {
	[TGUSOnlineCache() removeAllObjects];
	[TGAccentColorRGBCache() removeAllObjects];
	[TGAccentColorAvailableIdsCache() removeAllObjects];
	[TGProfileAccentColorGradientCache() removeAllObjects];
	[TGProfileAccentColorAvailableIdsCache() removeAllObjects];
}

@end
