#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (SendOptions)
- (NSInteger)mediaSelfDestruct;
- (void)clearMediaSelfDestruct;
- (void)runEffectPickerIndex:(NSInteger)index;
- (BOOL)allowsMessageEffects;
- (void)showEffectPicker;
- (void)showScheduledMessages;
- (void)beginEditingScheduledMessage:(NSDictionary *)m messageId:(int64_t)messageId;
- (NSDictionary *)sendOptionsDictionary;
- (void)loadScheduledMessages;
- (void)hasScheduledMessagesChanged:(TGChatHasScheduledMessagesDidChangePayload *)payload;
- (void)playEffectBurstWithEmoji:(NSString *)emoji;
- (void)showSchedulePicker;
- (NSString *)suggestPostDoneTitleForDate:(NSDate *)date;
- (void)commitSchedulePickedDate:(NSDate *)when moving:(int64_t)moving suggestingPost:(int64_t)suggestingPost;
- (void)commitScheduleWhenOnline;

@end
