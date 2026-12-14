#import "TGInstantViewCellBase.h"
#import "TGTableSlot.h"

@interface TGInstantViewBlockCell : TGInstantViewCellBase <TGTableSlotCell>

@property (nonatomic, copy) void (^linkAction)(NSDictionary *link);
@property (nonatomic, assign) BOOL textRow;

@end
