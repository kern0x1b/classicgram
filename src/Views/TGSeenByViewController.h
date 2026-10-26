#import <UIKit/UIKit.h>
#import "TGTableScreenController.h"

@interface TGSeenByViewController : TGTableScreenController

- (id)initWithMessageId:(int64_t)messageId chatId:(int64_t)chatId;

@end
