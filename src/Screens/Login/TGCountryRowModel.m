#import "TGCountryRowModel.h"

@implementation TGCountryRowModel

+ (instancetype)modelWithCountry:(NSArray *)country sectionTitle:(NSString *)sectionTitle {
	TGCountryRowModel *model = [[TGCountryRowModel alloc] init];
	model->_country = [country copy];
	model->_identifier = [NSString stringWithFormat:@"%@_%@", country[3], country[2]];
	model->_title = country[0];
	model->_code = country[2];
	model->_sectionTitle = sectionTitle.length > 0 ? [sectionTitle copy] : @"";
	model->_reservesIndex = sectionTitle.length > 0;
	return model;
}

@end
