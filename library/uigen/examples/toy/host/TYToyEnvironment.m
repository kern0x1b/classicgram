#import "TYToyEnvironment.h"

@implementation TYToyEnvironment

- (instancetype)init {
    self = [super init];
    if (!self)
        return nil;
    _alerts = [NSMutableArray array];
    _toasts = [NSMutableArray array];
    return self;
}

- (void)presentAlertText:(NSString *)text {
    [self.alerts addObject:text];
}

- (void)presentToastText:(NSString *)text inView:(UIView *)view {
    [self.toasts addObject:text];
}

@end
