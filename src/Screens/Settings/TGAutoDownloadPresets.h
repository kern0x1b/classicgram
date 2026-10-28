#import <Foundation/Foundation.h>

@interface TGAutoDownloadPresets : NSObject

+ (NSString *)presetNameForNetwork:(NSString *)kind;
+ (void)rememberPreset:(NSString *)name forNetwork:(NSString *)kind;
+ (NSString *)detailForNetwork:(NSString *)kind;

+ (NSArray *)networkKinds;
+ (NSArray *)networkTypes;
+ (NSArray *)networkTitles;
+ (NSArray *)presetNames;

@end
