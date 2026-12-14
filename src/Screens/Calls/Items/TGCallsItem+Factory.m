#import "TGCallsItem.h"
#import "TGCallsItemBuilder.h"
#import "TGCallsIcons.h"

@implementation TGCallsItem (Factory)

+ (instancetype)itemWithGroup:(TGCallHistoryGroup *)group photo:(UIImage *)photo {
	return [TGCallsItemBuilder itemFromGroup:group photo:photo icons:[TGCallsIcons shared]];
}

@end
