#import "TGUserStatusDerivation.h"
#import "TGDecodeFault.h"
#import "TDObject+Decode.h"
#import "TDLib.h"
#import "TGLocalization.h"
#import "TGStrings.h"

static NSString *TGUserStatusLastSeenText(int32_t wasOnline) {
	if (wasOnline <= 0)
		return TGStr_LastSeen_ALongTimeAgo();

	static NSCalendar *cal = nil;
	static NSDateFormatter *timeFmt = nil;
	static NSDateFormatter *dayFmt = nil;
	static NSDateFormatter *dateFmt = nil;
	static NSMutableDictionary *phrases = nil;
	static NSDate *phrasesExpire = nil;
	if (!cal) {
		cal = [NSCalendar currentCalendar];
		timeFmt = [NSDateFormatter new];
		timeFmt.dateFormat = @"HH:mm";
		dayFmt = [NSDateFormatter new];
		dayFmt.dateFormat = @"EEEE";
		dateFmt = [NSDateFormatter new];
		dateFmt.dateFormat = @"dd.MM.yyyy";
		phrases = [NSMutableDictionary dictionary];
	}

	NSDate *now = [NSDate date];
	if (!phrasesExpire || [now compare:phrasesExpire] != NSOrderedAscending) {
		NSDate *midnight = [cal dateFromComponents:
				[cal components:NSCalendarUnitYear | NSCalendarUnitMonth | NSCalendarUnitDay fromDate:now]];
		NSDateComponents *oneDay = [[NSDateComponents alloc] init];
		oneDay.day = 1;
		phrasesExpire = [cal dateByAddingComponents:oneDay toDate:midnight options:0];
		[phrases removeAllObjects];
	}
	NSString *remembered = phrases[@(wasOnline)];
	if (remembered)
		return remembered;

	NSDate *date = [NSDate dateWithTimeIntervalSince1970:wasOnline];
	NSString *time = [timeFmt stringFromDate:date];
	NSUInteger dayUnits = NSCalendarUnitYear | NSCalendarUnitMonth | NSCalendarUnitDay;
	NSDate *dateOnly = [cal dateFromComponents:[cal components:dayUnits fromDate:date]];
	NSDate *nowOnly = [cal dateFromComponents:[cal components:dayUnits fromDate:now]];
	NSInteger dayDelta = [cal components:NSCalendarUnitDay fromDate:dateOnly toDate:nowOnly options:0].day;

	NSString *text;
	if (dayDelta <= 0)
		text = TGStr_LastSeen_TodayAt(time);
	else if (dayDelta == 1)
		text = TGStr_LastSeen_YesterdayAt(time);
	else if (dayDelta < 7)
		text = TGStr_Presence_LastSeenOnWeekdayAt([dayFmt stringFromDate:date], time);
	else
		text = TGStr_Presence_LastSeenOnDateAt([dateFmt stringFromDate:date], time);
	phrases[@(wasOnline)] = text;
	return text;
}

@implementation TGUserPresence

+ (instancetype)presenceForStatus:(TDUserStatus *)status {
	TGUserPresence *info = [[self alloc] init];
	info->_text = @"";
	if (!status) {
		NSLog(@"TGUserPresence: no status supplied");
		return info;
	}
	switch (status.kind) {
		case TDUserStatusKindUserStatusOnline:
			info->_text = TGStr_Presence_online();
			info->_isOnline = YES;
			info->_rank = 4000000000LL;
			info->_expires = ((TDUserStatusOnline *)status).expires;
			break;
		case TDUserStatusKindUserStatusOffline:
			info->_wasOnline = ((TDUserStatusOffline *)status).wasOnline;
			info->_text = TGUserStatusLastSeenText(info->_wasOnline);
			info->_rank = info->_wasOnline;
			break;
		case TDUserStatusKindUserStatusRecently:
			info->_text = TGStr_LastSeen_Lately();
			info->_rank = 3;
			info->_isApproximate = YES;
			info->_hiddenByMyPrivacy = ((TDUserStatusRecently *)status).byMyPrivacySettings;
			break;
		case TDUserStatusKindUserStatusLastWeek:
			info->_text = TGStr_LastSeen_WithinAWeek();
			info->_rank = 2;
			info->_isApproximate = YES;
			info->_hiddenByMyPrivacy = ((TDUserStatusLastWeek *)status).byMyPrivacySettings;
			break;
		case TDUserStatusKindUserStatusLastMonth:
			info->_text = TGStr_LastSeen_WithinAMonth();
			info->_rank = 1;
			info->_isApproximate = YES;
			info->_hiddenByMyPrivacy = ((TDUserStatusLastMonth *)status).byMyPrivacySettings;
			break;
		case TDUserStatusKindUserStatusEmpty:
			info->_text = TGStr_LastSeen_ALongTimeAgo();
			break;
		case TDUserStatusKindUnknown:
			NSLog(@"TGUserPresence: unsupported status type");
			break;
	}
	return info;
}

