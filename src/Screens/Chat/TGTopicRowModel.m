#import "TGTopicRowModel.h"
#import "TDLib.h"

@implementation TGTopicRowModel

+ (NSString *)identifierForTopic:(TDForumTopic *)topic {
	return [NSString stringWithFormat:@"topic.%d", topic.info.forumTopicId];
}

+ (instancetype)modelWithTopic:(TDForumTopic *)topic avatar:(UIImage *)avatar canDelete:(BOOL)canDelete {
	TGTopicRowModel *model = [[TGTopicRowModel alloc] init];
	model->_identifier = [self identifierForTopic:topic];
	model->_topic = topic;
	model->_avatar = avatar;
	model->_canDelete = canDelete;
	return model;
}

@end
