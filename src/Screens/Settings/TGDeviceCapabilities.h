#import <Foundation/Foundation.h>

@interface TGCapability : NSObject
@property (nonatomic, strong) NSString *name;
@property (nonatomic, assign) BOOL available;
@property (nonatomic, strong) NSString *requirement;
@end

@interface TGDeviceCapabilities : NSObject

+ (NSArray *)all;

@end
