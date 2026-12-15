#import <Foundation/Foundation.h>
#import "UGTableRowImageSource.h"

@class TGInlineResultItem;

@interface TGInlineResultImageSource : NSObject <UGTableRowImageSource>

+ (instancetype)sourceWithResult:(TGInlineResultItem *)result;
+ (void)clearThumbnails;

@end
