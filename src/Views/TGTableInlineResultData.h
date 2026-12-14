#import <Foundation/Foundation.h>
#import "TGTableSlot.h"

@class TGInlineResultItem;

@interface TGTableInlineResultData : NSObject <TGTableSlotData>

@property (nonatomic, readonly, strong) TGInlineResultItem *result;

+ (instancetype)dataWithResult:(TGInlineResultItem *)result;

@end
