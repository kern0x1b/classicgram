#import "TGPublicChatRowModel.h"
#import "TGMembersStatusText.h"

@implementation TGPublicChatRowModel

+ (instancetype)modelWithChat:(NSDictionary *)chat {
	TGPublicChatRowModel *model = [[TGPublicChatRowModel alloc] init];
	model->_chatId = [chat[@"id"] longLongValue];
	model->_identifier = [NSString stringWithFormat:@"chat.%lld", model->_chatId];
	model->_title = TGMembersString(chat, @"title");
	model->_chat = [chat copy];
	return model;
}

@end
