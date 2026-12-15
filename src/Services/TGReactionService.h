#import <Foundation/Foundation.h>
#import "TGReactionChips.h"

@class TDError;
@class TDReactionType;
@class TGReactionAvailability;

@interface TGReactionService : NSObject

+ (BOOL)isReactionInFlightForMessage:(int64_t)messageId
							  inChat:(int64_t)chatId
							   emoji:(NSString *)emoji;

+ (void)toggleReaction:(NSString *)emoji
			 onMessage:(int64_t)messageId
				inChat:(int64_t)chatId
				   big:(BOOL)big
			completion:(void (^)(BOOL nowChosen, BOOL succeeded))completion;

+ (NSString *)quickReactionEmoji;

+ (void)setQuickReactionEmoji:(NSString *)emoji;

+ (void)setQuickReactionEmoji:(NSString *)emoji completion:(void (^)(BOOL ok))completion;

+ (void)applyServerDefaultReactionType:(TDReactionType *)reactionType;

+ (void)reactionChipsForMessage:(int64_t)messageId
						 inChat:(int64_t)chatId
					 completion:(void (^)(NSArray *chips))completion;

+ (void)availableReactionsForMessage:(int64_t)messageId
							  inChat:(int64_t)chatId
						  completion:(void (^)(TGReactionAvailability *availability))completion;

+ (void)addedReactionsForMessage:(int64_t)messageId
						  inChat:(int64_t)chatId
						   emoji:(NSString *)emoji
						  offset:(NSString *)offset
						   limit:(NSInteger)limit
					  completion:(void (^)(NSArray *reactors,
									 NSString *nextOffset,
									 NSInteger totalCount,
									 TDError *error))completion;

+ (void)paidReactorsForMessage:(int64_t)messageId
						inChat:(int64_t)chatId
					completion:(void (^)(NSArray *reactors))completion;

+ (void)reactionUsageForMessage:(int64_t)messageId
						 inChat:(int64_t)chatId
					 completion:(void (^)(NSArray *chosenEmoji,
									NSArray *existingReactionTypes,
									NSInteger usedCount,
									NSInteger maxCount,
									BOOL canAddMore))completion;

+ (void)unreadReactionsInChat:(int64_t)chatId
				fromMessageId:(int64_t)fromMessageId
						limit:(NSInteger)limit
				   completion:(void (^)(NSArray *messageIds))completion;

+ (void)unreadReactionsInChat:(int64_t)chatId
					 threadId:(int64_t)threadId
		  directMessagesTopic:(int64_t)directMessagesTopicId
				   savedTopic:(int64_t)savedTopicId
				fromMessageId:(int64_t)fromMessageId
						limit:(NSInteger)limit
				   completion:(void (^)(NSArray *messageIds))completion;

+ (void)reactionPermissionsForMessage:(int64_t)messageId
							   inChat:(int64_t)chatId
						   completion:(void (^)(BOOL canDelete,
										  BOOL canReport))completion;

+ (void)deleteReactionsFromSender:(int64_t)senderId
						onMessage:(int64_t)messageId
						   inChat:(int64_t)chatId;

+ (void)deleteReactionsFromSender:(int64_t)senderId
						onMessage:(int64_t)messageId
						   inChat:(int64_t)chatId
					   completion:(void (^)(BOOL ok))completion;

+ (void)deleteAllRecentReactionsFromSender:(int64_t)senderId
									inChat:(int64_t)chatId;

+ (void)deleteAllRecentReactionsFromSender:(int64_t)senderId
									inChat:(int64_t)chatId
								completion:(void (^)(BOOL ok))completion;

+ (void)reportReactionsFromSender:(int64_t)senderId
						onMessage:(int64_t)messageId
						   inChat:(int64_t)chatId;

+ (void)reportReactionsFromSender:(int64_t)senderId
						onMessage:(int64_t)messageId
						   inChat:(int64_t)chatId
					   completion:(void (^)(BOOL ok))completion;

+ (void)availableReactionsInChat:(int64_t)chatId
					  completion:(void (^)(NSArray *emojis,
									 BOOL allowsAll,
									 NSInteger maxCount,
									 BOOL hasAnyReactionsAllowed))completion;

+ (TGReactionEmojiLookup)customEmojiLookup;

+ (NSString *)savedMessagesTagLabelForEmoji:(NSString *)emoji inChat:(int64_t)chatId;

+ (id)addCustomEmojiResolvedObserver:(void (^)(void))handler;

@end

#import "TGReactionService+Facade.h"
