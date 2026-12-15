#import <Foundation/Foundation.h>

extern NSString *const TGLocalizationDidChangeNotification;

NSString *TGLocalizationBundledString(NSString *language, NSString *key);
NSArray *TGLocalizationBundledKeys(NSString *language);

#ifdef __cplusplus
extern "C" {
#endif

NSString *TGLocalizedString(NSString *key);
NSString *TGLocalizedLiteralPercent(NSString *text);
NSString *TGLocalizedPlural(NSString *key, NSInteger count);

#ifdef __cplusplus
}
#endif

BOOL TGLocalizedIsRTL(void);

@interface TGLocalization : NSObject

+ (instancetype)shared;

+ (NSString *)defaultLanguagePackId;

- (void)installPackId:(NSString *)packId strings:(NSDictionary *)strings;

- (void)installPackId:(NSString *)packId
			  strings:(NSDictionary *)strings
		   pluralCode:(NSString *)pluralCode
				  rtl:(BOOL)rtl;

- (void)clearInstalledPack;

- (BOOL)wantsSystemLanguagePack;
- (NSString *)systemLanguageCode;
- (NSString *)systemLanguagePackId;
- (void)rememberSystemLanguagePackAttempt;

- (BOOL)installedPackIsRTL;

@end
