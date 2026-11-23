#import "TGFolderChatPickerController.h"

@interface TGFolderChatPickerViewController : TGFolderChatPickerController

- (instancetype)initWithTitle:(NSString *)title
					selection:(NSArray *)selectedChatIds
						limit:(NSInteger)limit
				   fixedChats:(NSArray *)fixedChats
				   completion:(void (^)(NSArray *chatIds))completion;

@end
