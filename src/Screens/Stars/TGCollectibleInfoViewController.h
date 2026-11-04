#import "TGTableScreenController.h"

@class TDCollectibleItemType;

@interface TGCollectibleInfoViewController : TGTableScreenController

- (instancetype)initWithUsername:(NSString *)username;
- (instancetype)initWithCollectibleType:(TDCollectibleItemType *)type title:(NSString *)title;

@end
