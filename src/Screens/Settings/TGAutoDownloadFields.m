#import "TGAutoDownloadFields.h"
#import "TGAutoDownloadPresets.h"

NSString *TGAutoDownloadNetworkKind(id kind) {
	return [kind isKindOfClass:[NSString class]] ? kind : nil;
}

NSString *TGAutoDownloadNetworkTitle(id kind) {
	if (![kind isKindOfClass:[NSString class]])
		return nil;
	NSArray *kinds = [TGAutoDownloadPresets networkKinds];
	NSUInteger index = [kinds indexOfObject:kind];
	NSArray *titles = [TGAutoDownloadPresets networkTitles];
	return index < titles.count ? [titles objectAtIndex:index] : nil;
}

NSString *TGAutoDownloadNetworkDetail(id kind) {
	if (![kind isKindOfClass:[NSString class]])
		return nil;
	return [TGAutoDownloadPresets detailForNetwork:kind];
}
