#import <Foundation/Foundation.h>
#import "TGFolderIconBridge.h"

@interface TGFolderIconScreenBridge : NSObject <TGFolderIconBridge>

- (instancetype)initWithCurrentIcon:(NSString *)currentIcon;

@end
