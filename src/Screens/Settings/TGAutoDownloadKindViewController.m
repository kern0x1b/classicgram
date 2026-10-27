#import "TGAutoDownloadKindViewController.h"
#import "TGAutoDownloadKindScreen.h"
#import "TGActionSheetIndexBuilder.h"
#import "TGActionSheet.h"
#import "TGAutoDownloadPresets.h"
#import "TGSettingsService.h"
#import "TGSettingsViewControllerInternal.h"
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

static NSArray *TGAutoDownloadLimitsForKey(NSString *key) {
	if ([key isEqualToString:@"maxPhotoSize"])
		return @[ @0, @(102400), @(524288), @(1048576), @(5242880) ];
	return @[ @0, @(524288), @(1048576), @(5242880), @(10485760), @(52428800) ];
}

static NSString *TGAutoDownloadLimitTitle(long long bytes) {
	return bytes <= 0 ? TGStr_PrivacySettings_PasscodeOff() : TGSettingsBytes(bytes);
}

@interface TGAutoDownloadKindViewController () <TGAutoDownloadKindScreenSource, UIActionSheetDelegate>

@property (nonatomic, copy) NSString *networkKind;
@property (nonatomic, strong) NSMutableDictionary *autoDownloadValues;

@end

@implementation TGAutoDownloadKindViewController

- (instancetype)initWithNetworkKind:(NSString *)kind {
	__block __weak TGAutoDownloadKindViewController *source = nil;
	self = [super initWithBuilder:^{ return TGAutoDownloadKindScreenBuild(source); } style:TGAutoDownloadKindScreenStyle()];
	if (!self)
		return nil;
	source = self;
	_networkKind = [kind copy];
	_autoDownloadValues = [NSMutableDictionary dictionary];
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	[self loadAutoDownloadValues];
}

- (void)loadAutoDownloadValues {
	NSDictionary *mirror = [TGSettingsService autoDownloadSettingsForNetworkType:self.networkKind];
	if ([mirror isKindOfClass:[NSDictionary class]] && mirror.count) {
		[self.autoDownloadValues addEntriesFromDictionary:mirror];
		[self refreshScreen];
		return;
	}
	__weak typeof(self) weakSelf = self;
	[TGSettingsService autoDownloadPresetNamed:@"medium"
									completion:^(NSDictionary *preset) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if ([preset isKindOfClass:[NSDictionary class]])
			[strongSelf.autoDownloadValues addEntriesFromDictionary:preset];
		[strongSelf refreshScreen];
	}];
}

- (NSString *)screenTitle {
	NSInteger index = [[TGSettingsViewController networkKinds] indexOfObject:self.networkKind ?: @""];
	if (index == NSNotFound)
		return TGStr_AutoDownloadSettings_Title();
	return [TGSettingsViewController networkTitles][index];
}

- (BOOL)autoDownloadEnabled {
	return [self.autoDownloadValues[@"enabled"] boolValue];
}

- (void)setAutoDownloadEnabled:(BOOL)on {
	NSDictionary *previousValues = [self.autoDownloadValues copy];
	self.autoDownloadValues[@"enabled"] = @(on);
	[self commitAutoDownloadValuesFrom:previousValues];
}

