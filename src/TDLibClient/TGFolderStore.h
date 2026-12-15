#import <Foundation/Foundation.h>

@class TDChatFolderInfo;

@interface TGFolderStore : NSObject

+ (NSArray<TDChatFolderInfo *> *)folders;

@end
