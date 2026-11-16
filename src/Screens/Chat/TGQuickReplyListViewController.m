#import "TGQuickReplyListViewController.h"
#import "TGNotificationCatalog.h"
#import "TGFlattenMessages.h"
#import "TGIcons.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGClient.h"
#import "TGClient+Messages.h"
#import "TGFriendlyError.h"
#import "TGQuickReplyService.h"
#import "TGTheme.h"
#import "TGSnackbar.h"
#import "TGAlertView.h"
#import "TGCapabilities.h"
#import "TGQuickReplyPreviewLayoutHost.h"
#import "TGMessagesDerivation.h"
#import "TGQuickReplyPreviewViewController.h"
#import "TGChatViewControllerInternal.h"
#import "TGQuickReplyListScreen.h"
#import "TGTableRow.h"

static const NSInteger kRenameAlertTag = 1;
static const NSInteger kCreateAlertTag = 2;
static const NSInteger kCreateTextAlertTag = 3;
static const NSInteger kEditMessageAlertTag = 4;
static const NSInteger kAddMessageAlertTag = 5;

@implementation TGQuickReplyPreviewViewController {
	NSArray *_messages;
	BOOL _loaded;
	UILabel *_statusLabel;
}

- (instancetype)init {
	self = [super initWithStyle:UITableViewStylePlain];
	return self;
}

- (void)dealloc {
	[[NSNotificationCenter defaultCenter] removeObserver:self];
	if (self.messagesUpdatedObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:self.messagesUpdatedObserverToken];
	if (self.shortcutsUpdatedObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:self.shortcutsUpdatedObserverToken];
}

- (void)viewDidLoad {
	[super viewDidLoad];
	self.title = [NSString stringWithFormat:@"/%@", self.shortcutName.length ? self.shortcutName : @"reply"];
	if ([self respondsToSelector:@selector(setEdgesForExtendedLayout:)])
		self.edgesForExtendedLayout = UIRectEdgeNone;
	[[TGTheme shared] styleNavigationBar:self.navigationController.navigationBar];
	UIBarButtonItem *addItem = [TGIcons headerAddBarButtonItemWithTarget:self action:@selector(addMessageTapped)];
	if (self.chatId != 0) {
		UIBarButtonItem *sendItem = [TGIcons headerBarButtonItemWithTitle:TGStr_MediaPicker_Send() bold:YES
				target:self action:@selector(sendTapped)];
		self.navigationItem.rightBarButtonItems = @[ sendItem, addItem ];
	} else {
		self.navigationItem.rightBarButtonItem = addItem;
	}

	_statusLabel = [[UILabel alloc] initWithFrame:CGRectZero];
	_statusLabel.font = [UIFont systemFontOfSize:15];
	_statusLabel.textColor = [[TGTheme shared] secondaryTextColour];
	_statusLabel.textAlignment = NSTextAlignmentCenter;
	_statusLabel.numberOfLines = 0;
	_statusLabel.text = TGStr_Channel_NotificationLoading();
	[self.view addSubview:_statusLabel];

	self.layoutHost = [[TGQuickReplyPreviewLayoutHost alloc] init];
	self.layoutHost.table = self.tableView;
	self.layoutHost.chatId = 0;
	self.layoutHost.group = NO;
	self.tableView.separatorStyle = UITableViewCellSeparatorStyleNone;
	if ([TGCapabilities canShowWallpaper]) {
		UIImageView *wallpaper = [[UIImageView alloc] initWithFrame:self.view.bounds];
		wallpaper.contentMode = UIViewContentModeScaleAspectFill;
		wallpaper.clipsToBounds = YES;
		wallpaper.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
		wallpaper.image = [[TGTheme shared] wallpaper];
		[self.view insertSubview:wallpaper atIndex:0];
		self.tableView.backgroundColor = [UIColor clearColor];
	} else {
		self.tableView.backgroundColor = [[TGTheme shared] chatBackgroundColour];
	}

	__weak typeof(self) weakSelf = self;
	self.messagesUpdatedObserverToken = [TGQuickReplyShortcutMessagesUpdated observe:^(TGQuickReplyShortcutMessagesUpdatedPayload *payload) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf messagesUpdated:payload];
	}];

	self.shortcutsUpdatedObserverToken = [TGQuickReplyShortcutsUpdated observe:^{
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf shortcutRenamedIfNeeded];
	}];

	NSArray *cached = [[TGClient shared] cachedQuickReplyShortcutMessages:self.shortcutId];
	if (cached)
		[self applyMessages:cached];
	[TGQuickReplyService loadQuickReplyShortcutMessagesWithShortcutId:self.shortcutId completion:^(__unused TDOk *ok, TDError *error) {
		if (error)
			[weakSelf loadTimedOut];
	}];
	[self performSelector:@selector(loadTimedOut) withObject:nil afterDelay:6.0];
	[self refreshStatus];
}

