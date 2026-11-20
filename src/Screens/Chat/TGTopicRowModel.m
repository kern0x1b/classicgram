#import "TGTopicRowModel.h"
#import "TDLib.h"

@implementation TGTopicRowModel

+ (instancetype)modelWithTopic:(TDForumTopic *)topic avatar:(UIImage *)avatar canDelete:(BOOL)canDelete {
	TGTopicRowModel *model = [[TGTopicRowModel alloc] init];
	model->_identifier = [NSString stringWithFormat:@"topic.%d", topic.info.forumTopicId];
	model->_topic = topic;
	model->_avatar = avatar;
	model->_canDelete = canDelete;
	return model;
}

@end
