#import "TGDebugScheme.h"

NSString *TGDebugURLScheme(void) {
	return TGDebugURLSchemeFromURLTypes([[NSBundle mainBundle] objectForInfoDictionaryKey:@"CFBundleURLTypes"]);
}

NSString *TGDebugURLSchemeFromURLTypes(NSArray *urlTypes) {
	for (NSDictionary *type in urlTypes) {
		if (![type[@"CFBundleURLName"] isEqualToString:@"com.kern0x1b.telegram.devrun"])
			continue;
		NSArray *schemes = type[@"CFBundleURLSchemes"];
		return [schemes isKindOfClass:NSArray.class] ? schemes.firstObject : nil;
	}
	return nil;
}
