#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (Albums)
- (NSInteger)rowForMessageId:(int64_t)messageId;
- (TGMessagePresentation *)messageAtRow:(NSInteger)row;
- (NSArray *)messagesAtRow:(NSInteger)row;
- (NSInteger)displayRowCount;
- (NSArray<TGMessagePresentation *> *)albumAtRow:(NSInteger)row;
- (CGSize)tileSizeForMessage:(TGMessagePresentation *)m;
- (NSDictionary *)mosaicForRow:(NSInteger)row;
- (CGSize)imageSizeForRow:(NSInteger)row;
- (BOOL)dayHeadersOpenTheCalendar;
- (void)openDayCalendarAroundDate:(NSTimeInterval)date fromRow:(NSInteger)row;
- (BOOL)messageCanTile:(TGMessagePresentation *)m;
- (BOOL)scrollToMessageId:(int64_t)messageId;

@end
