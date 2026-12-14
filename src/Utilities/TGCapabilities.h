#import <Foundation/Foundation.h>
#import "TGDevice.h"

@interface TGCapability : NSObject
@property (nonatomic, strong) NSString *name;
@property (nonatomic, assign) BOOL available;
@property (nonatomic, strong) NSString *requirement;
@end

@interface TGCapabilities : NSObject

+ (void)setVideoEncoderProbe:(BOOL (^)(void))probe;

+ (double)systemVersion;

+ (NSUInteger)memoryMB;

+ (BOOL)canShowWallpaper;

+ (NSArray *)all;

@end
