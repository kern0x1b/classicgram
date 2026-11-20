#import "TGBusinessBotToggleModel.h"

@implementation TGBusinessBotToggleModel

+ (instancetype)modelWithIdentifier:(NSString *)identifier title:(NSString *)title {
	TGBusinessBotToggleModel *model = [[TGBusinessBotToggleModel alloc] init];
	model->_identifier = [identifier copy];
	model->_title = [title copy];
	return model;
}

@end
