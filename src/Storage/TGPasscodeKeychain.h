#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

NSDictionary * _Nullable TGPasscodeKeychainReadRecord(OSStatus * _Nullable outStatus);
BOOL TGPasscodeKeychainWriteRecord(NSDictionary *record);
BOOL TGPasscodeKeychainDeleteRecord(void);

NSDictionary * _Nullable TGPasscodeMakeRecord(NSString *passcode, BOOL simple);
NSDictionary *TGPasscodeMakeLegacyRecord(NSString *legacyDigest);
BOOL TGPasscodeRecordMatches(NSDictionary *record, NSString *passcode);

NS_ASSUME_NONNULL_END
