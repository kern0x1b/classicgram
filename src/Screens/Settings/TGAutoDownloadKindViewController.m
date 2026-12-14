#import "TGAutoDownloadKindViewController.h"
#import "TGAutoDownloadKindListBridge.h"
#import "TGAutoDownloadKindModels.h"
#import "TGActionSheetIndexBuilder.h"
#import "TGActionSheet.h"
#import "TGAutoDownloadDraft.h"
#import "TGAutoDownloadPresets.h"
#import "TGAutoDownloadSettings.h"
#import "TGSettingsService.h"
#import "TGByteFormat.h"
#import "TGSnackbar.h"
#import "TGStrings.h"

static NSArray *TGAutoDownloadKindKeys(void) {
	return @[ @"maxPhotoSize", @"maxVideoSize", @"maxOtherSize" ];
}

static NSArray *TGAutoDownloadKindTitles(void) {
	return @[ TGStr_AutoDownloadSettings_Photos(),
		TGStr_AutoDownloadSettings_Videos(),
		TGStr_AutoDownloadSettings_FilesAndGifs() ];
}

static NSArray *TGAutoDownloadPreloadKeys(void) {
	return @[ @"preloadLargeVideos", @"preloadStories", @"preloadNextAudio" ];
}

static NSArray *TGAutoDownloadPreloadTitles(void) {
	return @[ TGStr_AutoDownloadSettings_PreloadVideo(),
		TGStr_Settings_PreloadStories(),
		TGStr_AutoDownloadSettings_PreloadNextAudioTitle() ];
}

static NSArray *TGAutoDownloadLimitsForIndex(NSInteger index) {
	if (index == 0)
		return @[ @0, @(102400), @(524288), @(1048576), @(5242880) ];
	return @[ @0, @(524288), @(1048576), @(5242880), @(10485760), @(52428800) ];
}

static NSString *TGAutoDownloadLimitTitle(long long bytes) {
	return bytes <= 0 ? TGStr_PrivacySettings_PasscodeOff() : TGUsageFormatBytes(bytes);
}

static long long TGAutoDownloadDraftLimit(TGAutoDownloadDraft *draft, NSInteger index) {
	if (index == 0)
		return draft.maxPhotoFileSize;
	if (index == 1)
		return draft.maxVideoFileSize;
	return draft.maxOtherFileSize;
}

static void TGAutoDownloadDraftSetLimit(TGAutoDownloadDraft *draft, NSInteger index, long long bytes) {
	if (index == 0)
		draft.maxPhotoFileSize = (int32_t)bytes;
	else if (index == 1)
		draft.maxVideoFileSize = bytes;
	else
		draft.maxOtherFileSize = bytes;
}

static BOOL TGAutoDownloadDraftPreload(TGAutoDownloadDraft *draft, NSInteger index) {
	if (index == 0)
		return draft.preloadLargeVideos;
	if (index == 1)
		return draft.preloadStories;
	return draft.preloadNextAudio;
}

static void TGAutoDownloadDraftSetPreload(TGAutoDownloadDraft *draft, NSInteger index, BOOL on) {
	if (index == 0)
		draft.preloadLargeVideos = on;
	else if (index == 1)
		draft.preloadStories = on;
	else
		draft.preloadNextAudio = on;
}

@interface TGAutoDownloadKindViewController () <TGAutoDownloadKindListHandler, UIActionSheetDelegate>

@property (nonatomic, strong) TGAutoDownloadKindListBridge *list;
@property (nonatomic, assign) TDNetworkTypeKind networkKind;
@property (nonatomic, strong) TGAutoDownloadDraft *draft;

@end

@implementation TGAutoDownloadKindViewController

- (instancetype)initWithNetworkKind:(TDNetworkTypeKind)kind {
	TGAutoDownloadKindListBridge *list = [[TGAutoDownloadKindListBridge alloc] init];
	self = [super initWithBridge:list];
	if (!self)
		return nil;
	self.list = list;
	list.handler = self;
	_networkKind = kind;
	return self;
}

- (NSDictionary *)modelsFromDraft {
	if (!self.draft)
		return @{};
	NSMutableArray *media = [NSMutableArray array];
	NSArray *keys = TGAutoDownloadKindKeys();
	NSArray *titles = TGAutoDownloadKindTitles();
	for (NSUInteger i = 0; i < keys.count; i++) {
		NSInteger index = (NSInteger)i;
		[media addObject:@{@"index": @(index), @"title": titles[i],
			@"detail": TGAutoDownloadLimitTitle(TGAutoDownloadDraftLimit(self.draft, index)), @"value": @NO}];
	}
	NSMutableArray *loading = [NSMutableArray array];
	NSArray *preloadKeys = TGAutoDownloadPreloadKeys();
	NSArray *preloadTitles = TGAutoDownloadPreloadTitles();
	for (NSUInteger i = 0; i < preloadKeys.count; i++) {
		NSInteger index = (NSInteger)i;
		[loading addObject:@{@"index": @(index), @"title": preloadTitles[i], @"detail": @"",
			@"value": @(TGAutoDownloadDraftPreload(self.draft, index))}];
	}
	return @{@"mediaRows": media, @"loadingRows": loading};
}

