#import "TGNotificationSoundsViewController.h"
#import "TGNotificationSoundsListBridge.h"
#import "TGNotificationSoundsModels.h"
#import "TGActionSheet.h"
#import "TGActionSheetIndexBuilder.h"
#import "TGListLoadFailure.h"
#import "TGSettingsService.h"
#import "TGSnackbar.h"
#import "TGStrings.h"
#import "TDLib.h"

@interface TGNotificationSoundsViewController () <TGNotificationSoundsListHandler, UIActionSheetDelegate>

@property (nonatomic, strong) TGNotificationSoundsListBridge *list;
@property (nonatomic, strong) TDNotificationSound *pressedSound;

@end

@implementation TGNotificationSoundsViewController

- (instancetype)init {
	TGNotificationSoundsListBridge *list = [[TGNotificationSoundsListBridge alloc] init];
	self = [super initWithBridge:list];
	if (self) {
		self.list = list;
		list.handler = self;
	}
	return self;
}

- (void)loadModelsWithCompletion:(void (^)(TGNotificationSoundsModels *container, NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[TGSettingsService savedNotificationSoundsWithCompletion:^(NSArray *sounds, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			TGNotificationSoundsModels *container = [[TGNotificationSoundsModels alloc] init];
			container.models = @[];
			completion(container, [NSError errorWithDomain:@"TGNotificationSounds" code:error.code userInfo:nil]);
			return;
		}
		TGNotificationSoundsModels *container = [[TGNotificationSoundsModels alloc] init];
		container.models = sounds;
		completion(container, nil);
	}];
}

- (BOOL)isLoading {
	return !self.list.loaded && ![self loadFailedNotice];
}

- (BOOL)loadFailedNotice {
	return TGListShowsLoadFailureNotice(self.list.loadFailed, self.list.models.count);
}

- (NSString *)soundsFooter {
	return self.list.loaded && !self.list.loadFailed && !self.list.models.count
		? TGStr_Notifications_SavedSoundsEmptyFooter()
		: TGStr_Notifications_SavedSoundsHelpFooter();
}

- (void)selectModel:(TDNotificationSound *)model {
	[self presentOptionsForSound:model];
}

- (void)longPressModel:(TDNotificationSound *)model {
	[self presentOptionsForSound:model];
}

- (void)presentOptionsForSound:(TDNotificationSound *)sound {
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
	CGRect rect = [self rectForRowWithIdentifier:[NSString stringWithFormat:@"section1_%lld", sound.identifier]];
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
		for (TDNotificationSound *remaining in strongSelf.list.models) {
			if (remaining.identifier != sound.identifier)
				[rest addObject:remaining];
		}
		strongSelf.list.models = rest;
		[strongSelf refreshScreen];
	}];
}

@end
