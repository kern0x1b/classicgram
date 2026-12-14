#import "TGInviteLinksFields.h"
#import "TDLib.h"

NSString *TGInviteLinksLinkKey(TDChatInviteLink *link) {
	return [@"link:" stringByAppendingString:link.inviteLink ?: @""];
}

NSString *TGInviteLinksRequestKey(TDChatJoinRequest *request) {
	return [NSString stringWithFormat:@"request:%lld", (long long)request.userId];
}

NSString *TGInviteLinksRowKey(NSDictionary *row) {
	id link = [row isKindOfClass:[NSDictionary class]] ? row[@"link"] : nil;
	if ([link isKindOfClass:TDChatInviteLink.class])
		return TGInviteLinksLinkKey(link);
	id request = [row isKindOfClass:[NSDictionary class]] ? row[@"request"] : nil;
	if ([request isKindOfClass:TDChatJoinRequest.class])
		return TGInviteLinksRequestKey(request);
	id action = [row isKindOfClass:[NSDictionary class]] ? row[@"action"] : nil;
	if ([action isKindOfClass:NSString.class])
		return [@"action:" stringByAppendingString:action];
	return TGInviteLinksRowTitle(row) ?: @"";
}

NSString *TGInviteLinksRowTitle(NSDictionary *row) {
	id value = [row isKindOfClass:[NSDictionary class]] ? row[@"title"] : nil;
	return [value isKindOfClass:[NSString class]] ? value : nil;
}

NSString *TGInviteLinksRowSubtitle(NSDictionary *row) {
	id value = [row isKindOfClass:[NSDictionary class]] ? row[@"subtitle"] : nil;
	return [value isKindOfClass:[NSString class]] ? value : nil;
}

id TGInviteLinksRowImage(NSDictionary *row) {
	return [row isKindOfClass:[NSDictionary class]] ? row[@"image"] : nil;
}

NSString *TGInviteLinksRowRemoveTitle(NSDictionary *row) {
	id value = [row isKindOfClass:[NSDictionary class]] ? row[@"removeTitle"] : nil;
	return [value isKindOfClass:[NSString class]] ? value : nil;
}

static BOOL TGInviteLinksRowKindIs(NSDictionary *row, NSString *kind) {
	id value = [row isKindOfClass:[NSDictionary class]] ? row[@"kind"] : nil;
	return [value isKindOfClass:[NSString class]] && [value isEqualToString:kind];
}

BOOL TGInviteLinksRowIsAction(NSDictionary *row) {
	return TGInviteLinksRowKindIs(row, @"action");
}

BOOL TGInviteLinksRowIsRequest(NSDictionary *row) {
	return TGInviteLinksRowKindIs(row, @"request");
}

BOOL TGInviteLinksRowIsRequestPlain(NSDictionary *row) {
	return TGInviteLinksRowKindIs(row, @"requestPlain");
}

BOOL TGInviteLinksRowIsLink(NSDictionary *row) {
	return TGInviteLinksRowKindIs(row, @"link");
}

BOOL TGInviteLinksRowIsLinkPlain(NSDictionary *row) {
	return TGInviteLinksRowKindIs(row, @"linkPlain");
}

BOOL TGInviteLinksRowIsDestructive(NSDictionary *row) {
	return TGInviteLinksRowKindIs(row, @"destructive");
}
