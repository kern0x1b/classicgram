#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, TGDiscussionIneligibility) {
	TGDiscussionIneligibilityNone = 0,
	TGDiscussionIneligibilityNeedsUpgrade,
	TGDiscussionIneligibilityNeedsHistoryToggle,
};

@interface TGDiscussionCandidate : NSObject

@property (nonatomic, assign, readonly) int64_t chatId;
@property (nonatomic, copy, readonly) NSString *title;
@property (nonatomic, assign, readonly) TGDiscussionIneligibility ineligibility;

+ (instancetype)candidateWithChatId:(int64_t)chatId title:(NSString *)title ineligibility:(TGDiscussionIneligibility)ineligibility;

@end

NS_ASSUME_NONNULL_END
