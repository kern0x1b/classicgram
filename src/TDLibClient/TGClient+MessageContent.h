#import "TGClient.h"

NS_ASSUME_NONNULL_BEGIN

extern NSString *const TGAnimatedEmojiClickedNotification;

extern const NSInteger kSelfDestructViewOnce;

@interface TGClient (MessageContent)

#pragma mark - text entities

- (void)parseMarkdown:(NSString *)text
		   completion:(void (^ _Nullable)(NSString *plainText, NSArray *entities))completion;

- (void)formattedTextFromMarkdown:(NSString *)text
						completion:(void (^ _Nullable)(NSString *text, NSArray *entities))completion;

TDTextEntity *TGCustomEmojiEntity(NSInteger offset, NSInteger length, long long customEmojiId);
TDTextEntity *TGMentionNameEntity(NSInteger offset, NSInteger length, int64_t userId);

- (void)sendMarkdown:(NSString *)text
				 toChat:(int64_t)chatId
				 thread:(int64_t)threadId
	directMessagesTopic:(int64_t)directMessagesTopicId
			 savedTopic:(int64_t)savedTopicId
				replyTo:(int64_t)replyToId;

- (void)editCaptionOfMessage:(int64_t)messageId
					  inChat:(int64_t)chatId
					 caption:(NSString *)caption
					entities:(nullable NSArray *)entities
	  showCaptionAboveMedia:(BOOL)showCaptionAboveMedia
				  completion:(void (^ _Nullable)(BOOL ok))completion;

- (void)editMessageWithMarkdown:(int64_t)messageId
						 inChat:(int64_t)chatId
						   text:(NSString *)text
			 linkPreviewOptions:(nullable NSDictionary *)linkPreviewOptions
					 completion:(void (^ _Nullable)(BOOL ok))completion;

- (void)actualAuthorOfMessage:(int64_t)messageId
					   inChat:(int64_t)chatId
				   completion:(void (^ _Nullable)(NSString *name, int64_t userId))completion;

#pragma mark - inspecting media

- (void)hasMediaForMessage:(int64_t)messageId
					inChat:(int64_t)chatId
				completion:(void (^ _Nullable)(BOOL hasMedia))completion;

- (NSString *)placeholderTextForContentKind:(TDMessageContentKind)kind;

#pragma mark - sending media

- (void)sendVenueWithTitle:(NSString *)title
				   address:(NSString *)address
				  latitude:(double)latitude
				 longitude:(double)longitude
					toChat:(int64_t)chatId
				   replyTo:(int64_t)replyToId
				   options:(nullable NSDictionary *)options
				completion:(void (^_Nullable)(TDMessage *message, TDError *error))completion;

- (void)sendLiveLocationWithLatitude:(double)latitude
						   longitude:(double)longitude
							 heading:(NSInteger)heading
							accuracy:(double)accuracy
							  period:(NSInteger)period
							  toChat:(int64_t)chatId
							 replyTo:(int64_t)replyToId
						  completion:(void (^ _Nullable)(TDMessage *_Nullable message, TDError *_Nullable error))completion;

- (void)updateLiveLocation:(int64_t)messageId
					inChat:(int64_t)chatId
				  latitude:(double)latitude
				 longitude:(double)longitude
				   heading:(NSInteger)heading
				  accuracy:(double)accuracy
				completion:(void (^ _Nullable)(BOOL ok, NSInteger errorCode))completion;

- (void)stopLiveLocation:(int64_t)messageId
				   inChat:(int64_t)chatId
			   completion:(void (^ _Nullable)(BOOL ok, NSInteger errorCode))completion;

- (void)sendDice:(NSString *)emoji
				 toChat:(int64_t)chatId
				 thread:(int64_t)threadId
	directMessagesTopic:(int64_t)directMessagesTopicId
			 savedTopic:(int64_t)savedTopicId;

#pragma mark - polls

- (void)votersForPollOption:(NSInteger)optionIndex
				  ofMessage:(int64_t)messageId
					 inChat:(int64_t)chatId
					 offset:(NSInteger)offset
					  limit:(NSInteger)limit
				 completion:(void (^ _Nullable)(BOOL ok, NSArray *voters, NSInteger total))completion;

#pragma mark - odds and ends

- (void)translateMessage:(int64_t)messageId
				  inChat:(int64_t)chatId
			  toLanguage:(NSString *)languageCode
			  completion:(void (^ _Nullable)(NSString *text))completion;

- (void)mapThumbnailForLatitude:(double)latitude
					  longitude:(double)longitude
						   zoom:(NSInteger)zoom
						  width:(NSInteger)width
						 height:(NSInteger)height
						  scale:(NSInteger)scale
						 inChat:(int64_t)chatId
					 completion:(void (^ _Nullable)(TDFile *_Nullable file, TDError *_Nullable error))completion;

@end

NS_ASSUME_NONNULL_END