<<<<<<< HEAD
- (void)loadModelsWithCompletion:(void (^)(NSDictionary *modelsByList, NSError *error))completion {
	TDAutoDownloadSettings *stored = [TGSettingsService autoDownloadSettingsForNetwork:TGAutoDownloadNetworkType(self.networkKind)];
=======
- (void)loadModelsWithCompletion:(void (^)(TGAutoDownloadKindModels *container, NSError *error))completion {
	TDAutoDownloadSettings *stored = [TGSettingsService autoDownloadSettingsForNetwork:TGAutoDownloadNetworkTypeNamed(self.networkKind)];
>>>>>>> 609beca2a1f4a5b08b2b4bd0bee7c98262b3b874
	if (stored) {
		self.draft = [TGAutoDownloadDraft draftFromSettings:stored];
		TGAutoDownloadKindModels *container = [[TGAutoDownloadKindModels alloc] init];
		NSDictionary *models = [self modelsFromDraft];
		container.mediaRows = models[@"mediaRows"];
		container.loadingRows = models[@"loadingRows"];
		completion(container, nil);
		return;
	}
	__weak typeof(self) weakSelf = self;
	[TGSettingsService autoDownloadPreset:TGAutoDownloadPresetMedium
							   completion:^(TDAutoDownloadSettings *preset, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.draft = [TGAutoDownloadDraft draftFromSettings:preset];
		TGAutoDownloadKindModels *container = [[TGAutoDownloadKindModels alloc] init];
		NSDictionary *models = [strongSelf modelsFromDraft];
		container.mediaRows = models[@"mediaRows"];
		container.loadingRows = models[@"loadingRows"];
		completion(container, nil);
	}];
}

- (NSString *)screenTitle {
	NSString *title = [TGAutoDownloadPresets titleForNetwork:self.networkKind];
	return title ?: TGStr_AutoDownloadSettings_Title();
}

- (BOOL)autoDownloadEnabled {
	if (!self.draft)
		return NO;
	return self.draft.isAutoDownloadEnabled;
}

- (void)setAutoDownloadEnabled:(BOOL)value {
	[self editDraft:^(TGAutoDownloadDraft *draft) {
		draft.isAutoDownloadEnabled = value;
	}];
}

- (void)selectMediaRowsModel:(NSDictionary *)model {
	NSInteger index = [model[@"index"] integerValue];
	[self chooseLimitAtIndex:index identifier:[NSString stringWithFormat:@"section2_%ld", (long)index]];
}

- (void)setLoadingRowsModel:(NSDictionary *)model on:(BOOL)on {
	NSInteger index = [model[@"index"] integerValue];
	[self setPreload:on atIndex:index];
}

- (void)setPreload:(BOOL)on atIndex:(NSInteger)index {
	[self editDraft:^(TGAutoDownloadDraft *draft) {
		TGAutoDownloadDraftSetPreload(draft, index, on);
	}];
}

- (void)editDraft:(void (^)(TGAutoDownloadDraft *draft))edit {
	if (!self.draft)
		return;
	TDAutoDownloadSettings *previous = [self.draft settings];
	edit(self.draft);
	[self commitDraftFrom:previous];
}

- (void)commitDraftFrom:(TDAutoDownloadSettings *)previous {
	[TGAutoDownloadPresets rememberPreset:TGAutoDownloadPresetNone forNetwork:self.networkKind];
	[self refreshScreen];

	__weak typeof(self) weakSelf = self;
	[TGSettingsService setAutoDownloadSettings:[self.draft settings]
									forNetwork:TGAutoDownloadNetworkType(self.networkKind)
									completion:^(TDError *error) {
		if (!error)
			return;
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.draft = [TGAutoDownloadDraft draftFromSettings:previous];
		[strongSelf refreshScreen];
		[TGSnackbar showInView:strongSelf.view
						   text:TGStr_Toast_CouldNotChangeAutoDownloadSettings()
						seconds:2
					   onCommit:nil];
	}];
}

- (void)chooseLimitAtIndex:(NSInteger)index identifier:(NSString *)identifier {
	if (![self autoDownloadEnabled])
		return;
	NSMutableArray *titles = [NSMutableArray array];
	for (NSNumber *limit in TGAutoDownloadLimitsForIndex(index))
		[titles addObject:TGAutoDownloadLimitTitle(limit.longLongValue)];
	NSInteger cancelIndex;
	UIActionSheet *sheet = [TGActionSheetIndexBuilder
				sheetWithTitle:TGAutoDownloadKindTitles()[index]
					  delegate:self
				   otherTitles:titles
			  destructiveIndex:-1
				   cancelTitle:TGStr_Common_Cancel()
		destructiveButtonIndex:NULL
			 cancelButtonIndex:&cancelIndex];
	sheet.tag = 170 + index;
	[self showSheet:sheet forRowWithIdentifier:identifier];
}

- (void)choosePreset {
	NSInteger cancelIndex;
	UIActionSheet *sheet = [TGActionSheetIndexBuilder
				sheetWithTitle:[self screenTitle]
					  delegate:self
				   otherTitles:@[ TGStr_AutoDownloadSettings_DataUsageLow(),
					   TGStr_PhotoEditor_QualityMedium(),
					   TGStr_AutoDownloadSettings_DataUsageHigh() ]
			  destructiveIndex:-1
				   cancelTitle:TGStr_Common_Cancel()
		destructiveButtonIndex:NULL
			 cancelButtonIndex:&cancelIndex];
	sheet.tag = 179;
	[self showSheet:sheet forRowWithIdentifier:@"section4_row1"];
}

- (void)showSheet:(UIActionSheet *)sheet forRowWithIdentifier:(NSString *)identifier {
	CGRect rect = [self rectForRowWithIdentifier:identifier];
	if (UI_USER_INTERFACE_IDIOM() != UIUserInterfaceIdiomPad) {
		[sheet tg_showFromRect:rect inView:self.tableView];
		return;
	}
	[sheet showFromRect:rect inView:self.tableView animated:YES];
}

- (void)actionSheet:(UIActionSheet *)sheet clickedButtonAtIndex:(NSInteger)index {
	if (index == sheet.cancelButtonIndex)
		return;
	if (sheet.tag == 179) {
		[self applyPresetAtIndex:index];
		return;
	}
	NSInteger row = sheet.tag - 170;
	NSArray *keys = TGAutoDownloadKindKeys();
	if (row < 0 || row >= (NSInteger)keys.count)
		return;
	NSArray *limits = TGAutoDownloadLimitsForIndex(row);
	if (index < 0 || index >= (NSInteger)limits.count)
		return;
	NSNumber *limit = limits[index];
	[self editDraft:^(TGAutoDownloadDraft *draft) {
		TGAutoDownloadDraftSetLimit(draft, row, limit.longLongValue);
	}];
}

- (void)applyPresetAtIndex:(NSInteger)index {
	NSArray *presets = [TGAutoDownloadPresets presets];
	if (index < 0 || index >= (NSInteger)presets.count)
		return;
	TGAutoDownloadPreset preset = (TGAutoDownloadPreset)[presets[index] integerValue];
	__weak typeof(self) weakSelf = self;
	[TGSettingsService autoDownloadPreset:preset
							   completion:^(TDAutoDownloadSettings *presetSettings, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (!presetSettings) {
			[TGSnackbar showInView:strongSelf.view
							   text:TGStr_Toast_CouldNotChangeAutoDownloadSettings()
							seconds:2
						   onCommit:nil];
			return;
		}
		TDAutoDownloadSettings *previous = [strongSelf.draft settings];
		TGAutoDownloadPreset previousPreset = [TGAutoDownloadPresets presetForNetwork:strongSelf.networkKind];
		TGAutoDownloadDraft *next = [TGAutoDownloadDraft draftFromSettings:presetSettings];
		if (strongSelf.draft)
			next.useLessDataForCalls = strongSelf.draft.useLessDataForCalls;
		strongSelf.draft = next;
		[TGAutoDownloadPresets rememberPreset:preset forNetwork:strongSelf.networkKind];
		[strongSelf refreshScreen];

		[TGSettingsService setAutoDownloadSettings:[next settings]
										forNetwork:TGAutoDownloadNetworkType(strongSelf.networkKind)
										completion:^(TDError *saveError) {
			if (!saveError)
				return;
			__strong typeof(weakSelf) innerSelf = weakSelf;
			if (!innerSelf)
				return;
			innerSelf.draft = [TGAutoDownloadDraft draftFromSettings:previous];
			[TGAutoDownloadPresets rememberPreset:previousPreset forNetwork:innerSelf.networkKind];
			[innerSelf refreshScreen];
			[TGSnackbar showInView:innerSelf.view
							   text:TGStr_Toast_CouldNotChangeAutoDownloadSettings()
							seconds:2
						   onCommit:nil];
		}];
	}];
}

@end
