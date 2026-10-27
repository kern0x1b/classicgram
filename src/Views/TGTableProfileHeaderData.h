#import <Foundation/Foundation.h>
#import "TGTableSlot.h"

@interface TGTableProfileHeaderData : NSObject <TGTableSlotData>

@property (nonatomic, readonly, copy) NSString *name;
@property (nonatomic, readonly, copy) NSString *status;
@property (nonatomic, readonly, assign) int64_t userId;

+ (instancetype)dataWithName:(NSString *)name status:(NSString *)status userId:(int64_t)userId;

@end
