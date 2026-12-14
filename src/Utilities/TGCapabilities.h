#import <Foundation/Foundation.h>
#import "TGDevice.h"

@interface TGCapabilities : NSObject

+ (double)systemVersion;

+ (BOOL)is64Bit;

+ (NSUInteger)memoryMB;

+ (BOOL)canRunWebApps;

+ (BOOL)canAnimateInline;

+ (BOOL)canHoldMultipleAccounts;

+ (BOOL)canPlayAnimatedStickers;

+ (BOOL)canShowWallpaper;

@end
