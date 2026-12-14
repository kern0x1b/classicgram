#import <Foundation/Foundation.h>
@class TGSearchResultItem;

@interface TGSearchResultItemBuilder : NSObject

+ (TGSearchResultItem *)itemFromRow:(NSDictionary *)row isMessage:(BOOL)isMessage;

@end
