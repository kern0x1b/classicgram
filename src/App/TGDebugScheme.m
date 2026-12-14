#import "TGDebugScheme.h"

NSString *TGDebugURLScheme(void) {
	for (NSDictionary *type in [[NSBundle mainBundle] objectForInfoDictionaryKey:@"CFBundleURLTypes"]) {
		if (![type[@"CFBundleURLName"] isEqualToString:@"com.kern0x1b.telegram.devrun"])
			continue;
		return [type[@"CFBundleURLSchemes"] firstObject];
	}
	return nil;
}
