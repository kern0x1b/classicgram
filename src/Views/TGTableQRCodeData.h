#import <Foundation/Foundation.h>
#import "TGTableSlot.h"

@interface TGTableQRCodeData : NSObject <TGTableSlotData>

@property (nonatomic, readonly, copy) NSString *text;

+ (instancetype)dataWithText:(NSString *)text;

@end
