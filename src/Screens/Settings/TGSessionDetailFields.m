#import "TGSessionDetailFields.h"

static NSString *TGSessionDetailString(id value) {
	return [value isKindOfClass:[NSString class]] ? value : nil;
}

NSString *TGSessionDetailIdentifier(id model) {
	return TGSessionDetailString([model objectForKey:@"identifier"]) ?: @"";
}

NSString *TGSessionDetailTitle(id model) {
	return TGSessionDetailString([model objectForKey:@"title"]) ?: @"";
}

NSString *TGSessionDetailDetail(id model) {
	return TGSessionDetailString([model objectForKey:@"detail"]);
}