- (void)applyMessages:(NSArray *)messages {
	_messages = messages;
	_loaded = YES;
	self.layoutHost.messages = _messages;
	[self.layoutHost resolveUnknownSenders];
	[self.layoutHost fetchMissingQuotes];
	[self.layoutHost fetchMissingVoiceFiles];
	[self.layoutHost fetchMissingImages];
	[self.tableView reloadData];
	[self refreshStatus];
}

- (void)viewDidLayoutSubviews {
	[super viewDidLayoutSubviews];
	CGSize size = [_statusLabel.text sizeWithFont:_statusLabel.font
								constrainedToSize:CGSizeMake(self.view.bounds.size.width - 48, 1000)
									lineBreakMode:NSLineBreakByWordWrapping];
	_statusLabel.frame = CGRectMake(24, floor((self.view.bounds.size.height - size.height) / 2),
		self.view.bounds.size.width - 48, ceil(size.height));
}

- (void)messagesUpdated:(TGQuickReplyShortcutMessagesUpdatedPayload *)payload {
	if (payload.shortcutId != self.shortcutId)
		return;
	NSObject *cancelToken = self;
	[NSObject cancelPreviousPerformRequestsWithTarget:cancelToken selector:@selector(loadTimedOut) object:nil];
	[self applyMessages:[[TGClient shared] cachedQuickReplyShortcutMessages:self.shortcutId]];
}

- (void)loadTimedOut {
	if (_loaded)
		return;
	_statusLabel.text = TGStr_Chat_CouldNotLoadAPreviewOfThis();
	[self.view setNeedsLayout];
}

- (void)shortcutRenamedIfNeeded {
	NSInteger shortcutId = self.shortcutId;
	for (TDQuickReplyShortcut *shortcut in [[TGClient shared] quickReplyShortcuts]) {
		if (shortcut.identifier != shortcutId)
			continue;
		NSString *name = shortcut.name;
		if ([name isEqualToString:self.shortcutName ?: @""])
			return;
		self.shortcutName = name;
		self.title = [NSString stringWithFormat:@"/%@", name.length ? name : @"reply"];
		return;
	}
}

- (BOOL)shortcutStillExists {
	NSInteger shortcutId = self.shortcutId;
	for (TDQuickReplyShortcut *shortcut in [[TGClient shared] quickReplyShortcuts])
		if (shortcut.identifier == shortcutId)
			return YES;
	return NO;
}

- (void)refreshStatus {
	if (!_loaded) {
		_statusLabel.hidden = NO;
		_statusLabel.text = TGStr_Channel_NotificationLoading();
	} else if (_messages.count == 0) {
		_statusLabel.hidden = NO;
		_statusLabel.text = TGStr_Conversation_EmptyPlaceholder();
	} else {
		_statusLabel.hidden = YES;
	}
	[self.view setNeedsLayout];
}

