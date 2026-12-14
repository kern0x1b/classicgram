#import <Foundation/Foundation.h>
#import "TGSearchResultItem.h"
#import "TGSearchResultStyle.h"

@interface TGSearchResultItemBuilder : NSObject

+ (TGSearchResultItem *)itemFromRow:(NSDictionary *)row isMessage:(BOOL)isMessage style:(id<TGSearchResultStyle>)style;

@end
