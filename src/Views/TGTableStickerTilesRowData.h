#import <UIKit/UIKit.h>
#import "TGTableSlot.h"

@interface TGTableStickerTileItem : NSObject

@property (nonatomic, assign) int64_t itemId;
@property (nonatomic, strong) UIImage *image;
@property (nonatomic, copy) NSString *emoji;
@property (nonatomic, copy) void (^action)(CGRect anchor);

@end

@interface TGTableStickerTilesRowData : NSObject <TGTableSlotData>

@property (nonatomic, copy) NSArray *tiles;

+ (instancetype)dataWithSlot:(TGTableStickerTilesRowData *)slot;

@end
