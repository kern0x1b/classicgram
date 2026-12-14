#import <Foundation/Foundation.h>

@class TDBotVerification;
@class TDEmojiStatus;
@class TDError;
@class TDSticker;
@class TDUser;

@interface TGContactsService : NSObject
+ (void)resolveContactQRCode:(NSString *)payload
				  completion:(void (^)(TDUser *user, BOOL recognizedCode, TDError *error))completion;
+ (void)emojiStatusForUser:(int64_t)userId completion:(void (^)(TDEmojiStatus *_Nullable status, TDSticker *_Nullable sticker, TDError *_Nullable error))completion;
+ (void)emojiStatusForChat:(int64_t)chatId completion:(void (^)(TDEmojiStatus *_Nullable status, TDSticker *_Nullable sticker, TDError *_Nullable error))completion;
+ (void)botVerificationForUser:(int64_t)userId completion:(void (^)(TDBotVerification *_Nullable verification, TDSticker *_Nullable sticker, TDError *_Nullable error))completion;
+ (void)botVerificationForChat:(int64_t)chatId completion:(void (^)(TDBotVerification *_Nullable verification, TDSticker *_Nullable sticker, TDError *_Nullable error))completion;
+ (void)userForToken:(NSString *)token completion:(void (^)(TDUser *_Nullable user, TDError *_Nullable error))completion;
+ (void)userIdForUsername:(NSString *)username completion:(void (^)(int64_t userId, TDError *_Nullable error))completion;
+ (void)userForUsername:(NSString *)username completion:(void (^)(TDUser *_Nullable user, TDError *_Nullable error))completion;
+ (void)noteAndCommonGroupsForUser:(int64_t)userId
					noteCompletion:(void (^)(NSString *note, TDError *error))noteCompletion
			 commonGroupsCompletion:(void (^)(NSArray *chats, TDError *error))commonGroupsCompletion;

@end

#import "TGContactsService+Facade.h"
