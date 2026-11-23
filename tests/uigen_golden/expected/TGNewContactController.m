#import "TGNewContactController.h"
#import "TGNewContactContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"
#import "TGAvatarPicker.h"

@interface TGNewContactController ()

@property (nonatomic, strong) id<TGNewContactBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGNewContactController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGNewContactBridge>)bridge {
	__block __weak TGNewContactController *controller = nil;
	self = [super initWithBuilder:^{ return [controller buildScreen]; } style:TGTableStyleGrouped];
	if (!self)
		return nil;
	controller = self;
	self.ownedBridge = bridge;
	self.bridge = bridge;
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	if (self.bridge == nil)
		[NSException raise:NSInternalInconsistencyException format:@"%@ has no bridge: pass one to initWithBridge:, or set bridge in init", NSStringFromClass([self class])];
	[self loadContent];
}

- (BOOL)canSave {
	return !self.saving && self.loaded && !self.loadFailed;
}

- (void)loadContent {
	__weak TGNewContactController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGNewContactController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error != nil) {
			strongSelf.loadFailed = YES;
			[strongSelf refreshScreen];
			return;
		}
		strongSelf.loaded = YES;
		[strongSelf refreshScreen];
	}];
}

- (TGTableScreen *)buildScreen {
	TGNewContactContent *content = [self.bridge content];
	NSString *firstName = [self.bridge firstName];
	BOOL hasOptions = [self.bridge hasOptions];
	BOOL hasSync = [self.bridge hasSync];
	BOOL hidesPhoto = [self.bridge hidesPhoto];
	NSString *lastName = [self.bridge lastName];
	BOOL offersShareException = [self.bridge offersShareException];
	NSString *phoneStatus = [self.bridge phoneStatus];
	id photo = [self.bridge photo];
	NSString *screenTitle = [self.bridge screenTitle];
	BOOL sharePhoneNumber = [self.bridge sharePhoneNumber];
	BOOL showsPhoto = [self.bridge showsPhoto];
	BOOL showsQRSection = [self.bridge showsQRSection];
	BOOL syncToPhone = [self.bridge syncToPhone];
	__weak TGNewContactController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:screenTitle copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableBarItem *leftBarItem = [TGTableBarItem barItem];
	leftBarItem.title = TGStr_Common_Cancel();
	leftBarItem.action = ^{ [weakSelf.bridge cancelTapped]; [weakSelf refreshScreen]; };
	screen.leftBarItems = @[ leftBarItem ];
	TGTableBarItem *rightBarItem = [TGTableBarItem barItem];
	rightBarItem.title = TGStr_Common_Done();
	rightBarItem.action = ^{ [weakSelf.bridge doneTapped]; [weakSelf refreshScreen]; };
	rightBarItem.enabled = [self canSave];
	rightBarItem.bold = YES;
	screen.rightBarItems = @[ rightBarItem ];
	TGAvatarPickerData *avatarPicker = [TGAvatarPickerData avatarPickerWithPlaceholder:TGAvatarPickerPlaceholderProfile];
	avatarPicker.image = photo;
	avatarPicker.pickAction = ^(UIImage *image) { [weakSelf.bridge photoPicked:image]; [weakSelf refreshScreen]; };
	avatarPicker.sourceTitles = @[TGStr_Common_TakePhoto(), TGStr_Media_ChooseFromGallery()];
	avatarPicker.sourceTypes = @[@(TGAvatarImageSourceCamera), @(TGAvatarImageSourceLibrary)];
	avatarPicker.addCaption = TGStr_NewContact_PhotoAdd();
	avatarPicker.photoCaption = TGStr_NewContact_PhotoPhoto();
	avatarPicker.height = 112;
	TGAvatarPickerField *avatarPickerField1 = [TGAvatarPickerField fieldWithIdentifier:@"first" value:firstName placeholder:TGStr_UserInfo_FirstNamePlaceholder()];
	avatarPickerField1.valueChanged = ^(NSString *text) { [weakSelf.bridge setFirstName:text]; };
	avatarPickerField1.returnKey = TGAvatarPickerReturnKeyNext;
	avatarPickerField1.maxLength = 64;
	TGAvatarPickerField *avatarPickerField2 = [TGAvatarPickerField fieldWithIdentifier:@"last" value:lastName placeholder:TGStr_UserInfo_LastNamePlaceholder()];
	avatarPickerField2.valueChanged = ^(NSString *text) { [weakSelf.bridge setLastName:text]; };
	avatarPicker.fields = @[avatarPickerField1, avatarPickerField2];
	avatarPicker.hidden = !(showsPhoto);
	screen.tableHeaderSlotData = avatarPicker;
	screen.tableHeaderSlotHeight = avatarPicker.hidden ? 0 : avatarPicker.height;
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"names" header:nil footer:nil];
	[section1 overrideUntitledHeaderHeight:10];
	[section1 addRow:[[[TGTableRow textRowWithIdentifier:@"first_name" title:nil text:firstName placeholder:TGStr_UserInfo_FirstNamePlaceholder() numeric:NO secure:NO changed:^(NSString *text) { [weakSelf.bridge setFirstName:text]; }] limitedToLength:64] returningToNext]];
	[section1 addRow:[TGTableRow textRowWithIdentifier:@"last_name" title:nil text:lastName placeholder:TGStr_UserInfo_LastNamePlaceholder() numeric:NO secure:NO changed:^(NSString *text) { [weakSelf.bridge setLastName:text]; }]];
	if (hidesPhoto) [screen addSection:section1];
	TGTableSection *section2 = [TGTableSection sectionWithIdentifier:@"phones" header:nil footer:phoneStatus];
	[section2 overrideUntitledHeaderHeight:10];
	[section2 overrideUntitledFooterHeight:0];
	for (id<TGNewContactItem> item in content.phones) {
	    if (item.editable) [section2 addRow:[[[[[[[[[TGTableRow textRowWithIdentifier:[NSString stringWithFormat:@"phones_%@", item.rowId] title:item.label text:item.text placeholder:TGStr_UserInfo_PhonePlaceholder() numeric:NO secure:NO changed:^(NSString *text) { [weakSelf.bridge changeItem:item text:text]; }] sanitizedWith:TGTableTextSanitizerPhone] returningToNext] withTitleColumn] prefilledWith:@"+"] focusedWith:^{ [weakSelf.bridge focusItem:item]; }] tappedWith:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] withRemoveControl] removableWhen:item.canRemove title:TGStr_Common_Delete() action:^{ [weakSelf.bridge removeItem:item]; }]];
	    if (item.knownWithPhone) [section2 addRow:[[[TGTableRow textRowWithIdentifier:[NSString stringWithFormat:@"phones_%@", item.rowId] title:item.label text:item.text placeholder:nil numeric:NO secure:NO changed:^(NSString *text) { [weakSelf.bridge changeItem:item text:text]; }] disabledWhen:YES] withTitleColumn]];
	    if (item.knownHidden) [section2 addRow:[[[[TGTableRow textRowWithIdentifier:[NSString stringWithFormat:@"phones_%@", item.rowId] title:item.label text:item.text placeholder:nil numeric:NO secure:NO changed:^(NSString *text) { [weakSelf.bridge changeItem:item text:text]; }] disabledWhen:YES] withTitleColumn] withTitleTone:TGTableRowToneMuted]];
	}
	[screen addSection:section2];
	TGTableSection *section3 = [TGTableSection sectionWithIdentifier:@"options" header:nil footer:nil];
	[section3 overrideUntitledHeaderHeight:10];
	if (hasSync) [section3 addRow:[[TGTableRow switchRowWithIdentifier:@"option_sync" title:TGStr_AddContact_SyncToPhone() on:syncToPhone changed:^(BOOL on) { [weakSelf.bridge setSyncToPhone:on]; }] styledWithTitleStyle:TGTableTextStyleBold17 detailStyle:TGTableTextStyleDefault detailLines:1 disclosed:NO]];
	if (offersShareException) [section3 addRow:[[TGTableRow switchRowWithIdentifier:@"option_share" title:TGStr_Conversation_ShareMyPhoneNumber() on:sharePhoneNumber changed:^(BOOL on) { [weakSelf.bridge setSharePhoneNumber:on]; }] styledWithTitleStyle:TGTableTextStyleBold17 detailStyle:TGTableTextStyleDefault detailLines:1 disclosed:NO]];
	if (hasOptions) [screen addSection:section3];
	TGTableSection *section4 = [TGTableSection sectionWithIdentifier:@"qr" header:nil footer:nil];
	[section4 overrideUntitledHeaderHeight:10];
	[section4 addRow:[TGTableRow actionRowWithIdentifier:@"qr" title:TGStr_AddContact_AddQR() enabled:YES action:^{ [weakSelf.bridge qrTapped]; [weakSelf refreshScreen]; }]];
	if (showsQRSection) [screen addSection:section4];
	return screen;
}

@end
