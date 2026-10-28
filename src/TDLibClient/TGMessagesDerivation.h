#import <Foundation/Foundation.h>

@class TDFormattedText;
@class TDInputChecklistTask;
@class TDMessageSchedulingState;

NS_ASSUME_NONNULL_BEGIN

BOOL TGMessagesContainsMessageId(NSArray *messages, int64_t messageId);

TDFormattedText *TGMessagesPlainFormattedText(NSString *text);
NSArray<TDInputChecklistTask *> * _Nullable TGMessagesInputChecklistTasks(NSArray *tasks);
TDMessageSchedulingState *TGMessagesSchedulingState(BOOL whenOnline, NSTimeInterval sendDate);

NS_ASSUME_NONNULL_END
