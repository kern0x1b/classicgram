#import "TGStarsListFields.h"

static NSString *TGStarsListText(id value) {
	if (![value isKindOfClass:[NSString class]] || ![value length])
		return nil;
	return value;
}

NSString *TGStarsListTitle(id row) {
	NSString *title = TGStarsListText([row objectForKey:@"title"]);
	return title ? title : @"";
}

NSString *TGStarsListSubtitle(id row) {
	return TGStarsListText([row objectForKey:@"subtitle"]);
}

NSString *TGStarsListValue(id row) {
	return TGStarsListText([row objectForKey:@"value"]);
}

NSString *TGStarsListBadge(id row) {
	return TGStarsListText([row objectForKey:@"badge"]);
}

BOOL TGStarsListDestructive(id row) {
	return [[row objectForKey:@"destructive"] boolValue];
}

BOOL TGStarsListIsBadge(id row) {
	return TGStarsListBadge(row) != nil;
}

BOOL TGStarsListIsSubtitle(id row) {
	return TGStarsListBadge(row) == nil && TGStarsListSubtitle(row) != nil;
}

BOOL TGStarsListIsValueAction(id row) {
	return TGStarsListBadge(row) == nil && TGStarsListSubtitle(row) == nil
		&& [row objectForKey:@"block"] != nil && TGStarsListValue(row) != nil;
}

BOOL TGStarsListIsDisclosure(id row) {
	return TGStarsListBadge(row) == nil && TGStarsListSubtitle(row) == nil
		&& [row objectForKey:@"block"] != nil && TGStarsListValue(row) == nil;
}

BOOL TGStarsListIsValuePlain(id row) {
	return TGStarsListBadge(row) == nil && TGStarsListSubtitle(row) == nil
		&& [row objectForKey:@"block"] == nil;
}
