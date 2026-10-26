#import "TGTableOption.h"

@interface TGTableOption ()
@property (nonatomic, copy, readwrite) NSString *title;
@property (nonatomic, assign, readwrite) NSInteger value;
@end

@implementation TGTableOption

+ (instancetype)optionWithTitle:(NSString *)title value:(NSInteger)value {
	TGTableOption *option = [[self alloc] init];
	option.title = title;
	option.value = value;
	return option;
}

@end
