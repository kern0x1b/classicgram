#import "TGFolderIconScreenController.h"

@interface TGFolderIconViewController : TGFolderIconScreenController

- (instancetype)initWithCurrentIcon:(NSString *)currentIcon
						 completion:(void (^)(NSString *iconName))completion;

@end
