#import "TGTableScreenController.h"

@interface TGChatIdPickerViewController : TGTableScreenController
@property (nonatomic, strong) NSArray *chatIds;
@property (nonatomic, strong) NSDictionary *titles;
@property (nonatomic, copy) NSString *prompt;
@property (nonatomic, copy) NSString *confirmTitle;
@property (nonatomic, assign) BOOL singleSelection;
@property (nonatomic, copy) void (^onConfirm)(NSArray *chatIds);
@end
