#import <UIKit/UIKit.h>
#import "TGQRCodeController.h"

@interface TGQRCodeViewController : TGQRCodeController
- (id)initWithLink:(NSString *)link caption:(NSString *)caption;
- (id)initWithLink:(NSString *)link
		   caption:(NSString *)caption
		 expiresIn:(NSInteger)expiresIn
	   refreshLink:(void (^)(void (^completion)(NSString *link, NSInteger expiresIn)))refreshLink;
@end
