#import "TGStatisticsRowModel.h"

@implementation TGStatisticsRowModel

+ (instancetype)chartWithIdentifier:(NSString *)identifier section:(NSString *)section points:(NSArray *)points left:(NSString *)left right:(NSString *)right {
	TGStatisticsRowModel *model = [[TGStatisticsRowModel alloc] init];
	model->_identifier = [identifier copy];
	model->_sectionTitle = section.length ? [section copy] : @"";
	model->_points = points;
	model->_leftDate = left.length ? [left copy] : @"";
	model->_rightDate = right.length ? [right copy] : @"";
	model->_isChart = YES;
	return model;
}

+ (instancetype)valueWithIdentifier:(NSString *)identifier section:(NSString *)section title:(NSString *)title detail:(NSString *)detail error:(BOOL)error {
	TGStatisticsRowModel *model = [[TGStatisticsRowModel alloc] init];
	model->_identifier = [identifier copy];
	model->_sectionTitle = section.length ? [section copy] : @"";
	model->_title = title.length ? [title copy] : @"";
	model->_detail = detail.length ? [detail copy] : @"";
	model->_isError = error;
	model->_isValue = !error;
	return model;
}

+ (instancetype)recentWithIdentifier:(NSString *)identifier section:(NSString *)section title:(NSString *)title subtitle:(NSString *)subtitle index:(NSInteger)index {
	TGStatisticsRowModel *model = [[TGStatisticsRowModel alloc] init];
	model->_identifier = [identifier copy];
	model->_sectionTitle = section.length ? [section copy] : @"";
	model->_title = title.length ? [title copy] : @"";
	model->_subtitle = subtitle.length ? [subtitle copy] : @"";
	model->_rowIndex = index;
	model->_isRecent = YES;
	return model;
}

+ (instancetype)posterWithIdentifier:(NSString *)identifier section:(NSString *)section name:(NSString *)name subtitle:(NSString *)subtitle count:(NSString *)count fraction:(double)fraction userId:(int64_t)userId tappable:(BOOL)tappable {
	TGStatisticsRowModel *model = [[TGStatisticsRowModel alloc] init];
	model->_identifier = [identifier copy];
	model->_sectionTitle = section.length ? [section copy] : @"";
	model->_name = name.length ? [name copy] : @"";
	model->_subtitle = subtitle.length ? [subtitle copy] : @"";
	model->_count = count.length ? [count copy] : @"";
	model->_fraction = fraction;
	model->_userId = userId;
	model->_isPosterTap = tappable;
	model->_isPosterPlain = !tappable;
	return model;
}

+ (instancetype)personWithIdentifier:(NSString *)identifier section:(NSString *)section title:(NSString *)title subtitle:(NSString *)subtitle userId:(int64_t)userId {
	TGStatisticsRowModel *model = [[TGStatisticsRowModel alloc] init];
	model->_identifier = [identifier copy];
	model->_sectionTitle = section.length ? [section copy] : @"";
	model->_title = title.length ? [title copy] : @"";
	model->_subtitle = subtitle.length ? [subtitle copy] : @"";
	model->_userId = userId;
	model->_isPersonTap = userId != 0;
	model->_isPersonPlain = userId == 0;
	return model;
}

@end
