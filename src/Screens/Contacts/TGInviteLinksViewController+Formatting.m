#import "TGInviteLinksViewController.h"
#import "TGDateUtils.h"
#import "TGInviteLinksViewControllerInternal.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TDLib.h"

@implementation TGInviteLinksViewController (Formatting)

#pragma mark - formatting

- (NSString *)shortLink:(NSString *)link {
	if (![link isKindOfClass:[NSString class]] || !link.length)
		return @"";
	NSString *text = link;
	NSRange scheme = [text rangeOfString:@"://"];
	if (scheme.location != NSNotFound)
		text = [text substringFromIndex:scheme.location + scheme.length];
	return text;
}

- (NSString *)titleForLink:(TDChatInviteLink *)link {
	if (link.name.length)
		return link.name;
	return [self shortLink:link.inviteLink];
}

- (NSString *)dateText:(long long)stamp {
	if (stamp <= 0)
		return @"";
	return [TGDateUtils stringForShortDate:(int)stamp];
}

- (NSString *)subtitleForLink:(TDChatInviteLink *)link revoked:(BOOL)revoked {
	NSMutableArray *parts = [NSMutableArray array];

	int64_t starCount = link.subscriptionPricing.starCount;
	if (starCount > 0)
		[parts addObject:TGStr_InviteLink_SubscriptionStarsPerMonth((NSInteger)starCount)];

	NSInteger members = link.memberCount;
	NSInteger limit = link.memberLimit;
	if (limit > 0)
		[parts addObject:TGStr_InviteLink_MembersJoinedOfLimit((int)members, (int)limit)];
	else
		[parts addObject:TGStr_InviteLink_PeopleJoinedShort(members)];

	NSInteger pending = link.pendingJoinRequestCount;
	if (pending > 0)
		[parts addObject:TGStr_MemberRequests_PeopleRequestedShort(pending)];

	if (revoked) {
		[parts addObject:TGStr_InviteLink_Revoked()];
	} else {
		long long expires = link.expirationDate;
		if (expires > 0) {
			NSTimeInterval left = (NSTimeInterval)expires - [[NSDate date] timeIntervalSince1970];
			if (left <= 0) {
				[parts addObject:TGStr_InviteLink_Expired()];
			} else if (left < 60 * 60 * 24) {
				long long remaining = (long long)left;
				NSString *duration = left < 60 * 60
					? TGStr_Call_ShortMinutes((NSInteger)((remaining + 59) / 60))
					: TGStr_Map_ETAHours((NSInteger)((remaining + 3599) / 3600));
				[parts addObject:TGStr_InviteLink_ExpiresIn(duration)];
			} else {
				[parts addObject:TGStr_InviteLink_ExpiresOn([self dateText:expires])];
			}
		}
	}
	return [parts componentsJoinedByString:@" - "];
}

- (NSString *)subtitleForRequest:(NSDictionary *)request {
	NSString *bio = request[@"bio"];
	if ([bio isKindOfClass:[NSString class]] && bio.length)
		return bio;
	NSString *date = [self dateText:[request[@"date"] longLongValue]];
	if (date.length)
		return TGStr_InviteLink_RequestedOn(date);
	return TGStr_InviteLink_WantsToJoin();
}

@end
