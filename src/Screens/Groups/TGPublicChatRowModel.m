#import "TGPublicChatRowModel.h"
#import "TGPublicChatEntry.h"

@implementation TGPublicChatRowModel

+ (instancetype)modelWithChat:(TGPublicChatEntry *)chat {
	TGPublicChatRowModel *model = [[TGPublicChatRowModel alloc] init];
	model->_chatId = chat.chatId;
	model->_identifier = [NSString stringWithFormat:@"chat.%lld", model->_chatId];
	model->_title = chat.title;
	return model;
}

@end
