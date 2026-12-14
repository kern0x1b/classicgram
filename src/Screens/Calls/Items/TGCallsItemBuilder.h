#import <Foundation/Foundation.h>
#import "TGCallsItem.h"
#import "TGCallsItemIcons.h"

@class TGCallHistoryGroup;

@interface TGCallsItemBuilder : NSObject

+ (TGCallsItem *)itemFromGroup:(TGCallHistoryGroup *)group photo:(UIImage *)photo icons:(id<TGCallsItemIcons>)icons;

@end
