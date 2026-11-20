#import <Foundation/Foundation.h>
#import "TGDeviceContent.h"

@protocol TGDeviceItem <NSObject>

@property (nonatomic, readonly, copy) NSString *detail;
@property (nonatomic, readonly, copy) NSString *identifier;
@property (nonatomic, readonly, copy) NSString *title;

@end

@protocol TGDeviceBridge <NSObject>

- (TGDeviceContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (NSString *)modelName;
- (NSString *)machine;
- (NSString *)chipAndMemory;
- (NSString *)screenText;
- (NSString *)systemVersion;
- (NSString *)freeSpaceText;
- (NSString *)tierName;
- (NSString *)featuresFooter;

@end
