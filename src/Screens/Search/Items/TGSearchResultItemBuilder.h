#import <Foundation/Foundation.h>
#import "TGSearchResultStyle.h"
@class TGSearchResultItem;

@interface TGSearchResultItemBuilder : NSObject

+ (TGSearchResultItem *)itemFromRow:(NSDictionary *)row isMessage:(BOOL)isMessage style:(id<TGSearchResultStyle>)style;

@end
