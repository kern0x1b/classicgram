#import "TGStorageDownloadsItemBuilder.h"
#import "TGStorageDownloadsCellCatalogue.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGByteFormat.h"

@implementation TGStorageDownloadsItemBuilder

+ (TGStorageDownloadsItem *)itemWithKind:(TGStorageDownloadsRowKind)kind
							   titleText:(NSString *)titleText
							  detailText:(NSString *)detailText {
	return [[TGStorageDownloadsItem alloc]
		   initWithKind:kind
		reuseIdentifier:[TGStorageDownloadsCellCatalogue reuseIdentifierForKind:kind]
			  cellClass:[TGStorageDownloadsCellCatalogue cellClassForKind:kind]
			  titleText:titleText
			 detailText:detailText];
}

+ (TGStorageDownloadsItem *)itemForClearRow {
	return [self itemWithKind:TGStorageDownloadsRowKindClear
					titleText:TGStr_DownloadList_ClearDownloadList()
				   detailText:nil];
}

+ (TGStorageDownloadsItem *)itemForLoadingRow {
	return [self itemWithKind:TGStorageDownloadsRowKindLoading
					titleText:TGStr_Channel_NotificationLoading()
				   detailText:nil];
}

+ (TGStorageDownloadsItem *)itemForEmptyRow {
	return [self itemWithKind:TGStorageDownloadsRowKindEmpty
					titleText:TGStr_Storage_NothingDownloaded()
				   detailText:nil];
}

+ (TGStorageDownloadsItem *)itemForMoreRowLoading:(BOOL)loading {
	NSString *titleText = loading
		? TGStr_Channel_NotificationLoading()
		: TGStr_Chat_RichText_ShowMore();
	return [self itemWithKind:TGStorageDownloadsRowKindMore titleText:titleText detailText:nil];
}

+ (NSString *)titleForEntry:(NSDictionary *)entry suggestedNames:(NSDictionary *)suggestedNames {
	NSString *name = [entry objectForKey:@"name"];
	if ([name isKindOfClass:[NSString class]] && name.length)
		return name;
	NSString *suggested = [suggestedNames objectForKey:[entry objectForKey:@"fileId"]];
	if (suggested.length)
		return suggested;
	return TGStr_Storage_FileNumbered([[entry objectForKey:@"fileId"] longLongValue]);
}

+ (NSString *)detailForEntry:(NSDictionary *)entry {
	long long size = [[entry objectForKey:@"size"] longLongValue];
	long long done = [[entry objectForKey:@"downloaded"] longLongValue];
	BOOL complete = [[entry objectForKey:@"isComplete"] boolValue];
	BOOL paused = [[entry objectForKey:@"isPaused"] boolValue];
	if (complete)
		return size > 0 ? TGMediaFormatBytes(size) : TGStr_Storage_Downloaded();
	NSString *progress = size > 0
		? TGStr_Storage_SizeProgress(TGMediaFormatBytes(done), TGMediaFormatBytes(size))
		: TGMediaFormatBytes(done);
	return paused
		? TGStr_Storage_Paused(progress)
		: progress;
}

+ (TGStorageDownloadsItem *)itemForEntry:(NSDictionary *)entry suggestedNames:(NSDictionary *)suggestedNames {
	return [self itemWithKind:TGStorageDownloadsRowKindEntry
					titleText:[self titleForEntry:entry suggestedNames:suggestedNames]
				   detailText:[self detailForEntry:entry]];
}

@end
