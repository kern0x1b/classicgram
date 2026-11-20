#import "TGCollectibleInfoController.h"

@class TDCollectibleItemType;

@interface TGCollectibleInfoViewController : TGCollectibleInfoController

- (instancetype)initWithUsername:(NSString *)username;
- (instancetype)initWithCollectibleType:(TDCollectibleItemType *)type title:(NSString *)title;

@end
