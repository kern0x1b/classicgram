#import "TGNewContactViewController.h"
#import "TGNewContactListBridge.h"
#import "TGNewContactPhoneRow.h"
#import "UIViewController+TGListPopover.h"
#import "TGPhoneLabelController.h"
#import "TGPhoneLabelScreenBridge.h"
#import "TGContactsService.h"
#import "TGQRViewController.h"
#import "TGAlertView.h"
#import "TGStrings.h"
#import "TGTheme.h"
#import "TDError.h"
#import "TDUser.h"
#import <AddressBook/AddressBook.h>

@interface TGNewContactPhoneEntry : NSObject

@property (nonatomic, assign) NSInteger key;
@property (nonatomic, copy) NSString *label;
@property (nonatomic, copy) NSString *text;
@property (nonatomic, assign) BOOL hadText;

@end

@implementation TGNewContactPhoneEntry

@end

@interface TGNewContactViewController () <TGNewContactListHandler>

@property (nonatomic, strong) NSMutableArray *phoneEntries;
@property (nonatomic, assign) NSInteger entryCounter;
@property (nonatomic, strong) NSArray *labelDisplayNames;
@property (nonatomic, strong) NSArray *labelIdentifiers;
@property (nonatomic, assign) BOOL syncEnabled;
@property (nonatomic, assign) BOOL shareEnabled;
@property (nonatomic, assign) BOOL saving;
@property (nonatomic, assign) BOOL resolving;
@property (nonatomic, assign) BOOL resolveFinished;
@property (nonatomic, assign) int64_t resolvedUserId;
@property (nonatomic, copy) NSString *resolvedName;
@property (nonatomic, copy) NSString *resolvedForPhone;
@property (nonatomic, strong) UIImage *avatarImage;
@property (nonatomic, copy) NSString *firstNameText;
@property (nonatomic, copy) NSString *lastNameText;
@property (nonatomic, strong) TGNewContactListBridge *list;

- (NSArray *)phoneRows;
- (void)refreshModels;

@end

@implementation TGNewContactViewController

- (instancetype)init {
	TGNewContactListBridge *list = [[TGNewContactListBridge alloc] init];
	self = [super initWithBridge:list];
	if (!self)
		return nil;
	self.list = list;
	list.handler = self;
	self.syncEnabled = YES;
	_phoneEntries = [NSMutableArray array];
	return self;
}

- (void)viewWillDisappear:(BOOL)animated {
	[super viewWillDisappear:animated];
	[self.view endEditing:YES];
}

- (BOOL)hasKnownPeer {
	return self.peerUserId != 0;
}

- (BOOL)writesAddressBookRecord {
	return self.syncToPhone && !self.editingExistingContact && ![self hasKnownPeer];
}

