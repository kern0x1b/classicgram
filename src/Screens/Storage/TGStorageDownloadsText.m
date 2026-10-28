#import "TGStorageDownloadsText.h"
#import "TGStorageDownloadEntry.h"
#import "TGStrings.h"
#import "TGByteFormat.h"

@implementation TGStorageDownloadsText

+ (NSString *)titleForEntry:(TGStorageDownloadEntry *)entry suggestedNames:(NSDictionary *)suggestedNames {
	if (entry.name.length)
		return entry.name;
	NSString *suggested = suggestedNames[@(entry.fileId)];
	if (suggested.length)
		return suggested;
	if (entry.kindLabel.length)
		return entry.kindLabel;
	return TGStr_Settings_ValueUnavailable();
}

+ (NSString *)detailForEntry:(TGStorageDownloadEntry *)entry {
	if (entry.isComplete)
		return entry.size ? TGMediaFormatBytes(entry.size.longLongValue) : TGStr_Storage_Downloaded();
	if (!entry.downloaded)
		return TGStr_Settings_ValueUnavailable();
	long long done = entry.downloaded.longLongValue;
	NSString *progress = entry.size
		? TGStr_Storage_SizeProgress(TGMediaFormatBytes(done), TGMediaFormatBytes(entry.size.longLongValue))
		: TGMediaFormatBytes(done);
	return entry.isPaused ? TGStr_Storage_Paused(progress) : progress;
}

@end
