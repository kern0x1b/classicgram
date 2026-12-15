#import <UIKit/UIKit.h>

#import "TGProfileViewController.h"

@interface TGProfileViewController (ManagementForum)

- (void)loadViewAsTopics;
- (void)applyViewAsTopics:(BOOL)viewAsTopics;
- (void)loadForumTopicCount;
- (void)setForumMode:(BOOL)isForum;

@end
