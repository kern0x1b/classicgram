#import "TGConnectedWebsitesItem.h"

@implementation TGConnectedWebsitesItem

- (instancetype)initWithSiteId:(int64_t)siteId
					 titleText:(NSString *)titleText
					detailText:(NSString *)detailText {
	self = [super init];
	if (!self)
		return nil;

	_siteId = siteId;
	_titleText = [titleText copy];
	_detailText = [detailText copy];

	return self;
}

@end
