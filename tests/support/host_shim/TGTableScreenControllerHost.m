#import "TGTableScreenController.h"

@interface TGTableScreenController () {
	TGTableScreen *_screen;
	TGTableScreenBuilder _builder;
}
@end

@implementation TGTableScreenController

- (instancetype)initWithBuilder:(TGTableScreenBuilder)builder style:(TGTableStyle)style {
	self = [super init];
	if (self)
		_builder = [builder copy];
	return self;
}

- (UIView *)view {
	[self refreshScreen];
	return nil;
}

- (TGTableScreen *)screen {
	if (!_screen)
		[self refreshScreen];
	return _screen;
}

- (void)refreshScreen {
	_screen = _builder ? _builder() : nil;
}

- (void)setSearchText:(NSString *)text {
}

- (void)focusSearchField {
}

- (void)focusRequestedField {
}

- (CGRect)rectForRowWithIdentifier:(NSString *)identifier {
	return CGRectZero;
}

- (void)presentPhotoViewer {
}

@end
