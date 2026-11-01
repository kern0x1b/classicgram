#import "UGTableScreenController.h"

@interface UGTableScreenController () <UGTableScreenOwner>

@property (nonatomic, copy) UGTableScreenBuilder tableBuilder;
@property (nonatomic, strong, readwrite) UGTableScreen *screen;
@property (nonatomic, assign) UGTableRequestPolicy lastPolicy;
@property (nonatomic, copy) NSString *lastErrorText;

@end

@implementation UGTableScreenController

- (instancetype)initWithBuilder:(UGTableScreenBuilder)builder style:(UGTableStyle)style {
    self = [super init];
    if (!self)
        return nil;
    _tableBuilder = [builder copy];
    return self;
}

- (void)refreshScreen {
    UGTableScreen *screen = self.tableBuilder();
    screen.owner = self;
    self.screen = screen;
}

- (void)screen:(UGTableScreen *)screen requestFinishedWithPolicy:(UGTableRequestPolicy)policy errorText:(NSString *)errorText {
    self.lastPolicy = policy;
    self.lastErrorText = errorText;
}

- (void)setSearchText:(NSString *)text {
    [NSException raise:NSInternalInconsistencyException format:@"the toy's stand-in controller has no search"];
}

- (void)focusSearchField {
    [NSException raise:NSInternalInconsistencyException format:@"the toy's stand-in controller has no search"];
}

- (void)focusRequestedField {
    [NSException raise:NSInternalInconsistencyException format:@"the toy's stand-in controller has no text focus"];
}

- (CGRect)rectForRowWithIdentifier:(NSString *)identifier {
    [NSException raise:NSInternalInconsistencyException format:@"the toy's stand-in controller has no view layout"];
    return CGRectZero;
}

@end
