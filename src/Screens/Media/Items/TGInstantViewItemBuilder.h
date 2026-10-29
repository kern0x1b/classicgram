#import <Foundation/Foundation.h>
#import "TGInstantViewItem.h"

@class TDPageBlock;

@interface TGInstantViewItemBuilder : NSObject

+ (TGInstantViewRowKind)rowKindForBlock:(TDPageBlock *)block;
+ (TGInstantViewItem *)itemFromBlock:(TDPageBlock *)block height:(CGFloat)height width:(CGFloat)width;

@end
