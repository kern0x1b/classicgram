#import "TGTableBarItem.h"

@implementation TGTableBarItem

+ (instancetype)barItem {
	TGTableBarItem *item = [[self alloc] init];
	item.enabled = YES;
	return item;
}

@end
