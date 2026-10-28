#import "TGSessionText.h"

NSString *TGSessionApplicationText(NSString *applicationName, NSString *applicationVersion) {
	if (!applicationName.length)
		return @"";
	if (!applicationVersion.length)
		return applicationName;
	return [NSString stringWithFormat:@"%@ %@", applicationName, applicationVersion];
}

NSString *TGSessionPlatformText(NSString *platform, NSString *systemVersion) {
	NSString *combined = [[platform stringByAppendingString:@" "] stringByAppendingString:systemVersion];
	return [combined stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
}
