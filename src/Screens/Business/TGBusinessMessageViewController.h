#import "TGBusinessMessageController.h"

typedef NS_ENUM(NSInteger, TGBusinessMessageKind) {
	TGBusinessMessageGreeting = 0,
	TGBusinessMessageAway = 1,
};

@interface TGBusinessMessageViewController : TGBusinessMessageController

- (instancetype)initWithKind:(TGBusinessMessageKind)kind;

@end
