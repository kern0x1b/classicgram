#import "TGStarsDetailRowModel.h"

@implementation TGStarsDetailRowModel

+ (instancetype)modelWithIdentifier:(NSString *)identifier
	title:(NSString *)title
	detail:(NSString *)detail
	muted:(BOOL)muted
	destructive:(BOOL)destructive
	accent:(BOOL)accent
	index:(NSInteger)index {
	TGStarsDetailRowModel *model = [[TGStarsDetailRowModel alloc] init];
	model->_identifier = [identifier copy];
	model->_title = [title copy];
	model->_detail = [detail copy];
	model->_muted = muted;
	model->_destructive = destructive;
	model->_accent = accent;
	model->_index = index;
	return model;
}

@end
