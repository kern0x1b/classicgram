#import <Foundation/Foundation.h>
#import "TGTableSlot.h"

@interface TGPollOptionRow : NSObject <TGTableSlotData>

@property (nonatomic, copy) NSString *text;
@property (nonatomic, copy) NSString *placeholder;
@property (nonatomic, assign) BOOL checked;
@property (nonatomic, assign) BOOL showsCheck;
@property (nonatomic, assign) NSInteger position;
@property (nonatomic, copy) void (^changed)(NSInteger value);

+ (instancetype)dataWithModel:(TGPollOptionRow *)model changed:(void (^)(NSInteger value))changed;

@end
