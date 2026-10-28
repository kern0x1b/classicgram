#import "TGDownloadsUpdate.h"
#import "TGFlattenValues.h"
#import "TDUpdate.h"

static NSNumber *TGDownloadsNumber(id value) {
	if ([value isKindOfClass:[NSNumber class]])
		return value;
	if ([value isKindOfClass:[NSString class]])
		return [NSNumber numberWithLongLong:TGFlattenLongLong((NSString *)value)];
	return [NSNumber numberWithLongLong:0];
}

NSDictionary *TGDownloadsSummaryFromUpdate(NSDictionary *update) {
	if (![update isKindOfClass:[NSDictionary class]])
		return nil;
	if (TDUpdateKindForTypeName(TGFlattenDictOf(update)[@"@type"]) != TDUpdateKindUpdateFileDownloads)
		return nil;
	return @{
		@"totalSize" : TGDownloadsNumber(TGFlattenDictOf(update)[@"total_size"]),
		@"totalCount" : TGDownloadsNumber(TGFlattenDictOf(update)[@"total_count"]),
		@"downloadedSize" : TGDownloadsNumber(TGFlattenDictOf(update)[@"downloaded_size"]),
	};
}
