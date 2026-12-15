#import <Foundation/Foundation.h>

@class TDUserPrivacySettingRules;

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, TGPrivacyBaseValue) {
	TGPrivacyBaseValueUnknown,
	TGPrivacyBaseValueEverybody,
	TGPrivacyBaseValueContacts,
	TGPrivacyBaseValueNobody,
};

NSString *_Nullable TGPrivacyBaseValueName(TGPrivacyBaseValue value);
TGPrivacyBaseValue TGPrivacyBaseValueNamed(NSString *name);

@interface TGPrivacyRule : NSObject

@property (nonatomic, readonly) TGPrivacyBaseValue value;
@property (nonatomic, readonly, copy) NSArray<NSNumber *> *allowedUserIds;
@property (nonatomic, readonly, copy) NSArray<NSNumber *> *restrictedUserIds;
@property (nonatomic, readonly, copy) NSArray<NSNumber *> *allowedChatIds;
@property (nonatomic, readonly, copy) NSArray<NSNumber *> *restrictedChatIds;
@property (nonatomic, readonly) BOOL allowBots;
@property (nonatomic, readonly) BOOL restrictBots;
@property (nonatomic, readonly) BOOL allowPremiumUsers;

- (instancetype)initWithValue:(TGPrivacyBaseValue)value
			   allowedUserIds:(NSArray<NSNumber *> *)allowedUserIds
			restrictedUserIds:(NSArray<NSNumber *> *)restrictedUserIds
			   allowedChatIds:(NSArray<NSNumber *> *)allowedChatIds
			restrictedChatIds:(NSArray<NSNumber *> *)restrictedChatIds
					allowBots:(BOOL)allowBots
				 restrictBots:(BOOL)restrictBots
			allowPremiumUsers:(BOOL)allowPremiumUsers;

+ (instancetype)ruleFromRules:(TDUserPrivacySettingRules *)rules;

+ (nullable TDUserPrivacySettingRules *)rulesApplying:(TGPrivacyRule *)rule
											toCurrent:(TDUserPrivacySettingRules *)current;

+ (NSArray<NSNumber *> *)idsRemoving:(NSArray<NSNumber *> *)excluded
								from:(NSArray<NSNumber *> *)ids;

+ (BOOL)settingSupportsExceptions:(NSString *)setting;

@end

NS_ASSUME_NONNULL_END
