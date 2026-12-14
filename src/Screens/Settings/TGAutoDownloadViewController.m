#import "TGAutoDownloadViewController.h"
#import "TGAutoDownloadListBridge.h"
<<<<<<< HEAD
#import "TGAutoDownloadRow.h"
=======
#import "TGAutoDownloadModels.h"
#import "TGAutoDownloadFields.h"
>>>>>>> 609beca2a1f4a5b08b2b4bd0bee7c98262b3b874
#import "TGAutoDownloadKindViewController.h"
#import "TGAutoDownloadDraft.h"
#import "TGAutoDownloadPresets.h"
#import "TGAutoDownloadSettings.h"
#import "TGSettingsService.h"
#import "TGPreferences.h"
#import "TGSnackbar.h"
#import "TGStrings.h"

static TDAutoDownloadSettings *TGAutoDownloadSettingsWithLessCallData(TDAutoDownloadSettings *settings, BOOL useLess) {
	TGAutoDownloadDraft *draft = [TGAutoDownloadDraft draftFromSettings:settings];
	draft.useLessDataForCalls = useLess;
	return [draft settings];
}

@interface TGAutoDownloadViewController () <TGAutoDownloadListHandler>

@property (nonatomic, strong) TGAutoDownloadListBridge *list;

@end

@implementation TGAutoDownloadViewController

- (instancetype)init {
	TGAutoDownloadListBridge *list = [[TGAutoDownloadListBridge alloc] init];
	self = [super initWithBridge:list];
	if (!self)
		return nil;
	self.list = list;
	list.handler = self;
	return self;
}

<<<<<<< HEAD
- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion {
	completion([TGAutoDownloadRow rowsForNetworkKinds:[TGAutoDownloadPresets networkKinds]], nil);
=======
- (void)loadModelsWithCompletion:(void (^)(TGAutoDownloadModels *container, NSError *error))completion {
	TGAutoDownloadModels *container = [[TGAutoDownloadModels alloc] init];
	container.models = [TGAutoDownloadPresets networkKinds];
	completion(container, nil);
>>>>>>> 609beca2a1f4a5b08b2b4bd0bee7c98262b3b874
}

- (void)selectModel:(TGAutoDownloadRow *)row {
	[self openNetworkKind:row.networkKind];
}

- (void)openNetworkKind:(TDNetworkTypeKind)kind {
	[self.navigationController pushViewController:[[TGAutoDownloadKindViewController alloc] initWithNetworkKind:kind] animated:YES];
}

- (BOOL)useLessDataForCalls {
	return [TGPreferences useLessDataForCalls];
}

- (void)setUseLessDataForCalls:(BOOL)useLess {
	BOOL previous = [self useLessDataForCalls];
	[TGPreferences setUseLessDataForCalls:useLess];

	__weak typeof(self) weakSelf = self;
	[self writeLessCallData:useLess completion:^(TDError *error) {
		if (!error)
			return;
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[TGPreferences setUseLessDataForCalls:previous];
		[strongSelf refreshScreen];
		[TGSnackbar showInView:strongSelf.view
						   text:TGStr_Toast_CouldNotChangeAutoDownloadSettings()
						seconds:2
					   onCommit:nil];
	}];
}

- (void)writeLessCallData:(BOOL)useLess completion:(void (^)(TDError *error))completion {
	NSArray *kinds = @[ @(TDNetworkTypeKindNetworkTypeWiFi), @(TDNetworkTypeKindNetworkTypeMobile),
			@(TDNetworkTypeKindNetworkTypeMobileRoaming), @(TDNetworkTypeKindNetworkTypeOther) ];
	__block NSUInteger remaining = kinds.count;
	__block TDError *firstError = nil;
	void (^finishOne)(TDError *) = ^(TDError *error) {
		if (error && !firstError)
			firstError = error;
		remaining--;
		if (remaining > 0)
			return;
		if (completion)
			completion(firstError);
	};

	for (NSNumber *kind in kinds) {
		TDNetworkType *type = TGAutoDownloadNetworkType((TDNetworkTypeKind)kind.integerValue);
		TDAutoDownloadSettings *stored = [TGSettingsService autoDownloadSettingsForNetwork:type];
		if (stored) {
			[TGSettingsService setAutoDownloadSettings:TGAutoDownloadSettingsWithLessCallData(stored, useLess)
											forNetwork:type
											completion:finishOne];
			continue;
		}
		[TGSettingsService autoDownloadPreset:TGAutoDownloadPresetMedium
										completion:^(TDAutoDownloadSettings *preset, TDError *error) {
			if (!preset) {
				finishOne(error);
				return;
			}
			[TGSettingsService setAutoDownloadSettings:TGAutoDownloadSettingsWithLessCallData(preset, useLess)
											forNetwork:type
											completion:finishOne];
		}];
	}
}

@end
