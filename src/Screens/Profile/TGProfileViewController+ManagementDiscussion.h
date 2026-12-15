#import <UIKit/UIKit.h>
#import "TGDiscussionCandidate.h"
#import "TGDiscussionIneligibility.h"

#import "TGProfileViewController.h"

@interface TGProfileViewController (ManagementDiscussion)

- (void)openDiscussionGroup;
- (void)linkDiscussionChat:(int64_t)discussionChatId;
- (NSString *)discussionCandidateIneligibilitySuffix:(TGDiscussionIneligibility)ineligibility;
- (NSString *)discussionCandidateIneligibilityToast:(TGDiscussionIneligibility)ineligibility;

@end
