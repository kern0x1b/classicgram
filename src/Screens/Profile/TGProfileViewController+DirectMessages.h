#import <UIKit/UIKit.h>

#import "TGProfileViewController.h"

@interface TGProfileViewController (DirectMessages)

- (void)openOrToggleDirectMessagesGroup;

- (void)pushDirectMessagesTopics;

- (void)setDirectMessagesGroupEnabled:(BOOL)enabled
							 starCount:(NSInteger)starCount
							completion:(void (^)(BOOL ok))completion;

@end
