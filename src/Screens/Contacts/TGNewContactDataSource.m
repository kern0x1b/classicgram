#import "TDError.h"
#import "TDUser.h"
#import "TGNewContactDataSource.h"
#import "TGNewContactViewController.h"
#import "TGNewContactHeaderView.h"
#import "TGNewContactScreen.h"
#import "TGPhoneLabelController.h"
#import "TGPhoneLabelScreenBridge.h"
#import "TGTableRow.h"
#import "TGTableScreenController.h"
#import "TGContactsService.h"
#import "TGQRViewController.h"
#import "TGActionSheet.h"
#import "TGActionSheetIndexBuilder.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGTheme.h"
#import <AddressBook/AddressBook.h>
#import "TGAlertView.h"

@interface TGNewContactPhoneEntry : NSObject

@property (nonatomic, assign) NSInteger key;
@property (nonatomic, copy) NSString *label;
@property (nonatomic, copy) NSString *text;
@property (nonatomic, assign) BOOL hadText;

@end

@implementation TGNewContactPhoneEntry

@end

@interface TGNewContactDataSource ()

@property (nonatomic, strong) NSMutableArray *phoneEntries;
@property (nonatomic, assign) NSInteger entryCounter;
@property (nonatomic, strong) NSArray *labelDisplayNames;
@property (nonatomic, strong) NSArray *labelIdentifiers;
@property (nonatomic, assign) BOOL syncToPhone;
@property (nonatomic, assign) BOOL sharePhoneNumber;
@property (nonatomic, assign) BOOL saving;
@property (nonatomic, assign) BOOL resolving;
@property (nonatomic, assign) BOOL resolveFinished;
@property (nonatomic, assign) int64_t resolvedUserId;
@property (nonatomic, copy) NSString *resolvedName;
@property (nonatomic, copy) NSString *resolvedForPhone;
@property (nonatomic, strong) UIImage *avatarImage;
@property (nonatomic, strong) NSArray *photoSheetActions;

@end

@implementation TGNewContactDataSource

- (instancetype)init {
	self = [super init];
	if (self) {
		_phoneEntries = [NSMutableArray array];
		_syncToPhone = YES;
	}
	return self;
}

- (void)reload {
	self.phoneEntries = [NSMutableArray array];
	TGNewContactViewController *controller = self.controller;
	if ([self hasKnownPeer]) {
		self.resolvedUserId = controller.peerUserId;
		self.resolveFinished = YES;
	} else {
		[self.phoneEntries addObject:[self makePhoneEntry]];
		[self.phoneEntries addObject:[self makePhoneEntry]];
		if (controller.prefillPhone.length) {
			TGNewContactPhoneEntry *first = [self.phoneEntries objectAtIndex:0];
			first.text = [controller.prefillPhone hasPrefix:@"+"]
				? controller.prefillPhone
				: [@"+" stringByAppendingString:controller.prefillPhone];
		}
	}
	[self refreshScreenIfAttached];
}

- (void)formDidChange {
	[self refreshScreenIfAttached];
}

- (void)refreshScreenIfAttached {
	[self.controller refreshScreen];
}

- (BOOL)hasKnownPeer {
	return self.controller.peerUserId != 0;
}

- (BOOL)writesAddressBookRecord {
	return self.syncToPhone && !self.controller.editingExistingContact && ![self hasKnownPeer];
}

- (BOOL)updatesAddressBookRecord {
	return self.syncToPhone && self.controller.editingExistingContact;
}

