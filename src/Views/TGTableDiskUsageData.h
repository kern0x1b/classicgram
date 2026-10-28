#import <Foundation/Foundation.h>
#import "TGTableSlot.h"

@interface TGTableDiskUsageData : NSObject <TGTableSlotData>

@property (nonatomic, readonly, assign) long long total;
@property (nonatomic, readonly, assign) long long free;
@property (nonatomic, readonly, strong, nullable) NSNumber *telegramBytes;

+ (instancetype)dataWithTotal:(long long)total free:(long long)free telegramBytes:(nullable NSNumber *)telegramBytes;

@end