- (NSArray *)mediaRows {
	BOOL enabled = [self autoDownloadEnabled];
	NSArray *keys = TGAutoDownloadKindKeys();
	NSArray *titles = TGAutoDownloadKindTitles();
	__weak typeof(self) weakSelf = self;
	NSMutableArray *rows = [NSMutableArray array];
	for (NSUInteger i = 0; i < keys.count; i++) {
		NSString *key = keys[i];
		NSInteger index = (NSInteger)i;
		NSString *identifier = [@"limit." stringByAppendingString:key];
		TGTableRow *row = [TGTableRow disclosureRowWithIdentifier:identifier
			title:titles[i]
			detail:TGAutoDownloadLimitTitle([self.autoDownloadValues[key] longLongValue])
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
	BOOL enabled = [self autoDownloadEnabled];
	NSArray *keys = TGAutoDownloadPreloadKeys();
	NSArray *titles = TGAutoDownloadPreloadTitles();
	__weak typeof(self) weakSelf = self;
	NSMutableArray *rows = [NSMutableArray array];
	for (NSUInteger i = 0; i < keys.count; i++) {
		NSString *key = keys[i];
		TGTableRow *row = [TGTableRow switchRowWithIdentifier:[@"preload." stringByAppendingString:key]
			title:titles[i]
			on:[self.autoDownloadValues[key] boolValue]
			changed:^(BOOL on) {
				[weakSelf setPreload:on forKey:key];
			}];
		[rows addObject:[[row styledWithTitleStyle:TGTableTextStyleBold17
			detailStyle:TGTableTextStyleSystem
			detailLines:1
			disclosed:NO] disabledWhen:!enabled]];
	}
	return rows;
}

- (void)setPreload:(BOOL)on forKey:(NSString *)key {
	NSDictionary *previousValues = [self.autoDownloadValues copy];
	self.autoDownloadValues[key] = @(on);
	[self commitAutoDownloadValuesFrom:previousValues];
}

- (void)commitAutoDownloadValuesFrom:(NSDictionary *)previousValues {
	[TGAutoDownloadPresets rememberPreset:nil forNetwork:self.networkKind];
	[self refreshScreen];

	NSDictionary *values = [self.autoDownloadValues copy];
	NSString *kind = self.networkKind;
	__weak typeof(self) weakSelf = self;
	[TGSettingsService setAutoDownloadSettings:values
								forNetworkType:kind
									completion:^(BOOL ok) {
		if (ok)
			return;
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.autoDownloadValues = [previousValues mutableCopy];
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
	NSString *key = TGAutoDownloadKindKeys()[index];
	NSMutableArray *titles = [NSMutableArray array];
	for (NSNumber *limit in TGAutoDownloadLimitsForKey(key))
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
	NSString *key = keys[row];
	NSArray *limits = TGAutoDownloadLimitsForKey(key);
	if (index < 0 || index >= (NSInteger)limits.count)
		return;
	NSDictionary *previousValues = [self.autoDownloadValues copy];
	self.autoDownloadValues[key] = limits[index];
	[self commitAutoDownloadValuesFrom:previousValues];
}

- (void)applyPresetAtIndex:(NSInteger)index {
	NSArray *names = [TGSettingsViewController presetNames];
	if (index < 0 || index >= (NSInteger)names.count)
		return;
	__weak typeof(self) weakSelf = self;
	[TGSettingsService autoDownloadPresetNamed:names[index]
									completion:^(NSDictionary *preset) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (![preset isKindOfClass:[NSDictionary class]])
			return;
		NSDictionary *previousValues = [strongSelf.autoDownloadValues copy];
		NSString *previousPresetName = [TGAutoDownloadPresets presetNameForNetwork:strongSelf.networkKind];
		id calls = strongSelf.autoDownloadValues[@"useLessDataForCalls"];
		[strongSelf.autoDownloadValues addEntriesFromDictionary:preset];
		if (calls)
			strongSelf.autoDownloadValues[@"useLessDataForCalls"] = calls;
		[TGAutoDownloadPresets rememberPreset:names[index] forNetwork:strongSelf.networkKind];
		[strongSelf refreshScreen];

		NSDictionary *values = strongSelf.autoDownloadValues;
		NSString *networkType = strongSelf.networkKind;
		[TGSettingsService setAutoDownloadSettings:values
									forNetworkType:networkType
										completion:^(BOOL ok) {
			if (ok)
				return;
			__strong typeof(weakSelf) innerSelf = weakSelf;
			if (!innerSelf)
				return;
			innerSelf.autoDownloadValues = [previousValues mutableCopy];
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
