#import "TGFolderEditorViewController.h"
#import "TGFlattenChatList.h"

@class TDChatFolder;
@class TDChatFolderInviteLink;

@interface TGFolderEditorViewController () <UIAlertViewDelegate, UIActionSheetDelegate>

@property (nonatomic, assign, readonly) NSInteger folderId;
@property (nonatomic, strong) TDChatFolder *draft;
@property (nonatomic, assign) BOOL draftLoaded;
@property (nonatomic, assign) BOOL savingDraft;
@property (nonatomic, assign) NSInteger chosenChatLimit;
@property (nonatomic, assign) NSInteger folderLimit;
@property (nonatomic, strong) NSMutableArray *inviteLinks;
@property (nonatomic, strong) TDChatFolderInviteLink *activeLink;
@property (nonatomic, strong) NSString *defaultIconName;
@property (nonatomic, strong) UILabel *statusLabel;

- (void)showStatus:(NSString *)text;

@end

@interface TGFolderEditorViewController (Editing)

- (NSString *)trimmedTitle;
- (void)loadDraft;
- (void)commitDraft;
- (void)refreshDefaultIcon;
- (void)loadChosenChatLimit;
- (void)loadFolderLimit;
- (BOOL)folderLimitReached;
- (NSArray *)includeKeys;
- (NSArray *)includeTitles;
- (NSArray *)excludeKeys;
- (NSArray *)excludeTitles;
- (BOOL)draftHasExcludeOrFilterSet;
- (NSArray *)sectionRowsIncluding:(BOOL)included;
- (void)setFlag:(TGChatFolderFlagKey)flag on:(BOOL)on;
- (void)removeChatId:(NSNumber *)chatId fromKey:(TGChatFolderChatIdsKey)key;
- (void)addChatsToKey:(TGChatFolderChatIdsKey)key included:(BOOL)included;
- (void)nameChanged:(NSString *)text;
- (NSInteger)draftColourId;
- (void)selectColourId:(NSInteger)colourId;
- (NSString *)titleForChatId:(NSNumber *)identifier;
- (NSString *)iconDetail;
- (void)pushPickerForKey:(TGChatFolderChatIdsKey)key title:(NSString *)title;
- (void)pushIconPicker;
- (void)pushChatPickerWithFixedChats:(NSArray *)chats selected:(NSArray *)selectedChatIds title:(NSString *)title completion:(void (^)(NSArray *chatIds))completion;
- (void)confirmDeleteFolder;
- (void)offerToLeaveChatsThenDelete;
- (void)finishDeletingFolder:(NSInteger)identifier leavingChats:(NSArray *)chatIds;

@end

@interface TGFolderEditorViewController (InviteLinks)

- (void)loadInviteLinks;
- (NSArray *)inviteLinkRows;
- (void)showNoChatsSelectedAlert;
- (void)showInviteLinkFiltersUnsupportedAlert;
- (void)createInviteLink;
- (void)finishCreatingInviteLinkWithChatIds:(NSArray *)chatIds;
- (void)openLinkActionsForLink:(TDChatFolderInviteLink *)link;
- (void)renameActiveLink;
- (void)pushChatPickerForEditingLink:(TDChatFolderInviteLink *)link withName:(NSString *)name;
- (void)finishEditingLink:(TDChatFolderInviteLink *)link name:(NSString *)name chatIds:(NSArray *)chatIds;
- (void)deleteLink:(TDChatFolderInviteLink *)link;

@end
