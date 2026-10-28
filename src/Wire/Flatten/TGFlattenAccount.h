#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

NSString *TGAccountCodeDescription(NSDictionary * _Nullable type, NSString * _Nullable phone);
NSString *TGAccountNextTitle(NSDictionary * _Nullable type);
NSDictionary * _Nullable TGAccountCodeInfoDict(NSDictionary * _Nullable codeInfo);
NSDictionary * _Nullable TGAccountEmailCodeInfo(NSDictionary * _Nullable codeInfo);

NS_ASSUME_NONNULL_END
