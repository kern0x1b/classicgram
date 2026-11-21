#import <Foundation/Foundation.h>
#import "TGTableSlot.h"

@class TGProfileDetailItem;

@interface TGProfileDetailRowData : NSObject <TGTableSlotData>

@property (nonatomic, strong) TGProfileDetailItem *item;
@property (nonatomic, copy) NSString *textToCopy;

+ (instancetype)dataWithData:(id)data;

@end
