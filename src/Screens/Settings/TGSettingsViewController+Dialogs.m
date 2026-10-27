#import "TGActionSheet.h"
#import "TGAccountManager.h"
#import "TGSettingsService.h"
#import "TGSettingsViewControllerInternal.h"

@implementation TGSettingsViewController (Dialogs)

- (void)showPicker:(UIImagePickerController *)picker {
	if (UI_USER_INTERFACE_IDIOM() != UIUserInterfaceIdiomPad || picker.sourceType == UIImagePickerControllerSourceTypeCamera) {
		[self presentViewController:picker animated:YES completion:nil];
		return;
	}
	[self dismissPickerPopover];
	UIPopoverController *popover =
		[[UIPopoverController alloc] initWithContentViewController:picker];
	self.pickerPopover = popover;
	[popover presentPopoverFromRect:[self anchorRect]
							 inView:self.view
		   permittedArrowDirections:UIPopoverArrowDirectionAny
						   animated:YES];
}

- (void)showSheet:(UIActionSheet *)sheet {
	if (UI_USER_INTERFACE_IDIOM() != UIUserInterfaceIdiomPad) {
		[sheet tg_showFromRect:[self anchorRect] inView:self.view];
		return;
	}
	[sheet showFromRect:[self anchorRect] inView:self.view animated:YES];
}

- (CGRect)anchorRect {
	NSIndexPath *selected = [self.tableView indexPathForSelectedRow];
	if (selected)
		return [self.view convertRect:[self.tableView rectForRowAtIndexPath:selected]
							 fromView:self.tableView];
	CGRect bounds = self.view.bounds;
	return CGRectMake(CGRectGetMidX(bounds), CGRectGetMidY(bounds), 1, 1);
}

- (BOOL)dismissPickerPopover {
	if (!self.pickerPopover)
		return NO;
	[self.pickerPopover dismissPopoverAnimated:YES];
	self.pickerPopover = nil;
	return YES;
}

- (void)imagePickerController:(UIImagePickerController *)picker
	didFinishPickingMediaWithInfo:(NSDictionary *)info {
	if (![self dismissPickerPopover])
		[picker dismissViewControllerAnimated:YES completion:nil];
	UIImage *image = info[UIImagePickerControllerOriginalImage];
	if (self.pickingProfilePhoto) {
		self.pickingProfilePhoto = NO;
		UIImage *edited = info[UIImagePickerControllerEditedImage];
		if (edited)
			image = edited;
		if (image)
			[self takeProfilePhoto:image];
	}
}

- (void)imagePickerControllerDidCancel:(UIImagePickerController *)picker {
	self.pickingProfilePhoto = NO;
	if (![self dismissPickerPopover])
		[picker dismissViewControllerAnimated:YES completion:nil];
}

- (void)actionSheet:(UIActionSheet *)sheet clickedButtonAtIndex:(NSInteger)index {
	if (index == sheet.cancelButtonIndex)
		return;

	if (sheet.tag == 180) {
		NSInteger slot = self.slotPendingSignOut;
		self.slotPendingSignOut = -1;
		[self.tableView setEditing:NO animated:YES];
		if (index == sheet.destructiveButtonIndex && slot >= 0)
			[[TGAccountManager shared] signOutOfSlot:slot];
		[self.tableView reloadData];
		return;
	}

	if (sheet.tag == 154) {
		[self toggleProxyFromSheet];
		return;
	}

	if (sheet.tag == 160) {
		if ((NSUInteger)index >= self.photoSheetActions.count)
			return;
		[self presentProfilePhotoPickerFromSource:
				[self.photoSheetActions[index] isEqualToString:@"camera"]
				? UIImagePickerControllerSourceTypeCamera
				: UIImagePickerControllerSourceTypePhotoLibrary];
	}
}

- (void)toggleProxyFromSheet {
	BOOL enable = self.activeProxyId < 0;
	NSInteger proxyId = enable
		? [[NSUserDefaults standardUserDefaults]
			  integerForKey:TGSettingsLastProxyKey]
		: self.activeProxyId;
	__weak typeof(self) weakSelf = self;
	[TGSettingsService setProxy:proxyId
						enabled:enable
					 completion:^(BOOL ok) {
						 [weakSelf loadProxyStatus];
					 }];
}

- (void)alertView:(UIAlertView *)alertView clickedButtonAtIndex:(NSInteger)buttonIndex {
	if (buttonIndex == alertView.cancelButtonIndex)
		return;
	if (alertView.tag == 401)
		[self confirmedLogOut];
}

- (void)confirmedLogOut {
	[TGSettingsService logOutWithCompletion:^(BOOL ok) {
		[TGSettingsService forgetAutoDownloadSettingsMirror];
		[[NSUserDefaults standardUserDefaults]
			removeObjectForKey:TGSettingsPresetDefaultsKey];
		[[NSUserDefaults standardUserDefaults] synchronize];
	}];
}

@end
