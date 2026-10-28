#import <Foundation/Foundation.h>

@class TDAuthenticationCodeType;
@class TDChatPhotos;
@class TDReceivedGifts;
@class TDUser;
@class TDUserFullInfo;
@class TDUsernames;
@class TDAudios;

NS_ASSUME_NONNULL_BEGIN

NSString *TGAccountCodeDescription(TDAuthenticationCodeType * _Nullable type, NSString * _Nullable phone);
NSString *TGAccountNextTitle(TDAuthenticationCodeType * _Nullable type);
NSInteger TGAccountCodeLength(TDAuthenticationCodeType * _Nullable type);

NSDictionary * _Nullable TGAccountUserRow(TDUser * _Nullable user);
NSDictionary * _Nullable TGAccountProfileRow(TDUser * _Nullable user, TDUserFullInfo * _Nullable fullInfo);
NSDictionary *TGAccountUsernamesRow(TDUsernames *usernames);
NSArray *TGAccountProfilePhotoRows(TDChatPhotos *photos);
NSArray *TGAccountProfileAudioRows(TDAudios *audios);
NSArray *TGAccountGiftRows(TDReceivedGifts *gifts);

NS_ASSUME_NONNULL_END
