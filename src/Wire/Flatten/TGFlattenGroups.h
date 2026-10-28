#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

NSString *TGGroupProfileTabName(NSString * _Nullable type);
NSArray *TGPermissionKeys(void);
NSArray *TGAdminRightKeys(void);
NSDictionary *TGBuildFlags(NSDictionary * _Nullable source, NSArray *keys, NSString *type);
NSDictionary *TGReadFlags(NSDictionary * _Nullable source, NSArray *keys);
NSString *TGStatusName(NSString * _Nullable type);
NSString *TGTitleForAdministratorRightKey(NSString * _Nullable key);
NSString *TGTitleForMemberPermissionKey(NSString * _Nullable key);
NSDictionary *TGMentionCandidate(int64_t userId, NSString * _Nullable username,
	NSString * _Nullable firstName, NSString * _Nullable lastName,
	NSString * _Nullable fallbackName);

NS_ASSUME_NONNULL_END
