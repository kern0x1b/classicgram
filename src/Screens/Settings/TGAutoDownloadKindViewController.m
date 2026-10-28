#import "TGAutoDownloadKindViewController.h"
#import "TGAutoDownloadKindScreen.h"
#import "TGActionSheetIndexBuilder.h"
#import "TGActionSheet.h"
#import "TGAutoDownloadDraft.h"
#import "TGAutoDownloadPresets.h"
#import "TGAutoDownloadSettings.h"
#import "TGSettingsService.h"
#import "TGByteFormat.h"
#import "TGSnackbar.h"
#import "TGStrings.h"
#import "TGTableRow.h"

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

@interface TGAutoDownloadKindViewController () <TGAutoDownloadKindScreenSource, UIActionSheetDelegate>

@property (nonatomic, copy) NSString *networkKind;
@property (nonatomic, strong) TGAutoDownloadDraft *draft;

@end

@implementation TGAutoDownloadKindViewController

- (instancetype)initWithNetworkKind:(NSString *)kind {
	__block __weak TGAutoDownloadKindViewController *source = nil;
	self = [super initWithBuilder:^{ return TGAutoDownloadKindScreenBuild(source); } style:TGAutoDownloadKindScreenStyle()];
	if (!self)
		return nil;
	source = self;
	_networkKind = [kind copy];
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	[self loadAutoDownloadValues];
}

- (void)loadAutoDownloadValues {
	TDAutoDownloadSettings *stored = [TGSettingsService autoDownloadSettingsForNetwork:TGAutoDownloadNetworkTypeNamed(self.networkKind)];
	if (stored) {
		self.draft = [TGAutoDownloadDraft draftFromSettings:stored];
		[self refreshScreen];
		return;
	}
	__weak typeof(self) weakSelf = self;
	[TGSettingsService autoDownloadPresetNamed:@"medium"
									completion:^(TDAutoDownloadSettings *preset, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.draft = [TGAutoDownloadDraft draftFromSettings:preset];
		[strongSelf refreshScreen];
	}];
}

- (NSString *)screenTitle {
	NSInteger index = [[TGAutoDownloadPresets networkKinds] indexOfObject:self.networkKind ?: @""];
	if (index == NSNotFound)
		return TGStr_AutoDownloadSettings_Title();
	return [TGAutoDownloadPresets networkTitles][index];
}

- (BOOL)autoDownloadEnabled {
	if (!self.draft)
		return NO;
	return self.draft.isAutoDownloadEnabled;
}

- (void)setAutoDownloadEnabled:(BOOL)on {
	[self editDraft:^(TGAutoDownloadDraft *draft) {
		draft.isAutoDownloadEnabled = on;
	}];
}

- (NSArray *)mediaRows {
	if (!self.draft)
		return @[];
	BOOL enabled = [self autoDownloadEnabled];
	NSArray *keys = TGAutoDownloadKindKeys();
	NSArray *titles = TGAutoDownloadKindTitles();
	__weak typeof(self) weakSelf = self;
	NSMutableArray *rows = [NSMutableArray array];
	for (NSUInteger i = 0; i < keys.count; i++) {
		NSInteger index = (NSInteger)i;
		NSString *identifier = [@"limit." stringByAppendingString:keys[i]];
		TGTableRow *row = [TGTableRow disclosureRowWithIdentifier:identifier
			title:titles[i]
			detail:TGAutoDownloadLimitTitle(TGAutoDownloadDraftLimit(self.draft, index))
			action:^{
				[weakSelf chooseLimitAtIndex:index identifier:identifier];
			}];
		[rows addObject:[[row styledWithTitleStyle:TGTableTextStyleBold17
			detailStyle:TGTableTextStyleSystem
			detailLines:1
			disclosed:YES] disabledWhen:!enabled]];
	}
	return rows;
}

- (NSArray *)loadingRows {
	if (!self.draft)
		return @[];
	BOOL enabled = [self autoDownloadEnabled];
	NSArray *keys = TGAutoDownloadPreloadKeys();
	NSArray *titles = TGAutoDownloadPreloadTitles();
	__weak typeof(self) weakSelf = self;
	NSMutableArray *rows = [NSMutableArray array];
	for (NSUInteger i = 0; i < keys.count; i++) {
		NSInteger index = (NSInteger)i;
		TGTableRow *row = [TGTableRow switchRowWithIdentifier:[@"preload." stringByAppendingString:keys[i]]
			title:titles[i]
			on:TGAutoDownloadDraftPreload(self.draft, index)
			changed:^(BOOL on) {
				[weakSelf setPreload:on atIndex:index];
			}];
		[rows addObject:[[row styledWithTitleStyle:TGTableTextStyleBold17
			detailStyle:TGTableTextStyleSystem
			detailLines:1
			disclosed:NO] disabledWhen:!enabled]];
	}
	return rows;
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
	[TGAutoDownloadPresets rememberPreset:nil forNetwork:self.networkKind];
	[self refreshScreen];

	__weak typeof(self) weakSelf = self;
	[TGSettingsService setAutoDownloadSettings:[self.draft settings]
									forNetwork:TGAutoDownloadNetworkTypeNamed(self.networkKind)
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
	[self showSheet:sheet forRowWithIdentifier:@"preset"];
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
	NSArray *names = [TGAutoDownloadPresets presetNames];
	if (index < 0 || index >= (NSInteger)names.count)
		return;
	NSString *name = names[index];
	__weak typeof(self) weakSelf = self;
	[TGSettingsService autoDownloadPresetNamed:name
									completion:^(TDAutoDownloadSettings *preset, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (!preset) {
			[TGSnackbar showInView:strongSelf.view
							   text:TGStr_Toast_CouldNotChangeAutoDownloadSettings()
							seconds:2
						   onCommit:nil];
			return;
		}
		TDAutoDownloadSettings *previous = [strongSelf.draft settings];
		NSString *previousPresetName = [TGAutoDownloadPresets presetNameForNetwork:strongSelf.networkKind];
		TGAutoDownloadDraft *next = [TGAutoDownloadDraft draftFromSettings:preset];
		if (strongSelf.draft)
			next.useLessDataForCalls = strongSelf.draft.useLessDataForCalls;
		strongSelf.draft = next;
		[TGAutoDownloadPresets rememberPreset:name forNetwork:strongSelf.networkKind];
		[strongSelf refreshScreen];

		[TGSettingsService setAutoDownloadSettings:[next settings]
										forNetwork:TGAutoDownloadNetworkTypeNamed(strongSelf.networkKind)
										completion:^(TDError *saveError) {
			if (!saveError)
				return;
			__strong typeof(weakSelf) innerSelf = weakSelf;
			if (!innerSelf)
				return;
			innerSelf.draft = [TGAutoDownloadDraft draftFromSettings:previous];
			[TGAutoDownloadPresets rememberPreset:previousPresetName forNetwork:innerSelf.networkKind];
			[innerSelf refreshScreen];
			[TGSnackbar showInView:innerSelf.view
							   text:TGStr_Toast_CouldNotChangeAutoDownloadSettings()
							seconds:2
						   onCommit:nil];
		}];
	}];
}

@end
