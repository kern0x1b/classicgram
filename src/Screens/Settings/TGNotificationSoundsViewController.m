#import "TGNotificationSoundsViewController.h"
#import "TGNotificationSoundsScreen.h"
#import "TGActionSheet.h"
#import "TGActionSheetIndexBuilder.h"
#import "TGListLoadFailure.h"
#import "TGSettingsService.h"
#import "TGSnackbar.h"
#import "TGTableRow.h"
#import "TGStrings.h"
#import "TDError.h"
#import "TDNotificationSound.h"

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
@property (nonatomic, assign) BOOL soundsFailed;
@property (nonatomic, strong) TDNotificationSound *pressedSound;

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
	[TGSettingsService savedNotificationSoundsWithCompletion:^(NSArray *sounds, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.soundsFailed = error != nil;
		if (!error)
			strongSelf.sounds = sounds;
		strongSelf.soundsLoaded = YES;
		[strongSelf refreshScreen];
	}];
}

- (BOOL)isLoading {
	return !self.soundsLoaded && !TGListShowsLoadFailureNotice(self.soundsFailed, self.sounds.count);
}

- (BOOL)loadFailedNotice {
	return TGListShowsLoadFailureNotice(self.soundsFailed, self.sounds.count);
}

- (NSString *)soundsFooter {
	return self.soundsLoaded && !self.soundsFailed && !self.sounds.count
		? TGStr_Notifications_SavedSoundsEmptyFooter()
		: TGStr_Notifications_SavedSoundsHelpFooter();
}

- (NSArray *)soundRows {
	__weak typeof(self) weakSelf = self;
	NSMutableArray *rows = [NSMutableArray array];
	for (TDNotificationSound *sound in self.sounds) {
		NSString *identifier = [NSString stringWithFormat:@"sound.%lld", sound.identifier];
		TGTableRow *row = [TGTableRow actionRowWithIdentifier:identifier
			title:sound.title.length ? sound.title : TGStr_GroupInfo_Sound()
			enabled:YES
			action:^{
				[weakSelf presentOptionsForSound:sound identifier:identifier];
			}];
		row = [row styledWithTitleStyle:TGTableTextStyleBold17
			detailStyle:TGTableTextStyleSystem
			detailLines:1
			disclosed:NO];
		row = [row withTrailingText:TGSoundDurationText(sound.duration)];
		row = [row longPressedWith:^{
			[weakSelf presentOptionsForSound:sound identifier:identifier];
		}];
		[rows addObject:row];
	}
	return rows;
}

- (void)presentOptionsForSound:(TDNotificationSound *)sound identifier:(NSString *)identifier {
	self.pressedSound = sound;
	NSInteger cancelIndex;
	UIActionSheet *sheet = [TGActionSheetIndexBuilder
				sheetWithTitle:sound.title.length ? sound.title : TGStr_GroupInfo_Sound()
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
	TDNotificationSound *sound = self.pressedSound;
	if (!sound)
		return;
	self.pressedSound = nil;
	__weak typeof(self) weakSelf = self;
	[TGSettingsService removeSavedNotificationSound:sound.identifier completion:^(TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			[TGSnackbar showInView:strongSelf.view
							  text:TGStr_Toast_CouldNotChangeNotificationSettings()
						   seconds:2
						  onCommit:nil];
			return;
		}
		NSMutableArray *rest = [NSMutableArray array];
		for (TDNotificationSound *remaining in strongSelf.sounds) {
			if (remaining.identifier != sound.identifier)
				[rest addObject:remaining];
		}
		strongSelf.sounds = rest;
		[strongSelf refreshScreen];
	}];
}

@end
