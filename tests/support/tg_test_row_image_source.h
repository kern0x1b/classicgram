#import <Foundation/Foundation.h>
#import "TGTableRowImageSource.h"

@interface TGTestRowImageSource : NSObject <TGTableRowImageSource>

+ (instancetype)sourceWithIdentifier:(int64_t)identifier;

@end
