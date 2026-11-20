#import "TGStoryMenuRowModel.h"

@implementation TGStoryMenuRowModel

+ (instancetype)modelWithIdentifier:(NSString *)identifier
	title:(NSString *)title
	detail:(NSString *)detail {
	TGStoryMenuRowModel *model = [[TGStoryMenuRowModel alloc] init];
	model->_identifier = [identifier copy];
	model->_title = [title copy];
	model->_detail = [detail copy];
	return model;
}

@end
