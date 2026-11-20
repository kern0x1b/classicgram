#import "TGPublicPostRowModel.h"
#import "TDLib.h"
#import "TGMessagePresentation.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGChatService.h"
#import "TGSearchDerivation.h"
#import "TGDateUtils.h"

@implementation TGPublicPostRowModel

+ (instancetype)modelWithPresentation:(TGMessagePresentation *)presentation {
	TGPublicPostRowModel *model = [[TGPublicPostRowModel alloc] init];
	TDMessage *post = presentation.message;
	NSString *chatTitle = [TGChatService chatForId:post.chatId].title;
	NSString *text = TGSearchTextForContent(post.content);
	NSString *snippet = text.length ? text : TGStr_Business_Links_ItemNoText();
	NSInteger date = post.date;
	model->_detail = date > 0
		? [NSString stringWithFormat:@"%@ · %@", [TGDateUtils stringForMessageListDate:(int)date], snippet]
		: [snippet copy];
	model->_title = [(chatTitle.length ? chatTitle : TGStr_ChatList_UnnamedChat()) copy];
	model->_identifier = [NSString stringWithFormat:@"post.%lld.%lld", post.chatId, post.identifier];
	model->_presentation = presentation;
	return model;
}

@end
