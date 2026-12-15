#import <Foundation/Foundation.h>
#import "TGDiscussionIneligibility.h"

NS_ASSUME_NONNULL_BEGIN

@interface TGDiscussionCandidate : NSObject

@property (nonatomic, assign, readonly) int64_t chatId;
@property (nonatomic, copy, readonly) NSString *title;
@property (nonatomic, assign, readonly) TGDiscussionIneligibility ineligibility;

+ (instancetype)candidateWithChatId:(int64_t)chatId title:(NSString *)title ineligibility:(TGDiscussionIneligibility)ineligibility;

@end

NS_ASSUME_NONNULL_END
