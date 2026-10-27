#import <Foundation/Foundation.h>

@interface TGStorageDownloadsText : NSObject

+ (NSString *)titleForEntry:(NSDictionary *)entry suggestedNames:(NSDictionary *)suggestedNames;
+ (NSString *)detailForEntry:(NSDictionary *)entry;

@end
