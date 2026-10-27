#import "TGNotificationSoundsViewController.h"
#import "TGNotificationSoundsScreen.h"
#import "TGActionSheet.h"
#import "TGActionSheetIndexBuilder.h"
#import "TGSettingsService.h"
#import "TGTableRow.h"
#import "TGStrings.h"

static NSString *TGSoundDurationText(double seconds) {
	long long total = (long long)seconds;
	if (total <= 0)
		return TGStr_Settings_DurationNone();
	if (total < 60)
		return TGStr_GroupInfo_SlowmodeSeconds((long)total);
	if (total < 3600)
		return [NSString stringWithFormat:@"%@ %@",
			TGStr_GroupInfo_SlowmodeMinutes((long)(total / 60)),
			TGStr_GroupInfo_SlowmodeSeconds((long)(total % 60))];
	return [NSString stringWithFormat:@"%@ %@",
		TGStr_GroupInfo_SlowmodeHours((long)(total / 3600)),
		TGStr_GroupInfo_SlowmodeMinutes((long)((total % 3600) / 60))];
}

@interface TGNotificationSoundsViewController () <TGNotificationSoundsScreenSource, UIActionSheetDelegate>

@property (nonatomic, strong) NSArray *sounds;
@property (nonatomic, assign) BOOL soundsLoaded;
@property (nonatomic, strong) NSDictionary *pressedSound;

@end

@implementation TGNotificationSoundsViewController

- (instancetype)init {
	__block __weak TGNotificationSoundsViewController *source = nil;
	self = [super initWithBuilder:^{ return TGNotificationSoundsScreenBuild(source); } style:TGNotificationSoundsScreenStyle()];
	if (!self)
		return nil;
	source = self;
	_sounds = @[];
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	[self loadSounds];
}

- (void)loadSounds {
	__weak typeof(self) weakSelf = self;
	[TGSettingsService savedNotificationSoundsWithCompletion:^(NSArray *sounds) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.sounds = [sounds isKindOfClass:[NSArray class]] ? sounds : @[];
		strongSelf.soundsLoaded = YES;
		[strongSelf refreshScreen];
	}];
}

- (BOOL)isLoading {
	return !self.soundsLoaded;
}

- (NSString *)soundsFooter {
	return self.soundsLoaded && !self.sounds.count
		? TGStr_Notifications_SavedSoundsEmptyFooter()
		: TGStr_Notifications_SavedSoundsHelpFooter();
}

- (NSArray *)soundRows {
	__weak typeof(self) weakSelf = self;
	NSMutableArray *rows = [NSMutableArray array];
	for (NSDictionary *sound in self.sounds) {
		if (![sound isKindOfClass:[NSDictionary class]])
			continue;
		long long soundId = [sound[@"id"] longLongValue];
		if (!soundId)
			continue;
		NSString *title = [sound[@"title"] isKindOfClass:[NSString class]] ? sound[@"title"] : nil;
		NSString *identifier = [NSString stringWithFormat:@"sound.%lld", soundId];
		TGTableRow *row = [TGTableRow actionRowWithIdentifier:identifier
			title:title.length ? title : TGStr_GroupInfo_Sound()
			enabled:YES
			action:^{
				[weakSelf presentOptionsForSound:sound identifier:identifier];
			}];
		row = [row styledWithTitleStyle:TGTableTextStyleBold17
			detailStyle:TGTableTextStyleSystem
			detailLines:1
			disclosed:NO];
		row = [row withTrailingText:TGSoundDurationText([sound[@"duration"] doubleValue])];
		row = [row longPressedWith:^{
			[weakSelf presentOptionsForSound:sound identifier:identifier];
		}];
		[rows addObject:row];
	}
	return rows;
}

- (void)presentOptionsForSound:(NSDictionary *)sound identifier:(NSString *)identifier {
	self.pressedSound = sound;
	NSString *title = [sound[@"title"] isKindOfClass:[NSString class]] ? sound[@"title"] : @"Sound";
	NSInteger cancelIndex;
	UIActionSheet *sheet = [TGActionSheetIndexBuilder
				sheetWithTitle:title.length ? title : TGStr_GroupInfo_Sound()
					  delegate:self
				   otherTitles:@[ TGStr_PeerInfo_DeleteToneTitle() ]
			  destructiveIndex:0
				   cancelTitle:TGStr_Common_Cancel()
		destructiveButtonIndex:NULL
			 cancelButtonIndex:&cancelIndex];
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
	[self deletePressedSound];
}

- (void)deletePressedSound {
	long long soundId = [self.pressedSound[@"id"] longLongValue];
	if (!soundId)
		return;
	[TGSettingsService removeSavedNotificationSound:soundId];
	NSMutableArray *rest = [NSMutableArray array];
	for (NSDictionary *sound in self.sounds) {
		if ([sound[@"id"] longLongValue] != soundId)
			[rest addObject:sound];
	}
	self.sounds = rest;
	self.pressedSound = nil;
	[self refreshScreen];
}

@end
