#import <Foundation/Foundation.h>
#import "TGCallsItem.h"

@class TGCallHistoryGroup;

@interface TGCallsItemBuilder : NSObject

+ (TGCallsItem *)itemFromGroup:(TGCallHistoryGroup *)group photo:(UIImage *)photo;

@end
