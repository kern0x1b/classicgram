#import <Foundation/Foundation.h>

@class TDAuthenticationCodeType;
@class TDReceivedGifts;
@class TDAudios;
@class TDUsernames;

NS_ASSUME_NONNULL_BEGIN

NSString *TGAccountCodeDescription(TDAuthenticationCodeType *_Nullable type, NSString *_Nullable phone);
NSString *TGAccountNextTitle(TDAuthenticationCodeType *_Nullable type);
NSInteger TGAccountCodeLength(TDAuthenticationCodeType *_Nullable type);

TDUsernames *TGAccountUsernamesWithLists(TDUsernames *usernames, NSArray<NSString *> *active, NSArray<NSString *> *disabled);

NSArray *TGAccountProfileAudioRows(TDAudios *audios);
NSArray *TGAccountGiftRows(TDReceivedGifts *gifts);

NS_ASSUME_NONNULL_END
