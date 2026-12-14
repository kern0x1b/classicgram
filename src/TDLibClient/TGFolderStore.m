#import "TGFolderStore.h"
#import "TGClient.h"

@implementation TGFolderStore

+ (NSArray<TDChatFolderInfo *> *)folders {
	return [[TGClient shared] folders];
}

@end
