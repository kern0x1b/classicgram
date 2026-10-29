#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@class TDUser;

NSString *TGFirstUsername(TDUser * _Nullable user);
NSDictionary * _Nullable TGFlatUser(TDUser * _Nullable u);
NSDictionary * _Nullable TGBirthdateInfo(id _Nullable value);
BOOL TGBirthdateIsToday(NSDictionary * _Nullable birthdate);

NS_ASSUME_NONNULL_END