- (void)sendTapped {
	if (self.chatId == 0)
		return;
	int64_t chatId = self.chatId;
	NSInteger shortcutId = self.shortcutId;
	__weak typeof(self) weakSelf = self;
	self.navigationItem.rightBarButtonItem.enabled = NO;
	[TGQuickReplyService sendQuickReplyShortcutMessagesWithChatId:chatId shortcutId:shortcutId completion:^(__unused TDMessages *messages, TDError *error) {
		TGQuickReplyPreviewViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			strongSelf.navigationItem.rightBarButtonItem.enabled = YES;
			[TGSnackbar showInView:strongSelf.view
							  text:TGStr_Toast_CouldNotSendQuickReply()
						   seconds:2
						  onCommit:nil];
			return;
		}
		if (strongSelf.onSent)
			strongSelf.onSent();
		[strongSelf.navigationController popViewControllerAnimated:YES];
	}];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
	return [self.layoutHost displayRowCount];
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
	return [self.layoutHost tableView:tableView heightForRowAtIndexPath:indexPath];
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
	return [self.layoutHost tableView:tableView cellForRowAtIndexPath:indexPath];
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
	[tableView deselectRowAtIndexPath:indexPath animated:YES];
	NSArray *group = [self.layoutHost messagesAtRow:indexPath.row];
	NSMutableArray *retryIds = [NSMutableArray array];
	for (NSDictionary *m in group)
		if ([m[@"canRetry"] boolValue] && TGQuickReplyMessageOf(m).identifier)
			[retryIds addObject:@(TGQuickReplyMessageOf(m).identifier)];
	if (retryIds.count) {
		NSString *shortcutName = self.shortcutName;
		__weak typeof(self) weakSelf = self;
		[TGQuickReplyService readdQuickReplyShortcutMessagesWithShortcutName:shortcutName messageIds:retryIds completion:^(__unused TDQuickReplyMessages *messages, TDError *error) {
			TGQuickReplyPreviewViewController *strongSelf = weakSelf;
			if (!strongSelf || !error)
				return;
			[TGSnackbar showInView:strongSelf.view
							  text:TGStr_Toast_CouldNotRetryQuickReply()
						   seconds:2
						  onCommit:nil];
		}];
		return;
	}

	if (group.count != 1)
		return;
	NSDictionary *message = group.firstObject;
	if (!TGQuickReplyMessageOf(message).identifier)
		return;
	if (![message[@"canBeEdited"] boolValue])
		return;
	if (![TGQuickReplyMessageOf(message).content.typeName isEqualToString:@"messageText"])
		return;
	[self presentEditMessageAlertWithMessage:message];
}

- (void)presentEditMessageAlertWithMessage:(NSDictionary *)message {
	self.editingMessageId = TGQuickReplyMessageOf(message).identifier;
	NSString *text = message[@"text"] ?: @"";
	TGAlertView *alert = [TGAlertView alloc];
	alert = [alert initWithTitle:TGStr_Conversation_EditCurrentMessage()
						 message:nil
						delegate:self
			   cancelButtonTitle:TGStr_Common_Cancel()
			   otherButtonTitles:TGStr_Conversation_LinkDialogSave(), nil];
	if ([alert respondsToSelector:@selector(setAlertViewStyle:)])
		alert.alertViewStyle = UIAlertViewStylePlainTextInput;
	[alert textFieldAtIndex:0].text = text;
	alert.tag = kEditMessageAlertTag;
	[alert show];
}

- (void)addMessageTapped {
	TGAlertView *alert = [TGAlertView alloc];
	alert = [alert initWithTitle:TGStr_QuickReply_CreateShortcutTitle()
						 message:TGStr_QuickReply_CreateShortcutTextPrompt()
						delegate:self
			   cancelButtonTitle:TGStr_Common_Cancel()
			   otherButtonTitles:TGStr_Conversation_LinkDialogSave(), nil];
	if ([alert respondsToSelector:@selector(setAlertViewStyle:)])
		alert.alertViewStyle = UIAlertViewStylePlainTextInput;
	alert.tag = kAddMessageAlertTag;
	[alert show];
}

- (void)finishAddingMessageWithAlert:(UIAlertView *)alertView buttonIndex:(NSInteger)buttonIndex {
	if (buttonIndex == alertView.cancelButtonIndex)
		return;
	NSString *text = [alertView textFieldAtIndex:0].text;
	if (!text.length) {
		[TGSnackbar showInView:self.view
						   text:TGStr_Chat_AQuickReplyNeedsText()
						seconds:2
					   onCommit:nil];
		return;
	}
	if (![self shortcutStillExists]) {
		[TGSnackbar showInView:self.view
						   text:TGStr_Toast_CouldNotSaveQuickReply()
						seconds:2
					   onCommit:nil];
		return;
	}

	NSString *shortcutName = self.shortcutName;
	__weak typeof(self) weakSelf = self;
	[TGQuickReplyService addShortcutNamed:shortcutName markdownText:text completion:^(TDError *error) {
		TGQuickReplyPreviewViewController *strongSelf = weakSelf;
		if (!strongSelf || !error)
			return;
		[TGSnackbar showInView:strongSelf.view
						  text:TGStr_Toast_CouldNotSaveQuickReply()
					   seconds:2
					  onCommit:nil];
	}];
}

