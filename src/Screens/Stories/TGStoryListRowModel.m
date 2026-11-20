#import "TGStoryListRowModel.h"

@implementation TGStoryListRowModel

+ (instancetype)modelWithIdentifier:(NSString *)identifier
	title:(NSString *)title
	detail:(NSString *)detail
	disclosureWithLongPress:(BOOL)disclosureWithLongPress
	disclosureOnly:(BOOL)disclosureOnly
	plainWithLongPress:(BOOL)plainWithLongPress
	plainOnly:(BOOL)plainOnly
	index:(NSInteger)index
	storyId:(NSInteger)storyId
	chatId:(int64_t)chatId {
	TGStoryListRowModel *model = [[TGStoryListRowModel alloc] init];
	model->_identifier = [identifier copy];
	model->_title = [title copy];
	model->_detail = [detail copy];
	model->_disclosureWithLongPress = disclosureWithLongPress;
	model->_disclosureOnly = disclosureOnly;
	model->_plainWithLongPress = plainWithLongPress;
	model->_plainOnly = plainOnly;
	model->_index = index;
	model->_storyId = storyId;
	model->_chatId = chatId;
	return model;
}

@end
