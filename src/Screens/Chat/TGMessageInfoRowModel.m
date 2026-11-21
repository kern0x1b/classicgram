#import "TGMessageInfoRowModel.h"

@implementation TGMessageInfoRowModel

+ (instancetype)modelWithSection:(NSString *)section identifier:(NSString *)identifier title:(NSString *)title detail:(NSString *)detail action:(NSString *)action {
	TGMessageInfoRowModel *model = [[TGMessageInfoRowModel alloc] init];
	model->_sectionTitle = [section copy];
	model->_identifier = [identifier copy];
	model->_title = [title copy];
	model->_detail = [detail copy];
	model->_action = [action copy];
	if ([action isEqualToString:@"rateChoice"])
		model->_isRating = YES;
	else if ([action isEqualToString:@"deleteDay"])
		model->_isDestructive = YES;
	else if ([action isEqualToString:@"openThread"] || [action isEqualToString:@"seenBy"] ||
		[action isEqualToString:@"pollStats"] || [action isEqualToString:@"publicForwards"] ||
		[action hasPrefix:@"voters:"])
		model->_isDisclosure = YES;
	else if (action.length)
		model->_isAction = YES;
	else
		model->_isValue = YES;
	return model;
}

@end
