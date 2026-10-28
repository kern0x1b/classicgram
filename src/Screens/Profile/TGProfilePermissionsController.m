#import "TGProfilePermissionsController.h"
#import "TGProfilePermissionsDataSource.h"
#import "TGProfilePermissionsScreen.h"
#import "TGIcons.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGSnackbar.h"

@interface TGProfilePermissionsController ()
@property (nonatomic, assign) BOOL saving;
@property (nonatomic, strong) UIButton *doneButton;
@property (nonatomic, strong) TGProfilePermissionsDataSource *source;
@end

@implementation TGProfilePermissionsController

- (instancetype)init {
	TGProfilePermissionsDataSource *source = [[TGProfilePermissionsDataSource alloc] init];
	self = [super initWithBuilder:^{ return TGProfilePermissionsScreenBuild(source); } style:TGProfilePermissionsScreenStyle()];
	if (self) {
		self.source = source;
		source.controller = self;
	}
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];

	UIButton *done = [TGIcons headerButtonWithTitle:TGStr_Common_Done() bold:YES
											 target:self
											 action:@selector(saveTapped)];
	done.enabled = NO;
	self.doneButton = done;
	if (done)
		self.navigationItem.rightBarButtonItem =
			[[UIBarButtonItem alloc] initWithCustomView:done];

	__weak typeof(self) weakSelf = self;
	[self.source loadWithCompletion:^(TDError *error) {
		TGProfilePermissionsController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			[TGSnackbar showInView:strongSelf.navigationController.view
							  text:TGStr_Toast_CouldNotLoadPermissions()
						   seconds:2
						  onCommit:nil];
			return;
		}
		strongSelf.doneButton.enabled = YES;
		[strongSelf refreshScreen];
	}];
}

- (void)saveTapped {
	if (!self.source.loaded || self.saving)
		return;
	self.saving = YES;
	self.doneButton.enabled = NO;
	__weak typeof(self) weakSelf = self;
	[self.source saveWithCompletion:^(TDError *error) {
		TGProfilePermissionsController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			strongSelf.saving = NO;
			strongSelf.doneButton.enabled = YES;
			[TGSnackbar showInView:strongSelf.navigationController.view
							  text:TGStr_Toast_CouldNotSavePermissions()
						   seconds:2
						  onCommit:nil];
			return;
		}
		[strongSelf.navigationController popViewControllerAnimated:YES];
	}];
}

@end
