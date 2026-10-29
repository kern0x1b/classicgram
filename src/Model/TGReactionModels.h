#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

NSArray *TGReactionTypedElements(id _Nullable value, Class expected);

@interface TGReactionChip : NSObject

@property (nonatomic, readonly, copy) NSString *emoji;
@property (nonatomic, readonly) NSInteger count;
@property (nonatomic, readonly) BOOL chosen;
@property (nonatomic, readonly) BOOL custom;
@property (nonatomic, readonly) BOOL paid;
@property (nonatomic, readonly, copy) NSString *customEmojiId;
@property (nonatomic, readonly) BOOL canGetAddedReactions;
@property (nonatomic, readonly, copy, nullable) NSString *label;

- (instancetype)initWithEmoji:(NSString *)emoji
						count:(NSInteger)count
					   chosen:(BOOL)chosen
					   custom:(BOOL)custom
						 paid:(BOOL)paid
				customEmojiId:(NSString *)customEmojiId
		 canGetAddedReactions:(BOOL)canGetAddedReactions
						label:(nullable NSString *)label;

- (TGReactionChip *)chipWithEmoji:(NSString *)emoji;

+ (NSString *)summaryOfChips:(NSArray<TGReactionChip *> *)chips;

@end

@interface TGReactionReactor : NSObject

@property (nonatomic, readonly) int64_t senderId;
@property (nonatomic, readonly, copy) NSString *name;
@property (nonatomic, readonly, copy) NSString *emoji;
@property (nonatomic, readonly, copy) NSString *customEmojiId;
@property (nonatomic, readonly) int32_t date;
@property (nonatomic, readonly) NSInteger stars;
@property (nonatomic, readonly) BOOL isTop;
@property (nonatomic, readonly) BOOL isAnonymous;

- (instancetype)initWithSenderId:(int64_t)senderId
							name:(NSString *)name
						   emoji:(NSString *)emoji
				   customEmojiId:(NSString *)customEmojiId
							date:(int32_t)date
						   stars:(NSInteger)stars
							 top:(BOOL)top
					   anonymous:(BOOL)anonymous;

- (TGReactionReactor *)reactorWithEmoji:(NSString *)emoji;

@end

@interface TGReactionAvailability : NSObject

@property (nonatomic, readonly, copy) NSArray<NSString *> *emoji;
@property (nonatomic, readonly, copy) NSSet<NSString *> *needsPremiumEmoji;
@property (nonatomic, readonly, copy) NSString *reason;

- (instancetype)initWithEmoji:(NSArray<NSString *> *)emoji
			needsPremiumEmoji:(NSSet<NSString *> *)needsPremiumEmoji
					   reason:(NSString *)reason;

@end

NS_ASSUME_NONNULL_END
