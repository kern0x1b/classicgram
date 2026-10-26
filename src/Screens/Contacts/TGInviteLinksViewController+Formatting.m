#import "TGInviteLinksViewController.h"
#import "TGDateUtils.h"
#import "TGInviteLinksViewControllerInternal.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGHexColour.h"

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

- (NSString *)titleForLink:(NSDictionary *)link {
	NSString *name = link[@"name"];
	if ([name isKindOfClass:[NSString class]] && name.length)
		return name;
	return [self shortLink:link[@"link"]];
}

- (NSString *)dateText:(long long)stamp {
	if (stamp <= 0)
		return @"";
	return [TGDateUtils stringForShortDate:(int)stamp];
}

- (NSString *)subtitleForLink:(NSDictionary *)link revoked:(BOOL)revoked {
	NSMutableArray *parts = [NSMutableArray array];

	int64_t starCount = [link[@"subscriptionStarCount"] longLongValue];
	if (starCount > 0)
		[parts addObject:TGStr_InviteLink_SubscriptionStarsPerMonth((NSInteger)starCount)];

	NSInteger members = [link[@"memberCount"] integerValue];
	NSInteger limit = [link[@"memberLimit"] integerValue];
	if (limit > 0)
		[parts addObject:TGStr_InviteLink_MembersJoinedOfLimit((int)members, (int)limit)];
	else
		[parts addObject:TGStr_InviteLink_PeopleJoinedShort(members)];

	NSInteger pending = [link[@"pendingRequests"] integerValue];
	if (pending > 0)
		[parts addObject:TGStr_MemberRequests_PeopleRequestedShort(pending)];

	if (revoked) {
		[parts addObject:TGStr_InviteLink_Revoked()];
	} else {
		long long expires = [link[@"expirationDate"] longLongValue];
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

#pragma mark - captions

- (UIColor *)captionColour {
	return TGColourFromHex(0x697487);
}

- (UILabel *)captionLabel {
	UILabel *label = [[UILabel alloc] init];
	label.backgroundColor = [UIColor clearColor];
	label.font = [UIFont systemFontOfSize:14];
	label.textColor = [self captionColour];
	label.shadowColor = TGColourFromHex(0xdae0e8);
	label.shadowOffset = CGSizeMake(0, 1);
	return label;
}

- (NSString *)headerTitleForSection:(NSInteger)section {
	NSInteger kind = [self kindOfSection:section];
	if (kind == kInviteSectionPrimary)
		return TGStr_InviteLink_InviteLink();
	if (kind == kInviteSectionRequests) {
		NSString *base = TGStr_MemberRequests_Title();
		return self.requestTotal > (NSInteger)self.requests.count
			? [NSString stringWithFormat:@"%@ (%d)", base, (int)self.requestTotal]
			: base;
	}
	if (kind == kInviteSectionLinks)
		return TGStr_InviteLink_AdditionalLinks();
	if (kind == kInviteSectionRevoked)
		return TGStr_InviteLink_RevokedLinks();
	return nil;
}

- (NSString *)footerTitleForSection:(NSInteger)section {
	NSInteger kind = [self kindOfSection:section];
	if (kind == kInviteSectionPrimary) {
		if (!self.loaded)
			return TGStr_Channel_NotificationLoading();
		if (self.failed)
			return TGStr_InviteLink_LoadFailedFooter();
		if (!self.primaryLink.length)
			return TGStr_InviteLink_NoLinkFooter();
		if (!self.canManage)
			return TGStr_InviteLink_PrimaryFooterViewOnly();
		return TGStr_InviteLink_PrimaryFooterManage();
	}
	if (kind == kInviteSectionRequests)
		return self.canManage
			? TGStr_InviteLink_RequestsFooterManage()
			: TGStr_InviteLink_RequestsFooterViewOnly();
	if (kind == kInviteSectionLinks) {
		if (!self.loaded)
			return nil;
		if (!self.canManage)
			return self.links.count ? TGStr_InviteLink_LinksFooterViewOnly() : nil;
		if (!self.links.count)
			return TGStr_InviteLink_NoAdditionalLinksFooter();
		return TGStr_InviteLink_LinksFooterManage();
	}
	if (kind == kInviteSectionRevoked)
		return TGStr_InviteLink_RevokedFooter();
	return nil;
}

@end
