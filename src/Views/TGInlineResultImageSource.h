#import <Foundation/Foundation.h>
#import "TGTableRowImageSource.h"

@class TGInlineResultItem;

@interface TGInlineResultImageSource : NSObject <TGTableRowImageSource>

+ (instancetype)sourceWithResult:(TGInlineResultItem *)result;
+ (void)clearThumbnails;

@end
