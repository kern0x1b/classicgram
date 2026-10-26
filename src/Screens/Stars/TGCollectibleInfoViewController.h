#import "TGTableScreenController.h"

@interface TGCollectibleInfoViewController : TGTableScreenController

- (instancetype)initWithUsername:(NSString *)username;
- (instancetype)initWithCollectibleType:(NSDictionary *)type title:(NSString *)title;

@end