- (BOOL)updatesAddressBookRecord {
	return self.syncToPhone && self.editingExistingContact;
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

- (TGNewContactPhoneEntry *)entryForKey:(NSInteger)key {
	for (TGNewContactPhoneEntry *entry in self.phoneEntries) {
		if (entry.key == key)
			return entry;
	}
	return nil;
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
	if (![self trimmed:self.firstNameText].length)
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
	[self refreshModels];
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
	[self refreshModels];
}

- (void)removePhoneEntry:(TGNewContactPhoneEntry *)entry {
	[self.phoneEntries removeObjectIdenticalTo:entry];
	if (!self.phoneEntries.count)
		[self.phoneEntries addObject:[self makePhoneEntry]];
	[self schedulePhoneLookup];
	[self refreshModels];
}

- (TGNewContactPhoneRow *)knownPeerRow {
	NSString *phone = self.prefillPhone;
	BOOL hidden = phone.length == 0;
	NSString *text = hidden
		? TGStr_ContactInfo_PhoneNumberHidden()
		: ([phone hasPrefix:@"+"] ? phone : [@"+" stringByAppendingString:phone]);
	TGNewContactPhoneRow *row = [[TGNewContactPhoneRow alloc] init];
	row.rowId = @"known.phone";
	row.key = -1;
	row.label = TGStr_ContactInfo_PhoneLabelMobile();
	row.text = text;
	row.knownWithPhone = !hidden;
	row.knownHidden = hidden;
	return row;
}

- (TGNewContactPhoneRow *)phoneRowForEntry:(TGNewContactPhoneEntry *)entry {
	TGNewContactPhoneRow *row = [[TGNewContactPhoneRow alloc] init];
	row.rowId = [NSString stringWithFormat:@"phone.%ld", (long)entry.key];
	row.key = entry.key;
	row.editable = YES;
	row.label = entry.label;
	row.text = entry.text;
	row.canRemove = entry.hadText;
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

- (BOOL)hasSync {
	return ![self hasKnownPeer] && !self.editingExistingContact;
}

- (BOOL)hasOptions {
	return [self hasSync] || self.offersShareException;
}

- (BOOL)showsQRSection {
	return ![self hasKnownPeer] && !self.editingExistingContact && !self.resolvedUserId;
}

- (BOOL)canSave {
	return !self.saving && [self isFormValid];
}

- (NSString *)phoneStatus {
	if ([self hasKnownPeer]) {
		if (self.prefillPhone.length || self.editingExistingContact)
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
		[self refreshModels];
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
	[self refreshModels];

	__weak typeof(self) weakSelf = self;
	[TGContactsService userForPhone:phone completion:^(TDUser *user, TDError *error) {
		TGNewContactViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (![[strongSelf primaryPhone] isEqualToString:phone])
			return;
		strongSelf.resolving = NO;
		strongSelf.resolveFinished = YES;
		strongSelf.resolvedForPhone = phone;
		strongSelf.resolvedUserId = user.identifier;
		NSString *first = user.firstName;
		NSString *last = user.lastName;
		NSString *name = [[NSString stringWithFormat:@"%@ %@", first, last]
			stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
		strongSelf.resolvedName = name.length ? name : nil;
		[strongSelf refreshModels];
	}];
}

- (void)presentLabelPickerForEntry:(TGNewContactPhoneEntry *)entry fromRect:(CGRect)rect {
	__weak typeof(self) weakSelf = self;
	[self.view endEditing:YES];
	TGPhoneLabelController *picker = [[TGPhoneLabelController alloc]
		initWithBridge:[[TGPhoneLabelScreenBridge alloc] initWithLabels:[self phoneLabels] selected:entry.label]];
	picker.onPick = ^(id<TGPhoneLabelItem> item) {
		TGNewContactViewController *strongSelf = weakSelf;
		if (item.title.length)
			entry.label = item.title;
		[strongSelf refreshModels];
		[strongSelf tg_dismissListControllerAnimated:YES completion:nil];
	};
	UINavigationController *navigation = [[UINavigationController alloc] initWithRootViewController:picker];
	[[TGTheme shared] styleNavigationBar:navigation.navigationBar];
	[self tg_presentListController:navigation fromRect:rect inView:self.tableView];
}

- (void)closeSelf {
	[self.view endEditing:YES];
	if (self.navigationController.viewControllers.count > 1) {
		[self.navigationController popViewControllerAnimated:YES];
		return;
	}
	UIViewController *presenting = self.presentingViewController;
	if (!presenting)
		presenting = self.navigationController.presentingViewController;
	if (presenting)
		[presenting dismissViewControllerAnimated:YES completion:nil];
	else
		[self dismissViewControllerAnimated:YES completion:nil];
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
						if ([[self digitsOf:raw] isEqualToString:targetDigits]) {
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

- (void)refreshModels {
	if (!self.isViewLoaded)
		return;
	self.list.models = [self phoneRows];
	[self refreshScreen];
}

#pragma mark list handler

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion {
	self.phoneEntries = [NSMutableArray array];
	self.firstNameText = self.prefillFirstName ?: @"";
	self.lastNameText = self.prefillLastName ?: @"";
	if ([self hasKnownPeer]) {
		self.resolvedUserId = self.peerUserId;
		self.resolveFinished = YES;
	} else {
		[self.phoneEntries addObject:[self makePhoneEntry]];
		[self.phoneEntries addObject:[self makePhoneEntry]];
		if (self.prefillPhone.length) {
			TGNewContactPhoneEntry *first = [self.phoneEntries objectAtIndex:0];
			first.text = [self.prefillPhone hasPrefix:@"+"]
				? self.prefillPhone
				: [@"+" stringByAppendingString:self.prefillPhone];
		}
	}
	completion([self phoneRows], nil);
}

- (void)selectModel:(TGNewContactPhoneRow *)model {
	TGNewContactPhoneEntry *entry = [self entryForKey:model.key];
	if (entry)
		[self presentLabelPickerForEntry:entry fromRect:[self rectForRowWithIdentifier:[@"phones_" stringByAppendingString:model.rowId]]];
}

- (void)changeModel:(TGNewContactPhoneRow *)model text:(NSString *)text {
	TGNewContactPhoneEntry *entry = [self entryForKey:model.key];
	if (!entry)
		return;
	[self phoneEntry:entry changedTo:text];
}

- (void)focusModel:(TGNewContactPhoneRow *)model {
	TGNewContactPhoneEntry *entry = [self entryForKey:model.key];
	if (entry)
		[self phoneEntryFocused:entry];
}

- (void)removeModel:(TGNewContactPhoneRow *)model {
	TGNewContactPhoneEntry *entry = [self entryForKey:model.key];
	if (entry)
		[self removePhoneEntry:entry];
}

#pragma mark content

- (id)photo {
	return self.avatarImage;
}

- (NSString *)firstName {
	return self.firstNameText ?: @"";
}

- (NSString *)lastName {
	return self.lastNameText ?: @"";
}

- (NSString *)screenTitle {
	return self.editingExistingContact ? TGStr_NewContact_EditTitle() : TGStr_NewContact_Title();
}

- (BOOL)showsPhoto {
	return !self.editingExistingContact && self.peerUserId == 0;
}

- (BOOL)hidesPhoto {
	return ![self showsPhoto];
}

- (BOOL)syncToPhone {
	return self.syncEnabled;
}

- (BOOL)sharePhoneNumber {
	return self.shareEnabled;
}

#pragma mark delegates

- (void)setFirstName:(NSString *)value {
	BOOL wasValid = [self canSave];
	self.firstNameText = value;
	if ([self canSave] != wasValid)
		[self refreshScreen];
}

- (void)setLastName:(NSString *)value {
	self.lastNameText = value;
}

- (void)setSyncToPhone:(BOOL)value {
	self.syncEnabled = value;
	[self refreshScreen];
}

- (void)setSharePhoneNumber:(BOOL)value {
	self.shareEnabled = value;
	[self refreshScreen];
}

- (void)photoPicked:(UIImage *)image {
	self.avatarImage = image;
}

- (void)cancelTapped {
	[self closeSelf];
}

- (void)doneTapped {
	if (![self canSave])
		return;

	NSString *first = [self trimmed:self.firstNameText];
	NSString *last = [self trimmed:self.lastNameText];
	NSArray *phones = [self enteredPhones];
	NSString *primaryPhone = phones.count
		? [[phones objectAtIndex:0] objectForKey:@"phone"]
		: (self.prefillPhone);

	self.saving = YES;
	[self refreshScreen];
	[self.view endEditing:YES];

	if ([self writesAddressBookRecord])
		[self saveToAddressBookFirst:first last:last phones:phones];
	else if ([self updatesAddressBookRecord])
		[self updateAddressBookRecordFirst:first last:last phone:primaryPhone];

	void (^report)(BOOL, int64_t) = self.onDone;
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

- (void)qrTapped {
	[self.view endEditing:YES];
	TGQRViewController *scanner = [[TGQRViewController alloc] init];
	__weak typeof(self) weakSelf = self;
	__weak typeof(scanner) weakScanner = scanner;
	scanner.onCode = ^BOOL(NSString *payload) {
		TGNewContactViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return YES;
		[TGContactsService resolveContactQRCode:payload completion:^(TDUser *user, BOOL recognizedCode, TDError *error) {
			TGNewContactViewController *innerSelf = weakSelf;
			int64_t userId = user.identifier;
			if (!innerSelf)
				return;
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
			form.prefillFirstName = user.firstName;
			form.prefillLastName = user.lastName;
			form.prefillPhone = user.phoneNumber;
			form.onDone = innerSelf.onDone;
			NSMutableArray *stack = [innerSelf.navigationController.viewControllers mutableCopy];
			[stack removeLastObject];
			[stack removeLastObject];
			[stack addObject:form];
			[innerSelf.navigationController setViewControllers:stack animated:YES];
		}];
		return YES;
	};
	[self.navigationController pushViewController:scanner animated:YES];
}

@end