- (void)alertView:(UIAlertView *)alertView didDismissWithButtonIndex:(NSInteger)buttonIndex {
	if (alertView.tag == kAddMessageAlertTag) {
		[self finishAddingMessageWithAlert:alertView buttonIndex:buttonIndex];
		return;
	}
	if (alertView.tag != kEditMessageAlertTag)
		return;
	if (buttonIndex == alertView.cancelButtonIndex)
		return;

	NSString *text = [alertView textFieldAtIndex:0].text;
	if (!text.length)
		return;

	int64_t messageId = self.editingMessageId;
	NSInteger shortcutId = self.shortcutId;
	__weak typeof(self) weakSelf = self;
	[TGQuickReplyService editShortcutMessageWithShortcutId:shortcutId messageId:messageId markdownText:text completion:^(TDError *error) {
		TGQuickReplyPreviewViewController *strongSelf = weakSelf;
		if (!strongSelf || !error)
			return;
		[TGSnackbar showInView:strongSelf.view
						  text:TGStr_Toast_CouldNotEditQuickReply()
					   seconds:2
					  onCommit:nil];
	}];
}

- (BOOL)tableView:(UITableView *)tableView canEditRowAtIndexPath:(NSIndexPath *)indexPath {
	return YES;
}

- (NSString *)tableView:(UITableView *)tableView
	titleForDeleteConfirmationButtonForRowAtIndexPath:(NSIndexPath *)indexPath {
	return TGStr_Common_Delete();
}

- (void)tableView:(UITableView *)tableView
	commitEditingStyle:(UITableViewCellEditingStyle)editingStyle
	 forRowAtIndexPath:(NSIndexPath *)indexPath {
	if (editingStyle != UITableViewCellEditingStyleDelete)
		return;
	NSArray *group = [self.layoutHost messagesAtRow:indexPath.row];
	NSMutableArray *ids = [NSMutableArray arrayWithCapacity:group.count];
	for (NSDictionary *m in group)
		if (TGQuickReplyMessageOf(m).identifier)
			[ids addObject:@(TGQuickReplyMessageOf(m).identifier)];
	if (!ids.count)
		return;

	NSInteger shortcutId = self.shortcutId;
	__weak typeof(self) weakSelf = self;
	[TGQuickReplyService deleteShortcutMessagesWithShortcutId:shortcutId messageIds:ids completion:^(TDError *error) {
		TGQuickReplyPreviewViewController *strongSelf = weakSelf;
		if (!strongSelf || !error)
			return;
		[TGSnackbar showInView:strongSelf.view
						  text:TGStr_Toast_CouldNotDeleteQuickReplyMessage()
					   seconds:2
					  onCommit:nil];
	}];
}

@end

@interface TGQuickReplyListViewController () <TGQuickReplyListScreenSource, UIAlertViewDelegate>

@property (nonatomic, assign) int64_t chatId;
@property (nonatomic, strong) NSArray<TDQuickReplyShortcut *> *shortcuts;
@property (nonatomic, assign) NSInteger renamingShortcutId;
@property (nonatomic, copy) NSString *pendingCreateText;
@property (nonatomic, copy) NSString *pendingCreateName;
@property (nonatomic, assign) BOOL autoPresentCreateAlert;
@property (nonatomic, assign) BOOL sendingShortcut;
@property (nonatomic, strong) id shortcutsChangedObserverToken;

@end

@implementation TGQuickReplyListViewController

- (instancetype)initWithChatId:(int64_t)chatId {
	__block __weak TGQuickReplyListViewController *source = nil;
	self = [super initWithBuilder:^{ return TGQuickReplyListScreenBuild(source); } style:TGQuickReplyListScreenStyle()];
	if (!self)
		return nil;
	source = self;
	_chatId = chatId;
	_shortcuts = [NSArray array];
	return self;
}

- (void)dealloc {
	[[NSNotificationCenter defaultCenter] removeObserver:self];
	if (self.shortcutsChangedObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:self.shortcutsChangedObserverToken];
}

- (void)viewDidLoad {
	[super viewDidLoad];

	__weak typeof(self) weakSelf = self;
	self.shortcutsChangedObserverToken = [TGQuickReplyShortcutsUpdated observeOnMainQueue:^{
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf shortcutsChanged];
	}];

	[self reload];
	[self loadShortcutsReportingFailure];
}

- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	[[TGTheme shared] styleNavigationBar:self.navigationController.navigationBar];
}

