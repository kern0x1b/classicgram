#import "TGConnectedWebsitesItemBuilder.h"
#import "TGDateUtils.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TDLib.h"

static NSString *TGConnectedWebsitesDateText(long long stamp) {
	if (stamp <= 0)
		return nil;
	return [TGDateUtils stringForFullDate:(int)stamp];
}

@implementation TGConnectedWebsitesItemBuilder

+ (TGConnectedWebsitesItem *)itemFromSite:(TDConnectedWebsite *)site botName:(NSString *)botName {
	NSString *titleText = botName.length ? botName : (site.domainName.length ? site.domainName : TGStr_Privacy_Website());

	NSMutableArray *firstLine = [NSMutableArray array];
	for (NSString *value in @[ site.domainName, site.browser, site.platform ]) {
		if (value.length)
			[firstLine addObject:value];
	}
	NSMutableArray *secondLine = [NSMutableArray array];
	for (NSString *value in @[ site.ipAddress, site.location ]) {
		if (value.length)
			[secondLine addObject:value];
	}
	NSString *loginDateText = TGConnectedWebsitesDateText(site.logInDate);
	if (loginDateText.length)
		[secondLine addObject:[NSString stringWithFormat:@"%@ %@",
				TGStr_AuthSessions_LoggedInAt(), loginDateText]];
	NSString *lastActiveText = TGConnectedWebsitesDateText(site.lastActiveDate);
	if (lastActiveText.length)
		[secondLine addObject:[NSString stringWithFormat:@"%@ %@",
				TGStr_AuthSessions_LastActiveAt(), lastActiveText]];
	NSMutableArray *lines = [NSMutableArray array];
	if (firstLine.count)
		[lines addObject:[firstLine componentsJoinedByString:@", "]];
	if (secondLine.count)
		[lines addObject:[secondLine componentsJoinedByString:@", "]];
	NSString *detailText = [lines componentsJoinedByString:@"\n"];

	return [[TGConnectedWebsitesItem alloc] initWithSiteId:site.identifier
												 titleText:titleText
												detailText:detailText];
}

@end
