#import "TGTableReloadCoalescer.h"
#import "TGFoldersViewController.h"

static const CGFloat kRowHeight = 44.0f;
static const CGFloat kChatRowHeight = 51.0f;
static const CGFloat kCaptionInset = 20.0f;

static const NSInteger kLinkSheetTag = 201;
static const NSInteger kRenameLinkAlertTag = 202;

static const unsigned int kFolderTagColours[7] = {
	0xe15052, 0xe0802b, 0xa05ff3, 0x27a910, 0x27acce, 0x3391d4, 0xdd4371};

@interface TGFoldersViewController () <UITextFieldDelegate, UIAlertViewDelegate,
	UIActionSheetDelegate>

@property (nonatomic, strong) TGTableReloadCoalescer *avatarReload;
@property (nonatomic, assign) NSInteger chosenChatLimit;
@property (nonatomic, assign) NSInteger folderLimit;
@property (nonatomic, strong) NSMutableArray *inviteLinks;
@property (nonatomic, assign) BOOL linksLoaded;
@property (nonatomic, assign) NSInteger activeLinkIndex;

@property (nonatomic, strong) NSMutableDictionary *draft;
@property (nonatomic, assign) BOOL draftLoaded;
@property (nonatomic, assign) BOOL draftFailed;
@property (nonatomic, assign) BOOL savingDraft;
@property (nonatomic, strong) UITextField *nameField;

@property (nonatomic, strong) NSMutableDictionary *avatarImages;
@property (nonatomic, strong) NSMutableSet *avatarsRequested;
@property (nonatomic, strong) NSString *defaultIconName;

@property (nonatomic, strong) UILabel *statusLabel;

@end

@interface TGFoldersViewController (Internal)

- (UIImage *)avatarForChatId:(int64_t)chatId title:(NSString *)title;

@end

@interface TGFoldersViewController (Private)

- (void)viewWillAppear:(BOOL)animated;
- (void)viewWillLayoutSubviews;
- (void)applyTheme;
- (void)buildEditorButtons;
- (void)buildStatusLabel;
- (void)layoutStatusLabel;
- (void)showStatus:(NSString *)text;

- (void)loadDraft;
- (void)refreshSaveButtonEnabled;
- (void)refreshDefaultIcon;
- (NSMutableArray *)mutableIdsFrom:(id)value;
- (void)saveDraft;
- (NSArray *)includeKeys;
- (NSArray *)includeTitles;
- (NSArray *)excludeKeys;
- (NSArray *)excludeTitles;
- (BOOL)draftHasExcludeOrFilterSet;
- (void)toggleChanged:(UISwitch *)sender;
- (void)nameChanged:(UITextField *)field;
- (BOOL)textFieldShouldReturn:(UITextField *)field;
- (void)confirmDeleteFolder;
- (void)offerToLeaveChatsThenDelete;
- (void)finishDeletingFolder:(NSInteger)identifier leavingChats:(NSArray *)chatIds;
- (void)loadFolderLimit;
- (void)loadChosenChatLimit;
- (BOOL)folderLimitReached;

- (void)pushPickerForKey:(NSString *)key title:(NSString *)title;
- (void)pushChatPickerWithFixedChats:(NSArray *)chats selected:(NSArray *)selectedChatIds title:(NSString *)title completion:(void (^)(NSArray *chatIds))completion;
- (NSString *)titleForChatId:(NSNumber *)identifier;
- (NSString *)initialsForTitle:(NSString *)title;
- (void)pushIconPicker;
- (NSInteger)draftColourId;
- (void)selectDraftColourId:(NSInteger)colourId;

- (void)loadInviteLinks;
- (void)showNoChatsSelectedAlert;
- (void)showInviteLinkFiltersUnsupportedAlert;
- (void)createInviteLink;
- (void)finishCreatingInviteLinkWithChatIds:(NSArray *)chatIds;
- (NSDictionary *)activeLink;
- (void)openLinkActionsAtIndex:(NSInteger)index;
- (void)renameActiveLink;
- (void)pushChatPickerForEditingLink:(NSDictionary *)link withName:(NSString *)name;
- (void)finishEditingLink:(NSDictionary *)link name:(NSString *)name chatIds:(NSArray *)chatIds;
- (void)deleteLinkAtIndex:(NSInteger)index;
- (void)alertView:(UIAlertView *)alertView clickedButtonAtIndex:(NSInteger)buttonIndex;
- (void)actionSheet:(UIActionSheet *)sheet clickedButtonAtIndex:(NSInteger)index;

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView;
- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section;
- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath;
- (NSString *)captionForSection:(NSInteger)section;
- (CGFloat)tableView:(UITableView *)tableView heightForHeaderInSection:(NSInteger)section;
- (UIView *)tableView:(UITableView *)tableView viewForHeaderInSection:(NSInteger)section;
- (UIView *)disclosureAccessory;
- (void)markDisclosure:(UITableViewCell *)cell;
- (UITableViewCell *)editorCellFor:(UITableView *)tableView at:(NSIndexPath *)indexPath;
- (void)layoutColourSwatchesInCell:(UITableViewCell *)cell width:(CGFloat)width;
- (void)colourSwatchTapped:(UIButton *)sender;
- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath;
- (BOOL)tableView:(UITableView *)tableView canEditRowAtIndexPath:(NSIndexPath *)indexPath;
- (UITableViewCell *)plainCellFor:(UITableView *)tableView identifier:(NSString *)identifier style:(UITableViewCellStyle)style;
- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath;
- (void)tableView:(UITableView *)tableView willDisplayCell:(UITableViewCell *)cell forRowAtIndexPath:(NSIndexPath *)indexPath;
- (void)tableView:(UITableView *)tableView commitEditingStyle:(UITableViewCellEditingStyle)style forRowAtIndexPath:(NSIndexPath *)indexPath;
- (NSString *)tableView:(UITableView *)tableView titleForDeleteConfirmationButtonForRowAtIndexPath:(NSIndexPath *)indexPath;

@end