- (void)viewDidAppear:(BOOL)animated {
	[super viewDidAppear:animated];
	if (!self.autoPresentCreateAlert)
		return;
	self.autoPresentCreateAlert = NO;
	[self presentCreateShortcutAlert];
}

- (void)beginCreatingShortcutWithText:(NSString *)text {
	self.pendingCreateText = text ?: @"";
	self.autoPresentCreateAlert = YES;
	if (self.isViewLoaded && self.view.window) {
		self.autoPresentCreateAlert = NO;
		[self presentCreateShortcutAlert];
	}
}

- (void)presentCreateShortcutAlert {
	TGAlertView *alert = [TGAlertView alloc];
	alert = [alert initWithTitle:TGStr_QuickReply_CreateShortcutTitle()
						 message:TGStr_QuickReply_CreateShortcutText()
						delegate:self
			   cancelButtonTitle:TGStr_Common_Cancel()
			   otherButtonTitles:TGStr_Conversation_LinkDialogSave(), nil];
	if ([alert respondsToSelector:@selector(setAlertViewStyle:)])
		alert.alertViewStyle = UIAlertViewStylePlainTextInput;
	alert.tag = kCreateAlertTag;
	[alert show];
}

- (void)presentCreateShortcutTextAlert {
	TGAlertView *alert = [TGAlertView alloc];
	alert = [alert initWithTitle:TGStr_QuickReply_CreateShortcutTitle()
						 message:TGStr_QuickReply_CreateShortcutTextPrompt()
						delegate:self
			   cancelButtonTitle:TGStr_Common_Cancel()
			   otherButtonTitles:TGStr_Conversation_LinkDialogSave(), nil];
	if ([alert respondsToSelector:@selector(setAlertViewStyle:)])
		alert.alertViewStyle = UIAlertViewStylePlainTextInput;
	alert.tag = kCreateTextAlertTag;
	[alert show];
}

- (void)shortcutsChanged {
	[self reload];
}

- (void)reload {
	self.shortcuts = [[TGClient shared] quickReplyShortcuts];
	[self refreshScreen];
}

- (void)loadShortcutsReportingFailure {
	__weak typeof(self) weakSelf = self;
	[TGQuickReplyService loadQuickReplyShortcutsWithCompletion:^(__unused TDOk *ok, TDError *error) {
		TGQuickReplyListViewController *strongSelf = weakSelf;
		if (!strongSelf || !error)
			return;
		[TGSnackbar showInView:strongSelf.view
						  text:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError())
					   seconds:2
					  onCommit:nil];
	}];
}

#pragma mark - the screen

- (NSArray *)shortcutRows {
	__weak typeof(self) weakSelf = self;
	NSMutableArray *rows = [NSMutableArray array];
	NSInteger index = 0;
	for (TDQuickReplyShortcut *shortcut in self.shortcuts) {
		NSString *name = shortcut.name;
		NSInteger count = shortcut.messageCount;
		NSString *preview = TGQuickReplyPreview(shortcut.firstMessage);
		NSString *detail = preview ?: @"";
		if (count > 1) {
			NSString *countText = TGStr_ChatList_Search_Messages(count);
			detail = preview.length
				? [NSString stringWithFormat:@"%@ · %@", preview, countText]
				: countText;
		}
		TGTableRow *row = [TGTableRow subtitleRowWithIdentifier:[NSString stringWithFormat:@"shortcut_%ld", (long)index]
														  title:[NSString stringWithFormat:@"/%@", name.length ? name : @"reply"]
													   subtitle:detail
														 action:^{
															 [weakSelf shortcutTapped:shortcut];
														 }];
		row.accessoryAction = ^(NSIndexPath *indexPath) {
			[weakSelf openPreviewForShortcut:shortcut];
		};
		row.removeTitle = TGStr_Common_Delete();
		row.removeAction = ^{
			[weakSelf deleteShortcut:shortcut];
		};
		[rows addObject:row];
		index++;
	}
	return rows;
}

