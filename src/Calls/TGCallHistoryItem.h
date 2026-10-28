#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface TGCallHistoryItem : NSObject

@property (nonatomic, readonly) int64_t messageId;
@property (nonatomic, readonly) int64_t chatId;
@property (nonatomic, readonly) int64_t userId;
@property (nonatomic, readonly, nullable) NSString *name;
@property (nonatomic, readonly) int32_t date;
@property (nonatomic, readonly) BOOL outgoing;
@property (nonatomic, readonly) BOOL video;
@property (nonatomic, readonly) BOOL missed;
@property (nonatomic, readonly) BOOL declined;
@property (nonatomic, readonly) NSInteger duration;
@property (nonatomic, readonly) BOOL wasMissedByMe;

- (instancetype)initWithMessageId:(int64_t)messageId
						   chatId:(int64_t)chatId
						   userId:(int64_t)userId
							 name:(nullable NSString *)name
							 date:(int32_t)date
						 outgoing:(BOOL)outgoing
							video:(BOOL)video
						   missed:(BOOL)missed
						 declined:(BOOL)declined
						 duration:(NSInteger)duration;

@end

NS_ASSUME_NONNULL_END
