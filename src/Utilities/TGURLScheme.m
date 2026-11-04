#import "TGURLScheme.h"

BOOL TGURLSchemeIsWeb(NSString *scheme) {
	NSString *lowered = scheme.lowercaseString;
	return [lowered isEqualToString:@"http"] || [lowered isEqualToString:@"https"];
}
