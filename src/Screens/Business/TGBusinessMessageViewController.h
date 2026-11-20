#import "TGBusinessMessageScreenController.h"

typedef NS_ENUM(NSInteger, TGBusinessMessageKind) {
	TGBusinessMessageGreeting = 0,
	TGBusinessMessageAway = 1,
};

@interface TGBusinessMessageViewController : TGBusinessMessageScreenController

- (instancetype)initWithKind:(TGBusinessMessageKind)kind;

@end
