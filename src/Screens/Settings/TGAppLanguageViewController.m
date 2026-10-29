#import "TGAppLanguageViewController.h"
#import "TDLib.h"
#import "TGAppLanguageScreen.h"
#import "TGInAppNotificationPreferences.h"
#import "TGListLoadFailure.h"
#import "TGLocalization.h"
#import "TGClient.h"
#import "TGClient+TDSenders.h"
#import "TGSettingsService.h"
#import "TGTableRow.h"
#import "TGTheme.h"
#import "TGStrings.h"

@interface TGAppLanguageViewController () <TGAppLanguageScreenSource>

@property (nonatomic, strong) NSArray<TDLanguagePackInfo *> *languages;
@property (nonatomic, strong) NSString *currentLanguage;
@property (nonatomic, assign) BOOL languagesLoaded;
@property (nonatomic, assign) BOOL languagesFailed;
@property (nonatomic, strong) NSString *suggestedLanguage;

@end

@implementation TGAppLanguageViewController

- (instancetype)init {
	__block __weak TGAppLanguageViewController *source = nil;
	self = [super initWithBuilder:^{ return TGAppLanguageScreenBuild(source); } style:TGAppLanguageScreenStyle()];
	if (!self)
		return nil;
	source = self;
	_languages = @[];
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	[self loadLanguages];
}

- (void)loadLanguages {
	__weak typeof(self) weakSelf = self;
	[TGSettingsService languagePacksWithCompletion:^(NSArray *packs,
		NSString *current,
		BOOL failed) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.languagesFailed = failed;
		if (!failed)
			strongSelf.languages = [packs isKindOfClass:[NSArray class]] ? packs : @[];
		strongSelf.currentLanguage = current;
		strongSelf.languagesLoaded = YES;
		[strongSelf refreshScreen];
	}];
	[[TGClient shared] tdGetCountryCodeWithCompletion:^(TDText *text, TDError *error) {
		NSString *countryCode = error ? nil : text.text;
		if (!countryCode.length)
			return;
		[TGSettingsService preferredLanguageForCountry:countryCode completion:^(TDText *languageText, TDError *languageError) {
			__strong typeof(weakSelf) strongSelf = weakSelf;
			if (!strongSelf)
				return;
			strongSelf.suggestedLanguage = languageError ? nil : languageText.text;
			[strongSelf refreshScreen];
		}];
	}];
}

- (BOOL)isLoading {
	return !self.languagesLoaded && !TGListShowsLoadFailureNotice(self.languagesFailed, self.languages.count);
}

- (BOOL)loadFailedNotice {
	return TGListShowsLoadFailureNotice(self.languagesFailed, self.languages.count);
}

- (BOOL)showsTranslateButton {
	return [TGInAppNotificationPreferences showTranslateButton];
}

- (void)setShowsTranslateButton:(BOOL)on {
	[[NSUserDefaults standardUserDefaults] setBool:on forKey:TGSettingsShowTranslateKey];
	[[NSUserDefaults standardUserDefaults] synchronize];
}

- (NSArray *)languageRows {
	__weak typeof(self) weakSelf = self;
	NSMutableArray *rows = [NSMutableArray array];
	for (TDLanguagePackInfo *language in self.languages) {
		NSString *packId = language.identifier;
		NSString *nativeName = language.nativeName;
		NSString *englishName = language.name;
		if (!nativeName.length)
			NSLog(@"language pack %@ has no native name", packId);
		NSString *languageName = nativeName;

		NSMutableArray *parts = [NSMutableArray array];
		if (englishName.length && ![englishName isEqualToString:languageName])
			[parts addObject:englishName];
		if (language.isInstalled)
			[parts addObject:TGStr_Localization_Downloaded()];
		if (self.suggestedLanguage.length && [self.suggestedLanguage isEqualToString:packId])
			[parts addObject:TGStr_Localization_SuggestedHere()];

		TGTableRow *row = [TGTableRow subtitleRowWithIdentifier:[NSString stringWithFormat:@"language.%@", packId]
			title:languageName.length ? languageName : TGStr_Settings_AppLanguage()
			subtitle:[parts componentsJoinedByString:@" - "]
			action:^{
				[weakSelf tapLanguage:language];
			}];
		row = [row styledWithTitleStyle:TGTableTextStyleBold17
			detailStyle:TGTableTextStyleSystem
			detailLines:1
			disclosed:NO];
		row = [row checkedWhen:[packId isEqualToString:self.currentLanguage]];
		if ([self canDeleteLanguagePack:language]) {
			row.removeTitle = TGStr_Common_Delete();
			row.removeAction = ^{
				[weakSelf deleteLanguagePackWithId:packId];
			};
		}
		[rows addObject:row];
	}
	return rows;
}

- (BOOL)canDeleteLanguagePack:(TDLanguagePackInfo *)language {
	if (!language.isInstalled)
		return NO;
	NSString *packId = language.identifier;
	if ([packId isEqualToString:@"en"])
		return NO;
	return ![packId isEqualToString:self.currentLanguage];
}

- (void)deleteLanguagePackWithId:(NSString *)packId {
	__weak typeof(self) weakSelf = self;
	[TGSettingsService deleteLanguagePack:packId completion:^(BOOL deleted) {
		(void)deleted;
		[weakSelf loadLanguages];
	}];
}

- (void)tapLanguage:(TDLanguagePackInfo *)language {
	NSString *packId = language.identifier;
	if (![packId isEqualToString:@"en"] && !language.pluralCode.length) {
		NSLog(@"language pack %@ has no plural code", packId);
		[self showLanguageUnavailableAlert];
		return;
	}
	NSString *previousLanguage = self.currentLanguage;
	[TGSettingsService setLanguage:packId];
	[TGSettingsService synchronizeLanguagePack:packId];
	self.currentLanguage = packId;
	[self refreshScreen];

	if ([packId isEqualToString:@"en"]) {
		[[TGLocalization shared] clearInstalledPack];
		return;
	}
	NSString *pluralCode = language.pluralCode;
	BOOL rtl = language.isRtl;
	__weak typeof(self) weakSelf = self;
	[TGSettingsService languagePackStrings:packId keys:nil
								completion:^(NSDictionary *strings) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf || ![strongSelf.currentLanguage isEqualToString:packId])
			return;
		if (!strings) {
			[TGSettingsService setLanguage:previousLanguage];
			strongSelf.currentLanguage = previousLanguage;
			[strongSelf refreshScreen];
			[strongSelf showLanguageUnavailableAlert];
			return;
		}
		[[TGLocalization shared] installPackId:packId strings:strings pluralCode:pluralCode rtl:rtl];
	}];
}

- (void)showLanguageUnavailableAlert {
	UIAlertView *alert = [[UIAlertView alloc] initWithTitle:@""
													message:TGStr_Login_UnknownError()
												   delegate:nil
										  cancelButtonTitle:TGStr_Common_OK()
										  otherButtonTitles:nil];
	[alert show];
}

@end