- (void)moveFrom:(NSInteger)from to:(NSInteger)to {
	if (from == to)
		return;
	NSMutableArray *reordered = [self.shortcuts mutableCopy];
	TDQuickReplyShortcut *moved = reordered[(NSUInteger)from];
	[reordered removeObjectAtIndex:(NSUInteger)from];
	[reordered insertObject:moved atIndex:(NSUInteger)to];
	self.shortcuts = reordered;

	NSMutableArray *ids = [NSMutableArray arrayWithCapacity:reordered.count];
	for (TDQuickReplyShortcut *shortcut in reordered)
		[ids addObject:@(shortcut.identifier)];

	__weak typeof(self) weakSelf = self;
	[TGQuickReplyService reorderShortcutsWithIds:ids completion:^(TDError *error) {
		TGQuickReplyListViewController *strongSelf = weakSelf;
		if (!strongSelf || !error)
			return;
		[strongSelf reload];
		[TGSnackbar showInView:strongSelf.view
						  text:TGStr_Toast_CouldNotReorderQuickReplies()
					   seconds:2
					  onCommit:nil];
	}];
}

- (void)shortcutTapped:(TDQuickReplyShortcut *)shortcut {
	NSInteger shortcutId = shortcut.identifier;

	if (self.tableView.editing) {
		[self renameShortcutId:shortcutId currentName:shortcut.name];
		return;
	}

	if (self.onPicked) {
		self.onPicked(shortcutId, shortcut.name);
		[self.navigationController popViewControllerAnimated:YES];
		return;
	}

	if (self.chatId == 0)
		return;

	if (self.sendingShortcut)
		return;
	self.sendingShortcut = YES;

	int64_t chatId = self.chatId;
	__weak typeof(self) weakSelf = self;
	[TGQuickReplyService sendQuickReplyShortcutMessagesWithChatId:chatId shortcutId:shortcutId completion:^(__unused TDMessages *messages, TDError *error) {
		TGQuickReplyListViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.sendingShortcut = NO;
		if (error) {
			[TGSnackbar showInView:strongSelf.view
							  text:TGStr_Toast_CouldNotSendQuickReply()
						   seconds:2
						  onCommit:nil];
			return;
		}
		if (strongSelf.onSent)
			strongSelf.onSent();
		[strongSelf.navigationController popViewControllerAnimated:YES];
	}];
}

- (void)openPreviewForShortcut:(TDQuickReplyShortcut *)shortcut {
	TGQuickReplyPreviewViewController *preview = [[TGQuickReplyPreviewViewController alloc] init];
	preview.shortcutId = shortcut.identifier;
	preview.shortcutName = shortcut.name;
	preview.chatId = self.chatId;
	__weak typeof(self) weakSelf = self;
	preview.onSent = ^{
		TGQuickReplyListViewController *strongSelf = weakSelf;
		if (strongSelf.onSent)
			strongSelf.onSent();
	};
	[self.navigationController pushViewController:preview animated:YES];
}

- (void)deleteShortcut:(TDQuickReplyShortcut *)shortcut {
	NSInteger shortcutId = shortcut.identifier;
	__weak typeof(self) weakSelf = self;
	[TGQuickReplyService deleteShortcutWithId:shortcutId completion:^(TDError *error) {
		TGQuickReplyListViewController *strongSelf = weakSelf;
		if (!strongSelf || !error)
			return;
		[TGSnackbar showInView:strongSelf.view
						  text:TGStr_Toast_CouldNotDeleteQuickReply()
					   seconds:2
					  onCommit:nil];
	}];
}

- (void)renameShortcutId:(NSInteger)shortcutId currentName:(NSString *)name {
	self.renamingShortcutId = shortcutId;
	TGAlertView *alert = [TGAlertView alloc];
	alert = [alert initWithTitle:TGStr_QuickReply_ShortcutPlaceholder()
						 message:nil
						delegate:self
			   cancelButtonTitle:TGStr_Common_Cancel()
			   otherButtonTitles:TGStr_Conversation_LinkDialogSave(), nil];
	alert.alertViewStyle = UIAlertViewStylePlainTextInput;
	[alert textFieldAtIndex:0].text = name ?: @"";
	alert.tag = kRenameAlertTag;
	[alert show];
}

- (void)alertView:(UIAlertView *)alertView didDismissWithButtonIndex:(NSInteger)buttonIndex {
	if (alertView.tag == kCreateAlertTag) {
		[self finishCreatingShortcutWithAlert:alertView buttonIndex:buttonIndex];
		return;
	}
	if (alertView.tag == kCreateTextAlertTag) {
		[self finishCreatingShortcutTextWithAlert:alertView buttonIndex:buttonIndex];
		return;
	}
	if (alertView.tag != kRenameAlertTag) {
		return;
	}
	[self finishRenamingShortcutWithAlert:alertView buttonIndex:buttonIndex];
}

