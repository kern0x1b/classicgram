#import "TGAppLanguageViewController.h"
#import "TGAppLanguageListBridge.h"
#import "TGAppLanguageModels.h"
#import "TGLanguagePackRowModel.h"
#import "TDLib.h"
#import "TGPreferences.h"
#import "TGLocalization.h"
#import "TGLanguagePackDerivation.h"
#import "TGSettingsService.h"
#import "TGStrings.h"
#import "TGAlertView.h"

@interface TGAppLanguageViewController () <TGAppLanguageListHandler>
@property (nonatomic, strong) TGAppLanguageListBridge *list;
@property (nonatomic, strong) NSArray<TDLanguagePackInfo *> *languages;
@property (nonatomic, strong) NSString *currentLanguage;
@property (nonatomic, strong) NSString *suggestedLanguage;
@end

@implementation TGAppLanguageViewController

- (instancetype)init {
	TGAppLanguageListBridge *list = [[TGAppLanguageListBridge alloc] init];
	self = [super initWithBridge:list];
	if (self) {
		_list = list;
		list.handler = self;
		_languages = @[];
	}
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	[self loadSuggestedLanguage];
}

- (void)loadSuggestedLanguage {
	__weak typeof(self) weakSelf = self;
	[TGSettingsService suggestedLanguageWithCompletion:^(TDText *languageText, TDError *languageError) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.suggestedLanguage = languageError ? nil : languageText.text;
		if (strongSelf.list.loaded)
			[strongSelf rebuildRows];
	}];
}

- (NSArray *)rowModels {
	NSMutableArray *rows = [NSMutableArray arrayWithCapacity:self.languages.count];
	for (TDLanguagePackInfo *language in self.languages)
		[rows addObject:[TGLanguagePackRowModel modelWithPack:language current:self.currentLanguage suggested:self.suggestedLanguage]];
	return rows;
}

- (void)rebuildRows {
	self.list.models = [self rowModels];
	[self refreshScreen];
}

- (void)loadModelsWithCompletion:(void (^)(TGAppLanguageModels *container, NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[TGSettingsService languagePacksWithCompletion:^(NSArray *packs, NSString *current, BOOL failed) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (!failed)
			strongSelf.languages = [packs isKindOfClass:[NSArray class]] ? packs : @[];
		strongSelf.currentLanguage = current;
		if (failed && !strongSelf.languages.count) {
			TGAppLanguageModels *container = [[TGAppLanguageModels alloc] init];
			container.models = @[];
			completion(container, [NSError errorWithDomain:@"TGAppLanguage" code:0 userInfo:nil]);
			return;
		}
		TGAppLanguageModels *container = [[TGAppLanguageModels alloc] init];
		container.models = [strongSelf rowModels];
		completion(container, nil);
	}];
}

- (BOOL)showsTranslateButton {
	return [TGPreferences showsTranslateButton];
}

- (void)setShowsTranslateButton:(BOOL)value {
	[TGPreferences setShowsTranslateButton:value];
}

- (void)selectModel:(TGLanguagePackRowModel *)model {
	[self tapLanguage:model.language];
}

- (void)removeModel:(TGLanguagePackRowModel *)model {
	[self deleteLanguagePackWithId:model.language.identifier];
}

- (void)deleteLanguagePackWithId:(NSString *)packId {
	__weak typeof(self) weakSelf = self;
	[TGSettingsService deleteLanguagePack:packId completion:^(BOOL deleted) {
		(void)deleted;
		[weakSelf reloadLanguages];
	}];
}

- (void)reloadLanguages {
	__weak typeof(self) weakSelf = self;
	[self.list loadWithCompletion:^(NSError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (strongSelf)
			[strongSelf refreshScreen];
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
	[self rebuildRows];

	if ([packId isEqualToString:@"en"]) {
		[[TGLocalization shared] clearInstalledPack];
		return;
	}
	NSString *pluralCode = language.pluralCode;
	BOOL rtl = language.isRtl;
	__weak typeof(self) weakSelf = self;
	[TGSettingsService languagePackStrings:packId keys:@[]
								completion:^(TDLanguagePackStrings *result, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf || ![strongSelf.currentLanguage isEqualToString:packId])
			return;
		if (error != nil) {
			[TGSettingsService setLanguage:previousLanguage];
			strongSelf.currentLanguage = previousLanguage;
			[strongSelf rebuildRows];
			[strongSelf showLanguageUnavailableAlert];
			return;
		}
		[[TGLocalization shared] installPackId:packId strings:TGLanguagePackRuntimeStrings(result) pluralCode:pluralCode rtl:rtl];
	}];
}

- (void)showLanguageUnavailableAlert {
	TGAlertView *alert = [[TGAlertView alloc] initWithTitle:@""
													message:TGStr_Login_UnknownError()
												   delegate:nil
										  cancelButtonTitle:TGStr_Common_OK()
										  otherButtonTitles:nil];
	[alert show];
}

@end
