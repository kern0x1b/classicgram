#import "TGChatFolderLinkPreviewViewController.h"
#import "TDError.h"
#import "TGChatFolderLinkPreviewScreen.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGClient.h"
#import "TGClient+ChatList.h"
#import "TGSnackbar.h"
#import "TGTableRow.h"

@interface TGChatFolderLinkPreviewViewController () <TGChatFolderLinkPreviewScreenSource>
@property (nonatomic, strong) NSMutableSet *selectedChatIds;
@property (nonatomic, strong) NSDictionary *titlesByChatId;
@property (nonatomic, assign) BOOL joining;
@end

@implementation TGChatFolderLinkPreviewViewController

+ (void)presentForInviteLink:(NSString *)link
	fromNavigationController:(UINavigationController *)navigationController {
	if (![link isKindOfClass:NSString.class] || !link.length)
		return;
	[[TGClient shared] checkFolderInviteLink:link completion:^(NSDictionary *reply, TDError *error) {
		NSDictionary *info = (!error && [reply isKindOfClass:NSDictionary.class]) ? reply : nil;
		if (!info) {
			UIAlertView *bad = [UIAlertView alloc];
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
		NSString *title = info[@"title"];
		screen.folderTitle = [title isKindOfClass:NSString.class] && title.length ? title : @"Folder";
		NSString *icon = info[@"icon"];
		screen.folderIconName = [icon isKindOfClass:NSString.class] ? icon : @"";
		NSNumber *folderId = info[@"folderId"];
		screen.folderId = [folderId isKindOfClass:NSNumber.class] ? folderId.integerValue : 0;
		NSArray *missing = info[@"missingChatIds"];
		screen.missingChatIds = [missing isKindOfClass:NSArray.class] ? missing : @[];
		NSArray *added = info[@"addedChatIds"];
		screen.addedChatIds = [added isKindOfClass:NSArray.class] ? added : @[];
		[navigationController pushViewController:screen animated:YES];
	}];
}

- (instancetype)init {
	__block __weak TGChatFolderLinkPreviewViewController *source = nil;
	self = [super initWithBuilder:^{ return TGChatFolderLinkPreviewScreenBuild(source); } style:TGChatFolderLinkPreviewScreenStyle()];
	if (self) {
		source = self;
	}
	return self;
}

- (void)viewDidLoad {
	self.selectedChatIds = [NSMutableSet setWithArray:(self.missingChatIds ?: @[])];
	[super viewDidLoad];

	if (self.missingChatIds.count) {
		__weak typeof(self) weakSelf = self;
		[[TGClient shared] titlesForChatIds:self.missingChatIds completion:^(NSDictionary *reply, TDError *error) {
			TGChatFolderLinkPreviewViewController *strongSelf = weakSelf;
			if (!strongSelf || error)
				return;
			strongSelf.titlesByChatId = [reply isKindOfClass:NSDictionary.class] ? reply : @{};
			[strongSelf refreshScreen];
		}];
	}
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

- (NSArray *)chatRows {
	NSMutableArray *rows = [NSMutableArray arrayWithCapacity:self.missingChatIds.count];
	__weak typeof(self) weakSelf = self;
	for (NSNumber *chatId in self.missingChatIds) {
		NSString *title = self.titlesByChatId[chatId];
		if (![title isKindOfClass:NSString.class] || !title.length)
			title = [[TGClient shared] cachedTitleForChatId:chatId.longLongValue];
		NSString *shownTitle = title.length ? title : TGStr_ChatList_UnnamedChat();
		NSString *identifier = [NSString stringWithFormat:@"chat_%lld", chatId.longLongValue];
		TGTableRow *row = [TGTableRow chatAvatarRowWithIdentifier:identifier title:shownTitle subtitle:nil
			chatId:chatId.longLongValue action:^{
				[weakSelf toggleChatId:chatId];
			}];
		[rows addObject:[row checkedWhen:[self.selectedChatIds containsObject:chatId]]];
	}
	return rows;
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
	for (NSNumber *chatId in (self.missingChatIds ?: @[]))
		if ([self.selectedChatIds containsObject:chatId])
			[picked addObject:chatId];

	NSString *link = self.inviteLink;
	NSString *name = self.screenTitle;
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] joinFolderByInviteLink:link chatIds:picked completion:^(TDError *error) {
		TGChatFolderLinkPreviewViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		UINavigationController *nc = strongSelf.navigationController;
		if (error) {
			strongSelf.joining = NO;
			[strongSelf refreshScreen];
			[TGSnackbar showInView:strongSelf.view
							   text:TGStr_Login_UnknownError()
							seconds:3
						   onCommit:nil];
			return;
		}
		[nc popViewControllerAnimated:YES];
		NSString *toast = TGStr_FolderLinkPreview_ToastFolderAddedTitle(name);
		[TGSnackbar showInView:nc.view text:toast seconds:3 onCommit:nil];
	}];
}

@end
