#import "TGTableScreenController.h"

@interface TGFolderIconViewController : TGTableScreenController

- (instancetype)initWithCurrentIcon:(NSString *)currentIcon
						 completion:(void (^)(NSString *iconName))completion;

@end
