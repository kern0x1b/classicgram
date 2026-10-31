#import "UGTableOption.h"

@interface UGTableOption ()
@property (nonatomic, copy, readwrite) NSString *title;
@property (nonatomic, assign, readwrite) NSInteger value;
@end

@implementation UGTableOption

+ (instancetype)optionWithTitle:(NSString *)title value:(NSInteger)value {
	UGTableOption *option = [[self alloc] init];
	option.title = title;
	option.value = value;
	return option;
}

@end