- (void)finishRenamingShortcutWithAlert:(UIAlertView *)alertView buttonIndex:(NSInteger)buttonIndex {
	if (buttonIndex == alertView.cancelButtonIndex)
		return;
	NSString *name = [alertView textFieldAtIndex:0].text;
	NSInteger shortcutId = self.renamingShortcutId;
	if (!name.length)
		return;

	BOOL duplicate = NO;
	for (TDQuickReplyShortcut *shortcut in self.shortcuts) {
		if (shortcut.identifier == shortcutId)
			continue;
		if ([shortcut.name caseInsensitiveCompare:name] == NSOrderedSame) {
			duplicate = YES;
			break;
		}
	}
	if (duplicate) {
		[TGSnackbar showInView:self.view
						  text:TGStr_QuickReply_ShortcutExistsInlineError()
					   seconds:2
					  onCommit:nil];
		return;
	}

	__weak typeof(self) weakSelf = self;
	[TGQuickReplyService checkQuickReplyShortcutNameWithName:name completion:^(__unused TDOk *ok, TDError *error) {
		TGQuickReplyListViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			[TGSnackbar showInView:strongSelf.view
							  text:TGStr_QuickReply_ShortcutInvalidInlineError()
						   seconds:2
						  onCommit:nil];
			return;
		}
		[TGQuickReplyService setQuickReplyShortcutNameWithShortcutId:shortcutId name:name completion:^(__unused TDOk *renamed, TDError *renameError) {
			TGQuickReplyListViewController *innerSelf = weakSelf;
			if (!innerSelf || !renameError)
				return;
			[TGSnackbar showInView:innerSelf.view
							  text:TGStr_Toast_CouldNotRename()
						   seconds:2
						  onCommit:nil];
		}];
	}];
}

- (void)finishCreatingShortcutWithAlert:(UIAlertView *)alertView buttonIndex:(NSInteger)buttonIndex {
	NSString *text = self.pendingCreateText;
	self.pendingCreateText = nil;
	if (buttonIndex == alertView.cancelButtonIndex)
		return;

	NSString *name = [alertView textFieldAtIndex:0].text;
	if (!name.length) {
		[TGSnackbar showInView:self.view
						   text:TGStr_Chat_AQuickReplyNeedsAName()
						seconds:2
					   onCommit:nil];
		return;
	}

	__weak typeof(self) weakSelf = self;
	[TGQuickReplyService checkQuickReplyShortcutNameWithName:name completion:^(__unused TDOk *ok, TDError *error) {
		TGQuickReplyListViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			[TGSnackbar showInView:strongSelf.view
							  text:TGStr_QuickReply_ShortcutInvalidInlineError()
						   seconds:2
						  onCommit:nil];
			return;
		}
		if (!text.length) {
			strongSelf.pendingCreateName = name;
			[strongSelf presentCreateShortcutTextAlert];
			return;
		}
		[strongSelf submitNewShortcutNamed:name text:text];
	}];
}

- (void)finishCreatingShortcutTextWithAlert:(UIAlertView *)alertView buttonIndex:(NSInteger)buttonIndex {
	NSString *name = self.pendingCreateName;
	self.pendingCreateName = nil;
	if (buttonIndex == alertView.cancelButtonIndex || !name.length)
		return;

	NSString *text = [alertView textFieldAtIndex:0].text;
	if (!text.length) {
		[TGSnackbar showInView:self.view
						   text:TGStr_Chat_AQuickReplyNeedsText()
						seconds:2
					   onCommit:nil];
		return;
	}
	[self submitNewShortcutNamed:name text:text];
}

- (void)submitNewShortcutNamed:(NSString *)name text:(NSString *)text {
	__weak typeof(self) weakSelf = self;
	[TGQuickReplyService addShortcutNamed:name markdownText:text completion:^(TDError *error) {
		TGQuickReplyListViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			[TGSnackbar showInView:strongSelf.view
							  text:TGStr_Toast_CouldNotSaveQuickReply()
						   seconds:2
						  onCommit:nil];
			return;
		}
		[TGSnackbar showInView:strongSelf.view
						  text:TGStr_Chat_SavedAsAQuickReply()
					   seconds:2
					  onCommit:nil];
		[strongSelf loadShortcutsReportingFailure];
	}];
}

@end
