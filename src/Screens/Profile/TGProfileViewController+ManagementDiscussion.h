#import <UIKit/UIKit.h>

@interface TGProfileViewController (ManagementDiscussion)

- (void)openDiscussionGroup;
- (void)linkDiscussionChat:(int64_t)discussionChatId;
- (NSString *)discussionCandidateIneligibilitySuffix:(NSString *)tag;
- (NSString *)discussionCandidateIneligibilityToast:(NSString *)tag;

@end
