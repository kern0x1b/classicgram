#import "TGChatFolderLinkPreviewViewController.h"
#import "TDError.h"
#import "TDLib.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGClient.h"
#import "TGClient+ChatList.h"
#import "TGFolderService.h"
#import "TGStorageService.h"
#import "TGSnackbar.h"
#import "TGAlertView.h"
#import "TGChatService.h"
#import "TGChatFolderLinkPreviewListBridge.h"
#import "TGChatFolderLinkPreviewModels.h"
#import "TGChatFolderLinkPreviewFields.h"

@interface TGChatFolderLinkPreviewViewController () <TGChatFolderLinkPreviewListHandler>
@property (nonatomic, strong) TGChatFolderLinkPreviewListBridge *list;
@property (nonatomic, strong) NSMutableSet *selectedChatIds;
@property (nonatomic, strong) NSDictionary *titlesByChatId;
@property (nonatomic, assign) BOOL joining;
@end

@interface TGChatFolderLinkPreviewViewController ()
@property (nonatomic, copy) NSString *folderTitle;
@property (nonatomic, copy) NSString *folderIconName;
@property (nonatomic, strong) NSArray *missingChatIds;
@end

@implementation TGChatFolderLinkPreviewViewController

+ (void)presentForInviteLink:(NSString *)link
	fromNavigationController:(UINavigationController *)navigationController {
	if (![link isKindOfClass:NSString.class] || !link.length)
		return;
	[TGFolderService checkFolderInviteLink:link completion:^(TDChatFolderInviteLinkInfo *info, TDError *error) {
		if (error || !info) {
			TGAlertView *bad = [TGAlertView alloc];
			bad = [bad initWithTitle:TGStr_ChatList_AddFolder()
							 message:TGStr_Chat_ErrorFolderLinkExpired()
							delegate:nil
				   cancelButtonTitle:TGStr_Common_OK()
				   otherButtonTitles:nil];
			[bad show];
			return;
		}

		TGChatFolderLinkPreviewViewController *screen = [[self alloc] init];
		screen.inviteLink = link;
		NSString *title = info.chatFolderInfo.name.text.text;
		screen.folderTitle = [title isKindOfClass:NSString.class] && title.length ? title : @"Folder";
		screen.folderId = info.chatFolderInfo.identifier;
		screen.missingChatIds = info.missingChatIds;
		screen.addedChatIds = info.addedChatIds;
		[navigationController pushViewController:screen animated:YES];
	}];
}

- (instancetype)init {
	TGChatFolderLinkPreviewListBridge *list = [[TGChatFolderLinkPreviewListBridge alloc] init];
	self = [super initWithBridge:list];
	if (self) {
		self.list = list;
		list.handler = self;
	}
	return self;
}

- (void)viewDidLoad {
	self.selectedChatIds = [NSMutableSet setWithArray:(self.missingChatIds ?: @[])];
	[super viewDidLoad];

	if (self.missingChatIds.count) {
		__weak typeof(self) weakSelf = self;
		[TGStorageService titlesForChatIds:self.missingChatIds completion:^(NSDictionary *reply, TDError *error) {
			TGChatFolderLinkPreviewViewController *strongSelf = weakSelf;
			if (!strongSelf || error)
				return;
			strongSelf.titlesByChatId = [reply isKindOfClass:NSDictionary.class] ? reply : @{};
			strongSelf.list.models = [strongSelf chatModels];
			[strongSelf refreshScreen];
		}];
	}
}

- (NSArray *)chatModels {
	NSMutableArray *models = [NSMutableArray arrayWithCapacity:self.missingChatIds.count];
	for (NSNumber *chatId in self.missingChatIds) {
		NSString *title = self.titlesByChatId[chatId];
		if (![title isKindOfClass:NSString.class] || !title.length)
			title = [TGChatService cachedTitleForChatId:chatId.longLongValue];
		NSString *shownTitle = title.length ? title : TGStr_ChatList_UnnamedChat();
		[models addObject:@{@"id" : chatId, @"title" : shownTitle}];
	}
	return models;
}

- (void)loadModelsWithCompletion:(void (^)(TGChatFolderLinkPreviewModels *container, NSError *error))completion {
	TGChatFolderLinkPreviewModels *container = [[TGChatFolderLinkPreviewModels alloc] init];
	container.models = [self chatModels];
	completion(container, nil);
}

- (BOOL)isSelectedModel:(NSDictionary *)model {
	NSNumber *chatId = model[@"id"];
	return [chatId isKindOfClass:NSNumber.class] && [self.selectedChatIds containsObject:chatId];
}

- (void)selectModel:(NSDictionary *)model {
	NSNumber *chatId = model[@"id"];
	if (![chatId isKindOfClass:NSNumber.class])
		return;
	[self toggleChatId:chatId];
}

- (NSString *)screenTitle {
	return self.folderTitle.length ? self.folderTitle : @"Folder";
}

- (NSString *)joinTitle {
	return TGStr_FolderLinkPreview_ButtonJoinChats();
}

- (BOOL)canJoin {
	return !self.joining;
}

- (BOOL)needsJoinAction {
	return self.folderId == 0 || self.missingChatIds.count > 0;
}

- (NSString *)missingTitle {
	if (!self.missingChatIds.count)
		return nil;
	return TGStr_FolderLinkPreview_ChatSectionJoinHeader((NSInteger)self.missingChatIds.count);
}

- (NSString *)addedText {
	return self.needsJoinAction ? nil : TGStr_FolderLinkPreview_TextAllAdded();
}

- (void)toggleChatId:(NSNumber *)chatId {
	if ([self.selectedChatIds containsObject:chatId])
		[self.selectedChatIds removeObject:chatId];
	else
		[self.selectedChatIds addObject:chatId];
	[self refreshScreen];
}

- (void)joinPressed {
	if (self.joining)
		return;
	self.joining = YES;
	[self refreshScreen];

	NSMutableArray *picked = [NSMutableArray array];
	for (NSNumber *chatId in (self.missingChatIds))
		if ([self.selectedChatIds containsObject:chatId])
			[picked addObject:chatId];

	NSString *link = self.inviteLink;
	NSString *name = self.screenTitle;
	__weak typeof(self) weakSelf = self;
	[TGFolderService joinFolderByInviteLink:link chatIds:picked completion:^(TDError *error) {
		TGChatFolderLinkPreviewViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		UINavigationController *nc = strongSelf.navigationController;
		if (error) {
			strongSelf.joining = NO;
			[strongSelf refreshScreen];
			[[[TGAlertView alloc] initWithTitle:TGStr_Error_ChatList_FolderJoin() message:TGStr_Login_UnknownError() delegate:nil cancelButtonTitle:TGStr_Common_OK() otherButtonTitles:nil] show];
			return;
		}
		[nc popViewControllerAnimated:YES];
		NSString *toast = TGStr_FolderLinkPreview_ToastFolderAddedTitle(name);
		[TGSnackbar showInView:nc.view text:toast seconds:3 onCommit:nil];
	}];
}

@end
