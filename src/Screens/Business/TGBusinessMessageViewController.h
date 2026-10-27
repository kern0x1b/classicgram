#import "TGTableScreenController.h"

typedef NS_ENUM(NSInteger, TGBusinessMessageKind) {
	TGBusinessMessageGreeting = 0,
	TGBusinessMessageAway = 1,
};

@interface TGBusinessMessageViewController : TGTableScreenController

- (instancetype)initWithKind:(TGBusinessMessageKind)kind;

@end
