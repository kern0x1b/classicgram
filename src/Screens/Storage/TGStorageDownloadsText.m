#import "TGStorageDownloadsText.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGByteFormat.h"

@implementation TGStorageDownloadsText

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

@end
