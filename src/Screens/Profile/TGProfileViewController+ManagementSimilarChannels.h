#import <UIKit/UIKit.h>

#import "TGProfileViewController.h"

@interface TGProfileViewController (ManagementSimilarChannels)

- (void)showSimilarChannels;
- (void)openSimilarChannelId:(int64_t)targetId title:(NSString *)title;

@end
