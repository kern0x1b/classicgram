#import <Foundation/Foundation.h>

@interface TGPrivacySettings : NSObject

+ (NSArray *)privacySettingNames;

+ (NSString *)titleForPrivacySetting:(NSString *)setting;

@end
