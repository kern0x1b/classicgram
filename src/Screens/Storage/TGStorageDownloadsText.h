#import <Foundation/Foundation.h>

@class TGStorageDownloadEntry;

@interface TGStorageDownloadsText : NSObject

+ (NSString *)titleForEntry:(TGStorageDownloadEntry *)entry suggestedNames:(NSDictionary *)suggestedNames;
+ (NSString *)detailForEntry:(TGStorageDownloadEntry *)entry;

@end
