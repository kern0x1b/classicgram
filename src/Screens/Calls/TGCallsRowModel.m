#import "TGCallsRowModel.h"
#import "TGCallHistoryGroup.h"

@implementation TGCallsRowModel

+ (instancetype)modelWithGroup:(TGCallHistoryGroup *)group photo:(UIImage *)photo {
	TGCallsRowModel *model = [[self alloc] init];
	model->_group = group;
	model->_photo = photo;
	return model;
}

- (int64_t)userId {
	return self.group.userId;
}

@end
