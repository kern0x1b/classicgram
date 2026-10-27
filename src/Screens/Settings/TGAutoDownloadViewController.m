#import "TGAutoDownloadViewController.h"
#import "TGAutoDownloadScreen.h"
#import "TGAutoDownloadKindViewController.h"
#import "TGAutoDownloadPresets.h"
#import "TGSettingsService.h"
#import "TGSettingsViewControllerInternal.h"
#import "TGSnackbar.h"
#import "TGStrings.h"
#import "TGTableRow.h"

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
	NSArray *kinds = [TGSettingsViewController networkKinds];
	NSArray *titles = [TGSettingsViewController networkTitles];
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
	[self writeLessCallData:useLess completion:^(BOOL ok) {
		if (ok)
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

- (void)writeLessCallData:(BOOL)useLess completion:(void (^)(BOOL ok))completion {
	NSArray *kinds = @[ @"wifi", @"mobile", @"roaming", @"other" ];
	NSMutableArray *mirroredKinds = [NSMutableArray array];
	NSMutableArray *mirroredValues = [NSMutableArray array];
	NSMutableArray *unmirrored = [NSMutableArray array];
	for (NSString *kind in kinds) {
		NSDictionary *mirror = [TGSettingsService autoDownloadSettingsForNetworkType:kind];
		if (![mirror isKindOfClass:[NSDictionary class]] || !mirror.count) {
			[unmirrored addObject:kind];
			continue;
		}
		NSMutableDictionary *values = [mirror mutableCopy];
		values[@"useLessDataForCalls"] = @(useLess);
		[mirroredKinds addObject:kind];
		[mirroredValues addObject:values];
	}

	__block NSInteger remaining = (NSInteger)(mirroredKinds.count + (unmirrored.count ? 1 : 0));
	__block BOOL anyFailed = NO;
	void (^finishOne)(BOOL) = ^(BOOL ok) {
		if (!ok)
			anyFailed = YES;
		remaining--;
		if (remaining > 0)
			return;
		if (completion)
			completion(!anyFailed);
	};

	if (!remaining) {
		if (completion)
			completion(YES);
		return;
	}

	for (NSUInteger i = 0; i < mirroredKinds.count; i++) {
		[TGSettingsService setAutoDownloadSettings:mirroredValues[i]
									 forNetworkType:mirroredKinds[i]
										 completion:finishOne];
	}

	if (!unmirrored.count)
		return;

	[TGSettingsService autoDownloadPresetNamed:@"medium"
									completion:^(NSDictionary *preset) {
										if (![preset isKindOfClass:[NSDictionary class]]) {
											finishOne(NO);
											return;
										}
										NSMutableDictionary *values = [preset mutableCopy];
										values[@"useLessDataForCalls"] = @(useLess);
										__block NSInteger unmirroredRemaining = (NSInteger)unmirrored.count;
										__block BOOL anyUnmirroredFailed = NO;
										for (NSString *kind in unmirrored) {
											[TGSettingsService setAutoDownloadSettings:values
																		 forNetworkType:kind
																			 completion:^(BOOL innerOk) {
												if (!innerOk)
													anyUnmirroredFailed = YES;
												unmirroredRemaining--;
												if (unmirroredRemaining > 0)
													return;
												finishOne(!anyUnmirroredFailed);
											}];
										}
									}];
}

@end