- (NSString *)trimmed:(NSString *)text {
	if (!text.length)
		return @"";
	return [text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
}

- (NSString *)digitsOf:(NSString *)text {
	NSMutableString *digits = [[NSMutableString alloc] init];
	for (NSUInteger index = 0; index < text.length; index++) {
		unichar c = [text characterAtIndex:index];
		if (c >= '0' && c <= '9')
			[digits appendString:[NSString stringWithCharacters:&c length:1]];
	}
	return digits;
}

- (void)buildPhoneLabels {
	static NSArray *displayLabels = nil;
	static NSArray *identifiers = nil;
	if (!displayLabels) {
		NSMutableArray *display = [[NSMutableArray alloc] init];
		NSMutableArray *raw = [[NSMutableArray alloc] init];
		CFStringRef constants[] = {kABPersonPhoneMobileLabel, kABPersonPhoneIPhoneLabel,
			kABHomeLabel, kABWorkLabel, kABPersonPhoneMainLabel,
			kABPersonPhoneHomeFAXLabel, kABPersonPhoneWorkFAXLabel,
			kABPersonPhoneOtherFAXLabel, kABPersonPhonePagerLabel,
			kABOtherLabel};
		for (NSInteger i = 0; i < sizeof(constants) / sizeof(constants[0]); i++) {
			if (constants[i] == NULL)
				continue;
			NSString *identifier = (__bridge NSString *)constants[i];
			NSString *localized = (__bridge_transfer NSString *)ABAddressBookCopyLocalizedLabel(constants[i]);
			if (!localized.length || [display containsObject:localized])
				continue;
			[display addObject:localized];
			[raw addObject:identifier];
		}
		if (!display.count) {
			[display addObject:@"mobile"];
			[raw addObject:(__bridge NSString *)kABPersonPhoneMobileLabel];
		}
		displayLabels = display;
		identifiers = raw;
	}
	self.labelDisplayNames = displayLabels;
	self.labelIdentifiers = identifiers;
}

- (NSArray *)phoneLabels {
	if (!self.labelDisplayNames)
		[self buildPhoneLabels];
	return self.labelDisplayNames;
}

- (NSString *)addressBookLabelForDisplayLabel:(NSString *)display {
	if (!self.labelDisplayNames)
		[self buildPhoneLabels];
	NSInteger index = display ? [self.labelDisplayNames indexOfObject:display] : NSNotFound;
	if (index == NSNotFound)
		return display.length ? display : (__bridge NSString *)kABPersonPhoneMobileLabel;
	return [self.labelIdentifiers objectAtIndex:index];
}

- (NSString *)nextUnusedLabel {
	for (NSString *label in [self phoneLabels]) {
		BOOL used = NO;
		for (TGNewContactPhoneEntry *entry in self.phoneEntries) {
			if ([entry.label isEqualToString:label]) {
				used = YES;
				break;
			}
		}
		if (!used)
			return label;
	}
	return @"mobile";
}

- (TGNewContactPhoneEntry *)makePhoneEntry {
	TGNewContactPhoneEntry *entry = [[TGNewContactPhoneEntry alloc] init];
	entry.key = ++self.entryCounter;
	entry.label = [self nextUnusedLabel];
	entry.text = @"";
	return entry;
}

- (NSArray *)enteredPhones {
	NSMutableArray *result = [[NSMutableArray alloc] init];
	for (TGNewContactPhoneEntry *entry in self.phoneEntries) {
		NSString *phone = [self trimmed:entry.text];
		if ([self digitsOf:phone].length) {
			NSMutableDictionary *item = [[NSMutableDictionary alloc] init];
			[item setObject:phone forKey:@"phone"];
			[item setObject:entry.label forKey:@"label"];
			[item setObject:[self addressBookLabelForDisplayLabel:entry.label] forKey:@"abLabel"];
			[result addObject:item];
		}
	}
	return result;
}

- (BOOL)isFormValid {
	if (![self trimmed:self.headerView.firstNameField.text].length)
		return NO;
	if ([self hasKnownPeer])
		return YES;
	return [self enteredPhones].count > 0;
}

- (NSString *)primaryPhone {
	NSArray *phones = [self enteredPhones];
	if (phones.count)
		return [[phones objectAtIndex:0] objectForKey:@"phone"];
	return @"";
}

- (void)phoneEntry:(TGNewContactPhoneEntry *)entry changedTo:(NSString *)text {
	entry.text = text;
	entry.hadText = [self digitsOf:text].length > 0;
	if (entry == self.phoneEntries.lastObject && entry.hadText)
		[self.phoneEntries addObject:[self makePhoneEntry]];
	[self schedulePhoneLookup];
	[self refreshScreenIfAttached];
}

- (void)phoneEntryFocused:(TGNewContactPhoneEntry *)entry {
	__weak typeof(self) weakSelf = self;
	dispatch_async(dispatch_get_main_queue(), ^{
		[weakSelf pruneEmptyPhoneEntriesAround:entry];
	});
}

- (void)pruneEmptyPhoneEntriesAround:(TGNewContactPhoneEntry *)focused {
	NSUInteger focusedIndex = [self.phoneEntries indexOfObjectIdenticalTo:focused];
	if (focusedIndex == NSNotFound)
		return;
	NSUInteger lastIndex = self.phoneEntries.count - 1;
	NSMutableIndexSet *empty = [NSMutableIndexSet indexSet];
	for (NSUInteger index = 0; index < self.phoneEntries.count; index++) {
		if (index == focusedIndex || index == lastIndex)
			continue;
		TGNewContactPhoneEntry *entry = [self.phoneEntries objectAtIndex:index];
		if (![self digitsOf:entry.text].length)
			[empty addIndex:index];
	}
	if (!empty.count)
		return;
	[self.phoneEntries removeObjectsAtIndexes:empty];
	[self refreshScreenIfAttached];
}

- (void)removePhoneEntry:(TGNewContactPhoneEntry *)entry {
	[self.phoneEntries removeObjectIdenticalTo:entry];
	if (!self.phoneEntries.count)
		[self.phoneEntries addObject:[self makePhoneEntry]];
	[self schedulePhoneLookup];
	[self refreshScreenIfAttached];
}

- (TGTableRow *)knownPeerRow {
	NSString *phone = self.controller.prefillPhone;
	NSString *text = phone.length
		? ([phone hasPrefix:@"+"] ? phone : [@"+" stringByAppendingString:phone])
		: TGStr_ContactInfo_PhoneNumberHidden();
	TGTableRow *row = [TGTableRow textRowWithIdentifier:@"known.phone"
												  title:TGStr_ContactInfo_PhoneLabelMobile()
												   text:text
											placeholder:nil
												numeric:NO
												 secure:NO
												changed:nil];
	row = [[row withTitleColumn] disabledWhen:YES];
	return phone.length ? row : [row withTitleTone:TGTableRowToneMuted];
}

- (TGTableRow *)phoneRowForEntry:(TGNewContactPhoneEntry *)entry {
	__weak typeof(self) weakSelf = self;
	TGTableRow *row = [TGTableRow textRowWithIdentifier:[NSString stringWithFormat:@"phone.%ld", (long)entry.key]
												  title:entry.label
												   text:entry.text
											placeholder:TGStr_UserInfo_PhonePlaceholder()
												numeric:NO
												 secure:NO
												changed:^(NSString *text) {
													[weakSelf phoneEntry:entry changedTo:text];
												}];
	row = [[row withTitleColumn] sanitizedWith:TGTableTextSanitizerPhone];
	row = [[row prefilledWith:@"+"] focusedWith:^{
		[weakSelf phoneEntryFocused:entry];
	}];
	row = [[row returningToNext] withRemoveControl];
	row = [row tappedWith:^{
		[weakSelf presentLabelPickerForEntry:entry];
	}];
	if (entry.hadText) {
		row.removeAction = ^{
			[weakSelf removePhoneEntry:entry];
		};
	}
	return row;
}

- (NSArray *)phoneRows {
	if ([self hasKnownPeer])
		return [NSArray arrayWithObject:[self knownPeerRow]];
	NSMutableArray *rows = [NSMutableArray array];
	for (TGNewContactPhoneEntry *entry in self.phoneEntries)
		[rows addObject:[self phoneRowForEntry:entry]];
	return rows;
}

- (NSArray *)optionRows {
	NSMutableArray *rows = [NSMutableArray array];
	__weak typeof(self) weakSelf = self;
	if (![self hasKnownPeer] && !self.controller.editingExistingContact) {
		TGTableRow *sync = [TGTableRow switchRowWithIdentifier:@"option.sync"
														 title:TGStr_AddContact_SyncToPhone()
															on:self.syncToPhone
													   changed:^(BOOL on) {
														   weakSelf.syncToPhone = on;
													   }];
		[rows addObject:[sync styledWithTitleStyle:TGTableTextStyleBold17
									   detailStyle:TGTableTextStyleDefault
									   detailLines:1
										 disclosed:NO]];
	}
	if (self.controller.offersShareException) {
		TGTableRow *share = [TGTableRow switchRowWithIdentifier:@"option.share"
														  title:TGStr_Conversation_ShareMyPhoneNumber()
															 on:self.sharePhoneNumber
														changed:^(BOOL on) {
															weakSelf.sharePhoneNumber = on;
														}];
		[rows addObject:[share styledWithTitleStyle:TGTableTextStyleBold17
										detailStyle:TGTableTextStyleDefault
										detailLines:1
										  disclosed:NO]];
	}
	return rows;
}

- (BOOL)hasOptions {
	return [self optionRows].count > 0;
}

- (BOOL)showsQRSection {
	return ![self hasKnownPeer] && !self.controller.editingExistingContact && !self.resolvedUserId;
}

- (BOOL)canSave {
	return !self.saving && [self isFormValid];
}

- (NSString *)screenTitle {
	return self.controller.editingExistingContact ? TGStr_NewContact_EditTitle() : TGStr_NewContact_Title();
}

- (NSString *)phoneStatus {
	if ([self hasKnownPeer]) {
		if (self.controller.prefillPhone.length || self.controller.editingExistingContact)
			return nil;
		return TGStr_NewContact_PhoneOnlySharedWhenMutual();
	}
	if (self.resolving)
		return TGStr_NewContact_PhoneCheckingNumber();
	if (!self.resolveFinished)
		return nil;
	if (self.resolvedUserId) {
		if (self.resolvedName.length)
			return TGStr_NewContact_PhoneIsOnTelegram(self.resolvedName);
		return TGStr_NewContact_PhoneIsOnTelegramUnknownName();
	}
	return TGStr_NewContact_PhoneNotOnTelegramYet();
}

- (void)schedulePhoneLookup {
	if ([self hasKnownPeer])
		return;
	[NSObject cancelPreviousPerformRequestsWithTarget:self
											 selector:@selector(runPhoneLookup)
											   object:nil];
	NSString *phone = [self primaryPhone];
	if ([phone isEqualToString:self.resolvedForPhone])
		return;
	if (self.resolveFinished || self.resolving || self.resolvedForPhone) {
		self.resolving = NO;
		self.resolveFinished = NO;
		self.resolvedUserId = 0;
		self.resolvedName = nil;
		self.resolvedForPhone = nil;
		[self refreshScreenIfAttached];
	}
	if ([self digitsOf:phone].length < 5)
		return;
	[self performSelector:@selector(runPhoneLookup) withObject:nil afterDelay:1.0];
}

- (void)runPhoneLookup {
	NSString *phone = [self primaryPhone];
	if ([self digitsOf:phone].length < 5)
		return;
	self.resolving = YES;
	self.resolveFinished = NO;
	self.resolvedUserId = 0;
	self.resolvedName = nil;
	[self refreshScreenIfAttached];

	__weak typeof(self) weakSelf = self;
	[TGContactsService userForPhone:phone completion:^(TDUser *user, TDError *error) {
		TGNewContactDataSource *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (![[strongSelf primaryPhone] isEqualToString:phone])
			return;
		strongSelf.resolving = NO;
		strongSelf.resolveFinished = YES;
		strongSelf.resolvedForPhone = phone;
		strongSelf.resolvedUserId = user.identifier;
		NSString *first = user.firstName ?: @"";
		NSString *last = user.lastName ?: @"";
		NSString *name = [[NSString stringWithFormat:@"%@ %@", first, last]
			stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
		strongSelf.resolvedName = name.length ? name : nil;
		[strongSelf refreshScreenIfAttached];
	}];
}

- (void)presentLabelPickerForEntry:(TGNewContactPhoneEntry *)entry {
	UIViewController *host = self.controller;
	[host.view endEditing:YES];
	__weak typeof(self) weakSelf = self;
	TGPhoneLabelController *picker = [[TGPhoneLabelController alloc]
		initWithBridge:[[TGPhoneLabelScreenBridge alloc] initWithLabels:[self phoneLabels] selected:entry.label]];
	picker.onPick = ^(id<TGPhoneLabelItem> item) {
		TGNewContactDataSource *strongSelf = weakSelf;
		if (item.title.length)
			entry.label = item.title;
		[strongSelf refreshScreenIfAttached];
		[strongSelf.controller dismissViewControllerAnimated:YES completion:nil];
	};
	UINavigationController *navigation = [[UINavigationController alloc] initWithRootViewController:picker];
	[[TGTheme shared] styleNavigationBar:navigation.navigationBar];
	[host presentViewController:navigation animated:YES completion:nil];
}

- (void)closeSelf {
	UIViewController *controller = self.controller;
	[controller.view endEditing:YES];
	if (controller.navigationController.viewControllers.count > 1) {
		[controller.navigationController popViewControllerAnimated:YES];
		return;
	}
	UIViewController *presenting = controller.presentingViewController;
	if (!presenting)
		presenting = controller.navigationController.presentingViewController;
	if (presenting)
		[presenting dismissViewControllerAnimated:YES completion:nil];
	else
		[controller dismissViewControllerAnimated:YES completion:nil];
}

- (void)cancelTapped {
	[self closeSelf];
}

- (void)doneTapped {
	if (self.saving || ![self isFormValid])
		return;

	NSString *first = [self trimmed:self.headerView.firstNameField.text];
	NSString *last = [self trimmed:self.headerView.lastNameField.text];
	NSArray *phones = [self enteredPhones];
	NSString *primaryPhone = phones.count
		? [[phones objectAtIndex:0] objectForKey:@"phone"]
		: (self.controller.prefillPhone ?: @"");

	self.saving = YES;
	[self refreshScreenIfAttached];
	[self.controller.view endEditing:YES];

	if ([self writesAddressBookRecord])
		[self saveToAddressBookFirst:first last:last phones:phones];
	else if ([self updatesAddressBookRecord])
		[self updateAddressBookRecordFirst:first last:last phone:primaryPhone];

	void (^report)(BOOL, int64_t) = self.controller.onDone;
	BOOL share = self.sharePhoneNumber;

	if (self.resolvedUserId) {
		int64_t userId = self.resolvedUserId;
		[TGContactsService addContactWithUserId:userId
										  phone:primaryPhone
									  firstName:first
									   lastName:last
							   sharePhoneNumber:share
									 completion:^(TDError *error) {
										 if (report)
											 report(error == nil, error == nil ? userId : 0);
									 }];
	} else {
		[TGContactsService importContactWithPhone:primaryPhone
										firstName:first
										 lastName:last
									   completion:^(int64_t userId, TDError *error) {
										   if (report)
											   report(error == nil, userId);
									   }];
	}

	[self closeSelf];
}

- (void)saveToAddressBookFirst:(NSString *)first last:(NSString *)last phones:(NSArray *)phones {
#ifdef TG_DEMO
	ABAddressBookRef book = NULL;
#else
	ABAddressBookRef book = ABAddressBookCreateWithOptions(NULL, NULL);
#endif
	if (!book)
		return;
	UIImage *photo = self.avatarImage;
	ABAddressBookRequestAccessWithCompletion(book, ^(bool granted, CFErrorRef error) {
		if (!granted) {
			CFRelease(book);
			return;
		}
		dispatch_async(dispatch_get_main_queue(), ^{
			ABRecordRef person = ABPersonCreate();
			if (first.length)
				ABRecordSetValue(person, kABPersonFirstNameProperty, (__bridge CFStringRef)first, NULL);
			if (last.length)
				ABRecordSetValue(person, kABPersonLastNameProperty, (__bridge CFStringRef)last, NULL);

			ABMutableMultiValueRef phoneValues = ABMultiValueCreateMutable(kABMultiStringPropertyType);
			for (NSDictionary *item in phones) {
				ABMultiValueAddValueAndLabel(phoneValues,
					(__bridge CFStringRef)[item objectForKey:@"phone"],
					(__bridge CFStringRef)[item objectForKey:@"abLabel"], NULL);
			}
			ABRecordSetValue(person, kABPersonPhoneProperty, phoneValues, NULL);
			CFRelease(phoneValues);

			if (photo) {
				NSData *data = UIImageJPEGRepresentation(photo, 0.9f);
				if (data)
					ABPersonSetImageData(person, (__bridge CFDataRef)data, NULL);
			}

			ABAddressBookAddRecord(book, person, NULL);
			ABAddressBookSave(book, NULL);
			CFRelease(person);
			CFRelease(book);
		});
	});
}

- (void)updateAddressBookRecordFirst:(NSString *)first last:(NSString *)last phone:(NSString *)phone {
	NSString *targetDigits = [self digitsOf:phone];
	if (!targetDigits.length)
		return;
#ifdef TG_DEMO
	ABAddressBookRef book = NULL;
#else
	ABAddressBookRef book = ABAddressBookCreateWithOptions(NULL, NULL);
#endif
	if (!book)
		return;
	ABAddressBookRequestAccessWithCompletion(book, ^(bool granted, CFErrorRef error) {
		if (!granted) {
			CFRelease(book);
			return;
		}
	dispatch_async(dispatch_get_main_queue(), ^{
			ABRecordRef matchedPerson = NULL;
			CFArrayRef people = ABAddressBookCopyArrayOfAllPeople(book);
			if (people) {
				CFIndex count = CFArrayGetCount(people);
				for (CFIndex i = 0; i < count && !matchedPerson; i++) {
					ABRecordRef person = CFArrayGetValueAtIndex(people, i);
					ABMultiValueRef phoneValues = ABRecordCopyValue(person, kABPersonPhoneProperty);
					if (!phoneValues)
						continue;
					CFIndex phoneCount = ABMultiValueGetCount(phoneValues);
					for (CFIndex j = 0; j < phoneCount; j++) {
						NSString *raw = (__bridge_transfer NSString *)
							ABMultiValueCopyValueAtIndex(phoneValues, j);
						if ([[self digitsOf:(raw ?: @"")] isEqualToString:targetDigits]) {
							matchedPerson = person;
							break;
						}
					}
					CFRelease(phoneValues);
				}
			}
			if (matchedPerson) {
				if (first.length)
					ABRecordSetValue(matchedPerson, kABPersonFirstNameProperty, (__bridge CFStringRef)first, NULL);
				if (last.length)
					ABRecordSetValue(matchedPerson, kABPersonLastNameProperty, (__bridge CFStringRef)last, NULL);
				ABAddressBookSave(book, NULL);
			}
			if (people)
				CFRelease(people);
			CFRelease(book);
		});
	});
}

- (void)addPhotoPressed {
	UIViewController *controller = self.controller;
	[controller.view endEditing:YES];
	NSMutableArray *actions = [NSMutableArray array];
	NSMutableArray *titles = [NSMutableArray array];
	if ([UIImagePickerController isSourceTypeAvailable:UIImagePickerControllerSourceTypeCamera]) {
		[titles addObject:TGStr_Common_TakePhoto()];
		[actions addObject:@"camera"];
	}
	if ([UIImagePickerController isSourceTypeAvailable:UIImagePickerControllerSourceTypePhotoLibrary]) {
		[titles addObject:TGStr_Media_ChooseFromGallery()];
		[actions addObject:@"library"];
	}
	if (!actions.count) {
		[[[TGAlertView alloc] initWithTitle:TGStr_NewContact_Title()
									message:TGStr_Settings_ThereIsNoCameraAndNo()
								   delegate:nil
						  cancelButtonTitle:TGStr_Common_OK()
						  otherButtonTitles:nil] show];
		return;
	}
	NSInteger cancelIndex;
	UIActionSheet *sheet = [TGActionSheetIndexBuilder
				sheetWithTitle:nil
					  delegate:self
				   otherTitles:titles
			  destructiveIndex:-1
				   cancelTitle:TGStr_Common_Cancel()
		destructiveButtonIndex:NULL
			 cancelButtonIndex:&cancelIndex];
	sheet.tag = 240;
	self.photoSheetActions = actions;
	[sheet tg_showFromRect:CGRectMake(CGRectGetMidX(controller.view.bounds), CGRectGetMidY(controller.view.bounds), 1, 1)
					inView:controller.view];
}

- (void)actionSheet:(UIActionSheet *)sheet clickedButtonAtIndex:(NSInteger)index {
	if (sheet.tag != 240 || index == sheet.cancelButtonIndex)
		return;
	if ((NSUInteger)index >= self.photoSheetActions.count)
		return;
	[self presentPhotoPickerFromSource:
			[self.photoSheetActions[index] isEqualToString:@"camera"]
			? UIImagePickerControllerSourceTypeCamera
			: UIImagePickerControllerSourceTypePhotoLibrary];
}

- (void)presentPhotoPickerFromSource:(UIImagePickerControllerSourceType)source {
	UIImagePickerController *picker = [[UIImagePickerController alloc] init];
	picker.sourceType = source;
	picker.delegate = self;
	picker.allowsEditing = YES;
	[self.controller presentViewController:picker animated:YES completion:nil];
}

- (void)imagePickerController:(UIImagePickerController *)picker didFinishPickingMediaWithInfo:(NSDictionary *)info {
	UIImage *image = [info objectForKey:UIImagePickerControllerEditedImage];
	if (!image)
		image = [info objectForKey:UIImagePickerControllerOriginalImage];
	if (image) {
		self.avatarImage = image;
		[self.headerView setAvatarImage:image];
	}
	[picker dismissViewControllerAnimated:YES completion:nil];
}

- (void)imagePickerControllerDidCancel:(UIImagePickerController *)picker {
	[picker dismissViewControllerAnimated:YES completion:nil];
}

- (void)qrTapped {
	[self.controller.view endEditing:YES];
	TGQRViewController *scanner = [[TGQRViewController alloc] init];
	__weak typeof(self) weakSelf = self;
	__weak typeof(scanner) weakScanner = scanner;
	scanner.onCode = ^BOOL(NSString *payload) {
		TGNewContactDataSource *strongSelf = weakSelf;
		if (!strongSelf)
			return YES;
		[TGContactsService resolveContactQRCode:payload completion:^(TDUser *user, BOOL recognizedCode, TDError *error) {
			TGNewContactDataSource *innerSelf = weakSelf;
			int64_t userId = user.identifier;
			if (!innerSelf)
				return;
			TGNewContactViewController *controller = innerSelf.controller;
			if (!userId) {
				NSString *codeMessage = recognizedCode
					? TGStr_AuthSessions_AddDevice_InvalidQRCode()
					: TGStr_Contacts_QrCode_NoCodeFound();
				[[[TGAlertView alloc] initWithTitle:TGStr_PeerInfo_QRCode_Title()
											message:codeMessage
										   delegate:nil
								  cancelButtonTitle:TGStr_Common_OK()
								  otherButtonTitles:nil] show];
				TGQRViewController *stillScanning = weakScanner;
				[stillScanning resumeScanning];
				return;
			}
			TGNewContactViewController *form = [[TGNewContactViewController alloc] init];
			form.peerUserId = userId;
			form.prefillFirstName = user.firstName ?: @"";
			form.prefillLastName = user.lastName ?: @"";
			form.prefillPhone = user.phoneNumber ?: @"";
			form.onDone = controller.onDone;
			NSMutableArray *stack = [controller.navigationController.viewControllers mutableCopy];
			[stack removeLastObject];
			[stack removeLastObject];
			[stack addObject:form];
			[controller.navigationController setViewControllers:stack animated:YES];
		}];
		return YES;
	};
	[self.controller.navigationController pushViewController:scanner animated:YES];
}

@end
