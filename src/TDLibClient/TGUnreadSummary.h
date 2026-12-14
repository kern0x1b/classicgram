#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface TGUnreadSummary : NSObject

@property (nonatomic, assign, readonly) NSInteger chats;
@property (nonatomic, assign, readonly) NSInteger unmutedChats;
@property (nonatomic, assign, readonly) NSInteger messages;
@property (nonatomic, assign, readonly) NSInteger unmutedMessages;

+ (instancetype)summaryWithChats:(NSInteger)chats
					 unmutedChats:(NSInteger)unmutedChats
						 messages:(NSInteger)messages
				  unmutedMessages:(NSInteger)unmutedMessages;

- (NSInteger)badgeCountCountingChats:(BOOL)countsChats includingMuted:(BOOL)includesMuted;

@end

NS_ASSUME_NONNULL_END
