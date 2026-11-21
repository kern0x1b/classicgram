#import <UIKit/UIKit.h>
#import "TGTableSlot.h"

@interface TGTableStickerSetRowData : NSObject <TGTableSlotData>

@property (nonatomic, assign) int64_t setId;
@property (nonatomic, strong) UIImage *cover;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *countText;
@property (nonatomic, copy) NSString *buttonTitle;
@property (nonatomic, assign) BOOL buttonEnabled;
@property (nonatomic, assign) BOOL buttonWide;
@property (nonatomic, copy) dispatch_block_t buttonAction;

+ (instancetype)dataWithSetId:(int64_t)setId cover:(UIImage *)cover title:(NSString *)title countText:(NSString *)countText;
+ (instancetype)dataWithSlot:(TGTableStickerSetRowData *)slot;

@end
