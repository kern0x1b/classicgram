#import "TGInviteLinksFields.h"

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
