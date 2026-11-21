#import <UIKit/UIKit.h>
#import "TGTableSlot.h"

@interface TGTableStickerTrendRowData : NSObject <TGTableSlotData>

@property (nonatomic, assign) int64_t setId;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *countText;
@property (nonatomic, copy) NSArray *covers;
@property (nonatomic, copy) NSString *buttonTitle;
@property (nonatomic, assign) BOOL buttonEnabled;
@property (nonatomic, copy) dispatch_block_t buttonAction;

+ (instancetype)dataWithSlot:(TGTableStickerTrendRowData *)slot;

@end
