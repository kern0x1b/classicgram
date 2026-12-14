#import "TGChatIdPickerController.h"

@interface TGChatIdPickerViewController : TGChatIdPickerController
@property (nonatomic, strong) NSArray *chatIds;
@property (nonatomic, strong) NSDictionary *titles;
@property (nonatomic, copy) NSString *prompt;
@property (nonatomic, copy) NSString *confirmTitle;
@property (nonatomic, assign) BOOL singleSelection;
@property (nonatomic, assign) BOOL showsCancel;
@property (nonatomic, copy) void (^onConfirm)(NSArray *chatIds);
@end
