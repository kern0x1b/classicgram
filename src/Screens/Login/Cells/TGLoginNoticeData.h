#import <Foundation/Foundation.h>
#import "TGTableSlot.h"

@interface TGLoginNoticeData : NSObject <TGTableSlotData>

@property (nonatomic, readonly, copy) NSString *text;

+ (instancetype)dataWithText:(NSString *)text;

@end
