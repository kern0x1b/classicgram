#import <UIKit/UIKit.h>

typedef enum {
	TGSwipeGestureRecognizerDirectionRight = 1,
	TGSwipeGestureRecognizerDirectionLeft = 2
} TGSwipeGestureRecognizerDirection;

@interface TGSwipeGestureRecognizer : UIGestureRecognizer

@property (nonatomic) int direction;

@end
