#import <UIKit/UIKit.h>
#import "TGTableScreenController.h"
#import "TGPollOptionVotersController.h"
#import "TGPollVoteStatisticsController.h"

@class TGMessagePresentation;

@interface TGPollVoteStatisticsViewController : TGPollVoteStatisticsController
@property (nonatomic, assign) int64_t chatId;
@property (nonatomic, assign) int64_t messageId;
@end

@interface TGPollOptionVotersViewController : TGPollOptionVotersController
@property (nonatomic, assign) int64_t chatId;
@property (nonatomic, assign) int64_t messageId;
@property (nonatomic, assign) NSInteger optionIndex;
@property (nonatomic, copy) NSString *optionTitle;
@end

@interface TGMessageInfoViewController : TGTableScreenController <UIAlertViewDelegate,
											 UIActionSheetDelegate>
@property (nonatomic, assign) int64_t chatId;
@property (nonatomic, assign) int64_t messageId;
@property (nonatomic, strong) NSDictionary *message;
@property (nonatomic, strong) TGMessagePresentation *presentation;
@property (nonatomic, assign) BOOL group;
@property (nonatomic, assign) BOOL canResend;
@property (nonatomic, copy) void (^onOpenChat)(int64_t chatId, NSString *title);
@property (nonatomic, assign) int64_t threadChatId;
@property (nonatomic, copy) NSString *focusSection;
@end
