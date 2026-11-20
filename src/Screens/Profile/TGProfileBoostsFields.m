#import "TGProfileBoostsFields.h"

static NSString *TGProfileBoostsString(id value) {
	return [value isKindOfClass:[NSString class]] ? value : nil;
}

NSString *TGProfileBoostsIdentifier(id model) {
	return TGProfileBoostsString([model objectForKey:@"identifier"]) ?: @"";
}

NSString *TGProfileBoostsTitle(id model) {
	return TGProfileBoostsString([model objectForKey:@"title"]) ?: @"";
}

NSString *TGProfileBoostsDetail(id model) {
	return TGProfileBoostsString([model objectForKey:@"detail"]);
}

BOOL TGProfileBoostsHasAction(id model) {
	return [[model objectForKey:@"hasAction"] boolValue];
}

BOOL TGProfileBoostsIsPlain(id model) {
	return !TGProfileBoostsHasAction(model);
}