- (NSString *)hiddenHint {
	if (!self.isApproximate)
		return nil;
	return self.hiddenByMyPrivacy
		? TGStr_Profile_LastSeenHiddenByYourPrivacy()
		: TGStr_Profile_LastSeenHiddenByTheirPrivacy();
}

@end

@implementation TGPeerBadges

+ (instancetype)badgesWithVerification:(TDVerificationStatus *)verification isPremium:(BOOL)isPremium {
	return [self badgesWithVerified:verification.isVerified
							   scam:verification.isScam
							   fake:verification.isFake
							premium:isPremium];
}

+ (instancetype)badgesWithVerified:(BOOL)isVerified scam:(BOOL)isScam fake:(BOOL)isFake premium:(BOOL)isPremium {
	TGPeerBadges *badges = [[self alloc] init];
	badges->_isVerified = isVerified;
	badges->_isScam = isScam;
	badges->_isFake = isFake;
	badges->_isPremium = isPremium;
	return badges;
}

@end

int64_t TGEmojiStatusCustomEmojiId(TDEmojiStatus *status) {
	TDEmojiStatusType *type = status.type;
	if (type.kind == TDEmojiStatusTypeKindEmojiStatusTypeCustomEmoji)
		return ((TDEmojiStatusTypeCustomEmoji *)type).customEmojiId;
	if (type.kind == TDEmojiStatusTypeKindEmojiStatusTypeUpgradedGift)
		return ((TDEmojiStatusTypeUpgradedGift *)type).modelCustomEmojiId;
	return 0;
}

NSString *TGEmojiStatusGiftTitle(TDEmojiStatus *status) {
	TDEmojiStatusType *type = status.type;
	if (type.kind != TDEmojiStatusTypeKindEmojiStatusTypeUpgradedGift)
		return nil;
	return ((TDEmojiStatusTypeUpgradedGift *)type).giftTitle;
}

NSArray<NSNumber *> *TGEmojiStatusesCustomEmojiIds(TDEmojiStatuses *statuses) {
	NSMutableArray<NSNumber *> *ids = [NSMutableArray array];
	for (TDEmojiStatus *status in statuses.emojiStatuses) {
		if (status.type.kind == TDEmojiStatusTypeKindEmojiStatusTypeCustomEmoji)
			[ids addObject:@(((TDEmojiStatusTypeCustomEmoji *)status.type).customEmojiId)];
	}
	return ids;
}

TDEmojiStatus *TGEmojiStatusForCustomEmoji(int64_t customEmojiId, int32_t expirationDate) {
	if (customEmojiId == 0)
		return nil;
	return [[TDEmojiStatus alloc] initWithType:[[TDEmojiStatusTypeCustomEmoji alloc] initWithCustomEmojiId:customEmojiId]
								expirationDate:expirationDate];
}

NSArray<NSNumber *> *TGUserStatusMergePickableEmojiIds(NSArray<NSNumber *> *themedIds,
	NSArray<NSNumber *> *recentIds,
	NSArray<NSNumber *> *defaultIds,
	NSUInteger cap) {
	NSMutableArray<NSNumber *> *ids = [NSMutableArray array];
	for (NSArray<NSNumber *> *tier in @[ themedIds ?: @[], recentIds ?: @[], defaultIds ?: @[] ]) {
		for (NSNumber *emojiId in tier) {
			if (emojiId.longLongValue && ![ids containsObject:emojiId])
				[ids addObject:emojiId];
		}
	}
	if (cap && ids.count > cap)
		[ids removeObjectsInRange:NSMakeRange(cap, ids.count - cap)];
	return ids;
}

NSDictionary *TGUserStatusInfo(NSDictionary *status) {
	TGUserPresence *presence = [TGUserPresence presenceForStatus:[TDUserStatus decodeJSON:status source:TGDecodeSourceUpdate]];
	return @{
		@"isOnline" : @(presence.isOnline),
		@"text" : presence.text,
		@"rank" : @(presence.rank),
		@"expires" : @(presence.expires),
	};
}
