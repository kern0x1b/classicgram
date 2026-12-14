#import "TGChatListChoice.h"

@implementation TGChatListChoice

+ (instancetype)choiceWithListId:(TGChatListId)listId title:(NSString *)title {
	TGChatListChoice *choice = [[TGChatListChoice alloc] init];
	choice.listId = listId;
	choice.title = title ?: @"";
	return choice;
}

@end
