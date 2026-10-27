#import "TGTableScreenController.h"

@interface TGDirectMessagesViewController : TGTableScreenController

@property (nonatomic, assign) int64_t chatId;
@property (nonatomic, copy) NSString *chatTitle;

@end
