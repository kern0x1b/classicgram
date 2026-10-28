#import "TGAutoDownloadViewController.h"
#import "TGAutoDownloadScreen.h"
#import "TGAutoDownloadKindViewController.h"
#import "TGAutoDownloadDraft.h"
#import "TGAutoDownloadPresets.h"
#import "TGAutoDownloadSettings.h"
#import "TGSettingsService.h"
#import "TGSettingsDefaults.h"
#import "TGSnackbar.h"
#import "TGStrings.h"
#import "TGTableRow.h"

static TDAutoDownloadSettings *TGAutoDownloadSettingsWithLessCallData(TDAutoDownloadSettings *settings, BOOL useLess) {
	TGAutoDownloadDraft *draft = [TGAutoDownloadDraft draftFromSettings:settings];
	draft.useLessDataForCalls = useLess;
	return [draft settings];
}

@interface TGAutoDownloadViewController () <TGAutoDownloadScreenSource>

@end

@implementation TGAutoDownloadViewController

- (instancetype)init {
	__block __weak TGAutoDownloadViewController *source = nil;
	self = [super initWithBuilder:^{ return TGAutoDownloadScreenBuild(source); } style:TGAutoDownloadScreenStyle()];
	if (!self)
		return nil;
	source = self;
	return self;
}

- (NSArray *)networkRows {
	NSArray *kinds = [TGAutoDownloadPresets networkKinds];
	NSArray *titles = [TGAutoDownloadPresets networkTitles];
	__weak typeof(self) weakSelf = self;
	NSMutableArray *rows = [NSMutableArray array];
	for (NSUInteger i = 0; i < kinds.count; i++) {
		NSString *kind = kinds[i];
		TGTableRow *row = [TGTableRow disclosureRowWithIdentifier:[@"network." stringByAppendingString:kind]
			title:titles[i]
			detail:[TGAutoDownloadPresets detailForNetwork:kind]
			action:^{
				[weakSelf openNetworkKind:kind];
			}];
		[rows addObject:[row styledWithTitleStyle:TGTableTextStyleBold17
			detailStyle:TGTableTextStyleSystem
			detailLines:1
			disclosed:YES]];
	}
	return rows;
}

- (void)openNetworkKind:(NSString *)kind {
	[self.navigationController pushViewController:[[TGAutoDownloadKindViewController alloc] initWithNetworkKind:kind] animated:YES];
}

- (BOOL)useLessDataForCalls {
	return [[NSUserDefaults standardUserDefaults] boolForKey:TGSettingsLessCallDataKey];
}

- (void)setUseLessDataForCalls:(BOOL)useLess {
	BOOL previous = [self useLessDataForCalls];
	[[NSUserDefaults standardUserDefaults] setBool:useLess
											forKey:TGSettingsLessCallDataKey];
	[[NSUserDefaults standardUserDefaults] synchronize];

	__weak typeof(self) weakSelf = self;
	[self writeLessCallData:useLess completion:^(TDError *error) {
		if (!error)
			return;
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[[NSUserDefaults standardUserDefaults] setBool:previous
												forKey:TGSettingsLessCallDataKey];
		[[NSUserDefaults standardUserDefaults] synchronize];
		[strongSelf refreshScreen];
		[TGSnackbar showInView:strongSelf.view
						   text:TGStr_Toast_CouldNotChangeAutoDownloadSettings()
						seconds:2
					   onCommit:nil];
	}];
}

- (void)writeLessCallData:(BOOL)useLess completion:(void (^)(TDError *error))completion {
	NSArray *kinds = @[ @"wifi", @"mobile", @"roaming", @"other" ];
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

	for (NSString *kind in kinds) {
		TDNetworkType *type = TGAutoDownloadNetworkTypeNamed(kind);
		TDAutoDownloadSettings *stored = [TGSettingsService autoDownloadSettingsForNetwork:type];
		if (stored) {
			[TGSettingsService setAutoDownloadSettings:TGAutoDownloadSettingsWithLessCallData(stored, useLess)
											forNetwork:type
											completion:finishOne];
			continue;
		}
		[TGSettingsService autoDownloadPresetNamed:@"medium"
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
