#import "TGBusinessLocationViewController.h"
#import "TGBusinessLocationScreen.h"
#import "TGLocalization.h"
#import "TDError.h"
#import "TGStrings.h"
#import "TGBusinessService.h"
#import "TGAlertView.h"
#import "TGSnackbar.h"
#import "TGBusinessLocationPickerViewController.h"

@interface TGBusinessLocationViewController () <TGBusinessLocationScreenSource>
@property (nonatomic, copy) NSString *addressText;
@property (nonatomic, assign) BOOL hasPoint;
@property (nonatomic, assign) double latitude;
@property (nonatomic, assign) double longitude;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;
@end

@implementation TGBusinessLocationViewController

- (instancetype)init {
	__block __weak TGBusinessLocationViewController *source = nil;
	self = [super initWithBuilder:^{ return TGBusinessLocationScreenBuild(source); } style:TGBusinessLocationScreenStyle()];
	if (self) {
		source = self;
		_addressText = @"";
	}
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	__weak typeof(self) weakSelf = self;
	[TGBusinessService businessSettingsWithCompletion:^(NSDictionary *settings, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error != nil) {
			strongSelf.loadFailed = YES;
			[strongSelf refreshScreen];
			[TGSnackbar showInView:strongSelf.navigationController.view
							  text:TGStr_Toast_CouldNotLoadBusinessSettings()
						   seconds:2
						  onCommit:nil];
			return;
		}
		NSDictionary *location = settings[@"location"];
		strongSelf.addressText = [location[@"address"] isKindOfClass:NSString.class]
			? location[@"address"]
			: @"";
		strongSelf.hasPoint = [location[@"hasPoint"] boolValue];
		strongSelf.latitude = [location[@"latitude"] doubleValue];
		strongSelf.longitude = [location[@"longitude"] doubleValue];
		[strongSelf refreshScreen];
	}];
}

- (BOOL)hasDeleteRow {
	return self.hasPoint || self.addressText.length > 0;
}

- (BOOL)canSave {
	return !self.saving && !self.loadFailed;
}

- (void)setPointOn:(BOOL)on {
	if (on) {
		[self openPicker];
		return;
	}
	self.hasPoint = NO;
	[self refreshScreen];
}

- (void)openPicker {
	TGBusinessLocationPickerViewController *picker = [[TGBusinessLocationPickerViewController alloc]
		initWithHasPoint:self.hasPoint latitude:self.latitude longitude:self.longitude];
	__weak typeof(self) weakSelf = self;
	picker.onPicked = ^(double latitude, double longitude) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.hasPoint = YES;
		strongSelf.latitude = latitude;
		strongSelf.longitude = longitude;
		[strongSelf refreshScreen];
	};
	[self.navigationController pushViewController:picker animated:YES];
}

- (void)deleteLocation {
	self.addressText = @"";
	self.hasPoint = NO;
	self.latitude = 0;
	self.longitude = 0;
	[self refreshScreen];
}

- (void)save {
	if (self.saving)
		return;
	[self.tableView endEditing:YES];
	NSString *address = [self.addressText stringByTrimmingCharactersInSet:
			[NSCharacterSet whitespaceAndNewlineCharacterSet]];
	if (!address.length && self.hasPoint) {
		[self showAlert:TGStr_BusinessLocationSetup_ErrorAddressEmpty_Text()];
		return;
	}
	self.saving = YES;
	[self refreshScreen];
	BOOL hasPoint = self.hasPoint;
	__weak typeof(self) weakSelf = self;
	[TGBusinessService setBusinessAddress:address
								 latitude:self.latitude
								longitude:self.longitude
								 hasPoint:hasPoint
							   completion:^(TDError *error) {
								   __strong typeof(weakSelf) strongSelf = weakSelf;
								   if (!strongSelf)
									   return;
								   UIView *host = strongSelf.navigationController.view;
								   strongSelf.saving = NO;
								   if (error != nil) {
									   [strongSelf refreshScreen];
									   [TGSnackbar showInView:host
												  text:TGStr_Toast_CouldNotSaveBusinessLocation()
											   seconds:2
											  onCommit:nil];
									   return;
								   }
								   [TGSnackbar showInView:host text:TGStr_Toast_BusinessLocationSaved() seconds:2 onCommit:nil];
								   [strongSelf.navigationController popViewControllerAnimated:YES];
							   }];
}

- (void)showAlert:(NSString *)message {
	TGAlertView *bareAlert = [TGAlertView alloc];
	TGAlertView *alert = [bareAlert initWithTitle:nil message:message
										 delegate:nil
								cancelButtonTitle:TGStr_Common_OK()
								otherButtonTitles:nil];
	[alert show];
}

@end
