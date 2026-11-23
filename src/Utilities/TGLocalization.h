#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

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

NSTextAlignment TGLocalizedLeadingTextAlignment(void);

UIImage *TGLocalizedDirectionalStretchableImage(UIImage *image, NSInteger leftCapWidth);

UIImage *TGLocalizedDirectionalImage(UIImage *image);

BOOL TGLocalizedIsRTL(void);

CGRect TGLocalizedMirroredRect(CGRect rect, CGFloat containerWidth);

void TGApplyRTLHeaderMirroring(UIView *headerOrFooterView);

@interface TGLocalization : NSObject

+ (instancetype)shared;

+ (NSString *)defaultLanguagePackId;

- (void)loadInstalledPack;

- (void)installPackId:(NSString *)packId strings:(NSDictionary *)strings;

- (void)installPackId:(NSString *)packId
			  strings:(NSDictionary *)strings
		   pluralCode:(NSString *)pluralCode
				  rtl:(BOOL)rtl;

- (void)clearInstalledPack;

- (NSString *)installedPackId;

- (BOOL)wantsSystemLanguagePack;
- (NSString *)systemLanguageCode;
- (NSString *)systemLanguagePackId;
- (void)rememberSystemLanguagePackAttempt;

- (NSString *)installedPackPluralCode;

- (BOOL)installedPackIsRTL;

- (id)localizedValueForKey:(NSString *)key;

@end
