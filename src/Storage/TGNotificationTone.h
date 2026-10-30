#import <Foundation/Foundation.h>

extern const long long TGNotificationToneSystem;

@interface TGNotificationTone : NSObject

+ (NSArray *)builtInToneIds;
+ (NSArray *)builtInToneNames;
+ (long long)selectedToneId;
+ (void)setSelectedToneId:(long long)toneId;
+ (NSString *)nameForToneId:(long long)toneId;

@end
