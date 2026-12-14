#import <Foundation/Foundation.h>

@class TDAudios;
@class TDError;
@class TDFormattedText;
@class TDPhoneNumberInfo;
@class TDSticker;
@class TDUser;
@class TDUserFullInfo;

@interface TGAccountInfoService : NSObject

+ (void)accountWithPhoneDetailsWithCompletion:(void (^)(TDUser *_Nullable user, TDPhoneNumberInfo *_Nullable phoneInfo, TDError *_Nullable error))completion;

+ (void)callingCodePrefillWithCompletion:(void (^)(NSString *_Nullable prefill, TDError *_Nullable error))completion;

+ (void)bioForCurrentUserWithCompletion:(void (^)(TDFormattedText *_Nullable bio, TDError *_Nullable error))completion;

+ (void)profileAudiosForCurrentUserWithOffset:(NSInteger)offset limit:(NSInteger)limit completion:(void (^)(TDAudios *_Nullable audios, TDError *_Nullable error))completion;

+ (void)publicLinkWithCompletion:(void (^)(NSString *_Nullable url, NSInteger expiresIn, TDError *_Nullable error))completion;

+ (void)emojiStatusStickerForCurrentUserWithCompletion:(void (^)(TDSticker *_Nullable sticker, TDError *_Nullable error))completion;

+ (void)profileInfoWithPersonalChatTitleWithCompletion:(void (^)(TDUser *_Nullable user, TDUserFullInfo *_Nullable fullInfo))completion titleCompletion:(void (^)(NSString *_Nullable personalChatTitle))titleCompletion;

@end

#import "TGAccountInfoService+Facade.h"
