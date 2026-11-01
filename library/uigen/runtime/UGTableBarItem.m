#import "UGTableBarItem.h"

@implementation UGTableBarItem

+ (instancetype)barItem {
	UGTableBarItem *item = [[self alloc] init];
	item.enabled = YES;
	return item;
}

@end
