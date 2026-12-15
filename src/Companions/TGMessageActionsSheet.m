#import "TDError.h"
#import "TDLib.h"
#import "TGMessagePreview.h"
#import "TGMessageActionsSheet.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGPreferences.h"
#import "TGPopupMenu.h"
#import "TGActionSheet.h"
#import "TGAlertView.h"
#import "TGClient+Messages.h"
#import "TGClient+SecretChats.h"
#import "TGDisappearingMedia.h"
#import "TGFlattenMessages.h"
#import "TGMessageService.h"
#import "TGMessagesDerivation.h"

NSString *const TGMessageActionReact = @"react";
NSString *const TGMessageActionReply = @"reply";
NSString *const TGMessageActionQuote = @"quote";
NSString *const TGMessageActionEdit = @"edit";
NSString *const TGMessageActionCopy = @"copy";
NSString *const TGMessageActionSelectText = @"selectText";
NSString *const TGMessageActionCopyLink = @"copyLink";
NSString *const TGMessageActionForward = @"forward";
NSString *const TGMessageActionSaveImage = @"saveImage";
NSString *const TGMessageActionSaveVideo = @"saveVideo";
NSString *const TGMessageActionSaveGif = @"saveGif";
NSString *const TGMessageActionPin = @"pin";
NSString *const TGMessageActionUnpin = @"unpin";
NSString *const TGMessageActionTranslate = @"translate";
NSString *const TGMessageActionSummarize = @"summarize";
NSString *const TGMessageActionTranscribe = @"transcribe";
NSString *const TGMessageActionSelect = @"select";
NSString *const TGMessageActionDeleteForMe = @"deleteForMe";
NSString *const TGMessageActionDeleteForEveryone = @"deleteForEveryone";
NSString *const TGMessageActionReport = @"report";
NSString *const TGMessageActionSeenBy = @"seenBy";
NSString *const TGMessageActionViewAuthor = @"viewAuthor";
NSString *const TGMessageActionFactCheck = @"factCheck";
NSString *const TGMessageActionApprovePost = @"approvePost";
NSString *const TGMessageActionDeclinePost = @"declinePost";
NSString *const TGMessageActionSuggestPost = @"suggestPost";
NSString *const TGMessageActionSuggestPostEditMessage = @"suggestPostEditMessage";
NSString *const TGMessageActionSetNotificationSound = @"setNotificationSound";

static NSString *const TGMessageActionDeleteRow = @"deleteRow";

static BOOL TGMessageSheetHasTextToTranslate(TDMessage *message) {
	NSString *text = TGMessageDisappearsTyped(message)
		? TGDisappearingMediaLabel(message.content)
		: (TGMessageContentText(message.content).text ?: TGMessageContentCaption(message.content).text);
	return text.length > 0;
}

@interface TGMessageActionsSheet ()
@property (nonatomic, strong) NSArray *actionIds;
@property (nonatomic, strong) TGActionSheet *currentActionSheet;
@property (nonatomic, weak) UIView *hostView;
@property (nonatomic, copy) void (^completion)(NSString *action);
@property (nonatomic, assign) BOOL presenting;
@property (nonatomic, assign) CGPoint menuPoint;
@property (nonatomic, assign) BOOL finished;
@property (nonatomic, assign) BOOL canDeleteForMe;
@property (nonatomic, assign) BOOL canDeleteForEveryone;
@property (nonatomic, assign) BOOL confirming;
@property (nonatomic, assign) BOOL resolvedPinned;
@property (nonatomic, assign) NSInteger viewerCount;
@property (nonatomic, assign, readwrite) BOOL canGetViewers;
@property (nonatomic, assign, readwrite) BOOL canGetReadDate;
@property (nonatomic, weak) UIView *menuView;
@property (nonatomic, strong) id menuDismissToken;
@end

@implementation TGMessageActionsSheet

+ (instancetype)sheetForMessage:(int64_t)messageId inChat:(int64_t)chatId {
	TGMessageActionsSheet *sheet = [[TGMessageActionsSheet alloc] init];
	sheet.messageId = messageId;
	sheet.chatId = chatId;
	return sheet;
}

- (instancetype)init {
	self = [super init];
	if (self != nil)
		_allowsSelection = YES;
	return self;
}

- (void)dealloc {
	[self stopDismissalWatch];
}

#pragma mark - presenting

- (void)presentAtPoint:(CGPoint)point
				inView:(UIView *)host
			completion:(void (^)(NSString *action))completion {
	if (self.presenting || host == nil || self.messageId == 0 || self.chatId == 0) {
		if (completion)
			completion(nil);
		return;
	}

	self.presenting = YES;
	self.finished = NO;
	self.hostView = host;
	self.completion = completion;
	self.confirming = NO;
	self.resolvedPinned = self.pinned;

	__weak typeof(self) weakSelf = self;
	[TGMessageService messageMenuWithChatId:self.chatId
								  messageId:self.messageId
								 completion:^(TDMessageProperties *properties, TDMessage *message, TDAvailableReactions *reactions, TDError *error) {
									 dispatch_async(dispatch_get_main_queue(), ^{
										 __strong typeof(weakSelf) strongSelf = weakSelf;
										 if (strongSelf == nil || strongSelf.finished)
											 return;
										 if (error != nil || !properties || !message || !reactions) {
											 [strongSelf showMenuAtPoint:point properties:nil message:nil reactions:nil];
											 return;
										 }
										 strongSelf.canTranscribe = properties.canRecognizeSpeech;
										 [strongSelf resolveExtras:properties then:^{
											 __strong typeof(weakSelf) innerSelf = weakSelf;
											 if (innerSelf == nil || innerSelf.finished)
												 return;
											 [innerSelf showMenuAtPoint:point properties:properties message:message reactions:reactions];
										 }];
									 });
								 }];
}

- (void)resolveExtras:(TDMessageProperties *)properties then:(void (^)(void))done {
	__weak typeof(self) weakSelf = self;
	void (^afterPinned)(void) = ^{
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (strongSelf == nil || strongSelf.finished)
			return;
		if (!properties.canGetViewers) {
			done();
			return;
		}
		[[TGClient shared] viewersOfMessage:strongSelf.messageId
									 inChat:strongSelf.chatId
								 completion:^(NSArray *viewers, NSString *unavailableReason) {
									 dispatch_async(dispatch_get_main_queue(), ^{
										 __strong typeof(weakSelf) innerSelf = weakSelf;
										 if (innerSelf == nil || innerSelf.finished)
											 return;
										 innerSelf.viewerCount = [viewers isKindOfClass:NSArray.class]
											 ? (NSInteger)viewers.count
											 : 0;
										 done();
									 });
								 }];
	};

	if (!properties.canBePinned) {
		afterPinned();
		return;
	}
	[[TGClient shared] isMessagePinned:self.messageId
								inChat:self.chatId
							completion:^(BOOL pinned, TDError *error) {
								dispatch_async(dispatch_get_main_queue(), ^{
									__strong typeof(weakSelf) strongSelf = weakSelf;
									if (strongSelf == nil || strongSelf.finished)
										return;
									if (!error) strongSelf.resolvedPinned = pinned;
									afterPinned();
								});
							}];
}

- (void)showMenuAtPoint:(CGPoint)point
			 properties:(TDMessageProperties *)properties
				message:(TDMessage *)message
			  reactions:(TDAvailableReactions *)reactions {
	if (self.finished)
		return;

	self.presenting = NO;
	self.menuPoint = point;

	UIView *host = self.hostView;
	if (host == nil || host.window == nil) {
		[self finishWithAction:nil];
		return;
	}

	if (!properties || !message || !reactions) {
		[self reportUnavailable];
		return;
	}

	NSMutableArray *items = [[NSMutableArray alloc] init];
	NSMutableArray *ids = [[NSMutableArray alloc] init];
	[self buildItems:items ids:ids fromProperties:properties message:message reactions:reactions];

	if (items.count == 0) {
		[self reportUnavailable];
		return;
	}

	self.actionIds = ids;

	__weak typeof(self) weakSelf = self;
	[TGPopupMenu showItems:items atPoint:point inView:host
				  onChoice:^(NSInteger index, __unused NSString *title) {
					  [weakSelf menuChoseIndex:index];
				  }];

	self.menuView = [self openMenuViewInHost:host];
	if (self.menuView == nil) {
		[self finishWithAction:nil];
		return;
	}
	[self scheduleDismissalWatch];
}

- (UIView *)openMenuViewInHost:(UIView *)host {
	for (UIView *view in [host.subviews reverseObjectEnumerator]) {
		if ([view isKindOfClass:[TGPopupMenu class]])
			return view;
	}
	return nil;
}

- (void)scheduleDismissalWatch {
	if (self.menuDismissToken)
		return;
	__weak typeof(self) weakSelf = self;
	self.menuDismissToken = [[NSNotificationCenter defaultCenter]
		addObserverForName:TGPopupMenuDidDismissNotification
					object:nil
					 queue:nil
				usingBlock:^(NSNotification *note) {
					__strong typeof(weakSelf) strongSelf = weakSelf;
					[strongSelf menuDidDismiss:note];
				}];
}

- (void)menuDidDismiss:(NSNotification *)note {
	if (self.finished || self.confirming)
		return;
	if (note.object == nil || note.object != self.menuView)
		return;
	if ([note.userInfo[TGPopupMenuDismissedByChoiceKey] boolValue])
		return;
	[self finishWithAction:nil];
}

- (void)stopDismissalWatch {
	self.menuView = nil;
	if (self.menuDismissToken) {
		[[NSNotificationCenter defaultCenter] removeObserver:self.menuDismissToken];
		self.menuDismissToken = nil;
	}
}

- (void)add:(NSMutableArray *)items
			ids:(NSMutableArray *)ids
		  title:(NSString *)title
		   icon:(NSString *)icon
		 action:(NSString *)action
	destructive:(BOOL)destructive {
	NSMutableDictionary *item = [[NSMutableDictionary alloc] init];
	item[@"title"] = title;
	if (icon.length)
		item[@"icon"] = icon;
	if (destructive)
		item[@"destructive"] = @YES;
	[items addObject:item];
	[ids addObject:action];
}

- (void)buildItems:(NSMutableArray *)items
			   ids:(NSMutableArray *)ids
	fromProperties:(TDMessageProperties *)properties
		   message:(TDMessage *)message
		 reactions:(TDAvailableReactions *)reactions {
	BOOL hasText = self.messageText.length > 0;

	if (TGMsgCanReactTo(reactions))
		[self add:items ids:ids title:TGStr_Chat_ReactAction() icon:@"react"
				 action:TGMessageActionReact
			destructive:NO];

	if (properties.canBeReplied) {
		[self add:items ids:ids title:TGStr_Conversation_ContextMenuReply() icon:@"reply"
				 action:TGMessageActionReply
			destructive:NO];
		if (self.canQuoteText)
			[self add:items ids:ids title:TGStr_Conversation_ContextMenuQuote() icon:@"reply"
					 action:TGMessageActionQuote
				destructive:NO];
	}

	if (properties.canBeEdited || properties.canEditMedia)
		[self add:items ids:ids title:TGStr_Conversation_MessageDialogEdit() icon:@"edit"
				 action:TGMessageActionEdit
			destructive:NO];

	if (hasText && properties.canBeCopied) {
		[self add:items ids:ids title:TGStr_Conversation_ContextMenuCopy() icon:@"copy"
				 action:TGMessageActionCopy
			destructive:NO];
		[self add:items ids:ids title:TGStr_Conversation_ContextMenuSelectText() icon:@"copy"
				 action:TGMessageActionSelectText
			destructive:NO];
	}

	if (properties.canGetLink)
		[self add:items ids:ids title:TGStr_Conversation_ContextMenuCopyLink() icon:@"copy"
				 action:TGMessageActionCopyLink
			destructive:NO];

	if (properties.canBeForwarded)
		[self add:items ids:ids title:TGStr_Conversation_ContextMenuForward() icon:@"forward"
				 action:TGMessageActionForward
			destructive:NO];

	if (properties.canBeSaved) {
		if ([self.mediaKind isEqualToString:@"photo"])
			[self add:items ids:ids title:TGStr_Gallery_SaveImage() icon:@"save"
					 action:TGMessageActionSaveImage
				destructive:NO];
		else if ([self.mediaKind isEqualToString:@"video"])
			[self add:items ids:ids title:TGStr_Gallery_SaveVideo() icon:@"save"
					 action:TGMessageActionSaveVideo
				destructive:NO];
		else if ([self.mediaKind isEqualToString:@"gif"])
			[self add:items ids:ids title:TGStr_Preview_SaveGif() icon:@"save"
					 action:TGMessageActionSaveGif
				destructive:NO];
	}

	if (TGMsgNotificationSoundPath(message) != nil)
		[self add:items ids:ids title:TGStr_Chat_SaveForNotifications() icon:nil
				 action:TGMessageActionSetNotificationSound
			destructive:NO];

	if (properties.canBePinned) {
		if (self.resolvedPinned)
			[self add:items ids:ids title:TGStr_Conversation_Unpin() icon:@"unpin"
					 action:TGMessageActionUnpin
				destructive:NO];
		else
			[self add:items ids:ids title:TGStr_Conversation_Pin() icon:@"pin"
					 action:TGMessageActionPin
				destructive:NO];
	}

	if (self.canTranscribe)
		[self add:items ids:ids
				  title:(self.transcriptShown ? TGStr_Chat_HideTranscript() : TGStr_Chat_Transcribe())
			icon:nil
				 action:TGMessageActionTranscribe
			destructive:NO];

	BOOL canTranslate = TGMessageSheetHasTextToTranslate(message) && ![[TGClient shared] isSecretChat:self.chatId];
	if (canTranslate && [TGPreferences showsTranslateButton])
		[self add:items ids:ids
				  title:(self.translationShown ? TGStr_Chat_HideTranslation() : TGStr_Conversation_ContextMenuTranslate())
			icon:nil
				 action:TGMessageActionTranslate
			destructive:NO];

	if (hasText && ![[TGClient shared] isSecretChat:self.chatId])
		[self add:items ids:ids
				  title:(self.summaryShown ? TGStr_Chat_HideSummary() : TGStr_Chat_Summarize())
			icon:nil
				 action:TGMessageActionSummarize
			destructive:NO];

	BOOL forMe = properties.canBeDeletedOnlyForSelf;
	BOOL forEveryone = properties.canBeDeletedForAllUsers;
	if (forEveryone && !forMe)
		[self add:items ids:ids title:TGStr_Conversation_DeleteMessagesForEveryone() icon:@"delete"
				 action:TGMessageActionDeleteForEveryone
			destructive:YES];
	else if (forMe && !forEveryone)
		[self add:items ids:ids title:TGStr_Conversation_ContextMenuDelete() icon:@"delete"
				 action:TGMessageActionDeleteForMe
			destructive:YES];
	else if (forMe && forEveryone)
		[self add:items ids:ids title:TGStr_Common_Delete() icon:@"delete"
				 action:TGMessageActionDeleteRow
			destructive:YES];

	self.canGetViewers = properties.canGetViewers;
	self.canGetReadDate = properties.canGetReadDate;
	if (self.canGetViewers || self.canGetReadDate)
		[self add:items ids:ids
				  title:(self.viewerCount > 0
								? TGStr_Conversation_ContextMenuSeen(self.viewerCount)
								: TGStr_Chat_SeenBy())
				   icon:nil
				 action:TGMessageActionSeenBy
			destructive:NO];

	if (properties.canGetAuthor)
		[self add:items ids:ids title:TGStr_Chat_ViewAuthor() icon:nil
				 action:TGMessageActionViewAuthor
			destructive:NO];

	BOOL canSelect = properties.canBeCopied || properties.canBeForwarded || forMe || forEveryone;
	if (self.allowsSelection && canSelect)
		[self add:items ids:ids title:TGStr_Conversation_ContextMenuSelect() icon:nil
				 action:TGMessageActionSelect
			destructive:NO];

	if (properties.canReportChat)
		[self add:items ids:ids title:TGStr_Conversation_ContextMenuReport() icon:nil
				 action:TGMessageActionReport
			destructive:NO];

	if (properties.canSetFactCheck)
		[self add:items ids:ids
				  title:(self.factCheckText.length ? TGStr_Conversation_ContextMenuEditFactCheck() : TGStr_Conversation_ContextMenuAddFactCheck())
			icon:nil
				 action:TGMessageActionFactCheck
			destructive:NO];

	if (properties.canBeApproved)
		[self add:items ids:ids
				  title:TGStr_Chat_PostApproval_Message_ActionApprove()
				   icon:nil
				 action:TGMessageActionApprovePost
			destructive:NO];

	if (properties.canBeDeclined)
		[self add:items ids:ids title:TGStr_Chat_PostApproval_Message_ActionReject() icon:nil
				 action:TGMessageActionDeclinePost
			destructive:YES];

	if (properties.canAddOffer)
		[self add:items ids:ids title:TGStr_Chat_ContextMenu_SuggestedPost_Create() icon:nil
				 action:TGMessageActionSuggestPost
			destructive:NO];
	else if (properties.canEditSuggestedPostInfo) {
		if (properties.canBeEdited || properties.canEditMedia)
			[self add:items ids:ids title:TGStr_Chat_ContextMenu_SuggestedPost_EditMessage() icon:nil
					 action:TGMessageActionSuggestPostEditMessage
				destructive:NO];
		[self add:items ids:ids title:TGStr_Chat_ContextMenu_SuggestedPost_EditTime() icon:nil
				 action:TGMessageActionSuggestPost
			destructive:NO];
		[self add:items ids:ids title:TGStr_Chat_ContextMenu_SuggestedPost_EditPrice() icon:nil
				 action:TGMessageActionSuggestPost
			destructive:NO];
	}

	self.canDeleteForMe = forMe;
	self.canDeleteForEveryone = forEveryone;
}

#pragma mark - choice

- (void)menuChoseIndex:(NSInteger)index {
	[self stopDismissalWatch];

	if (index < 0 || index >= (NSInteger)self.actionIds.count) {
		[self finishWithAction:nil];
		return;
	}

	NSString *action = self.actionIds[index];
	if ([action isEqualToString:TGMessageActionDeleteRow]) {
		[self confirmDeleteForMe:self.canDeleteForMe forEveryone:self.canDeleteForEveryone];
		return;
	}
	if ([action isEqualToString:TGMessageActionDeleteForMe]) {
		[self confirmDeleteForMe:YES forEveryone:NO];
		return;
	}
	if ([action isEqualToString:TGMessageActionDeleteForEveryone]) {
		[self confirmDeleteForMe:NO forEveryone:YES];
		return;
	}
	[self finishWithAction:action];
}

- (void)confirmDeleteForMe:(BOOL)forMe forEveryone:(BOOL)forEveryone {
	UIView *host = self.hostView;
	if (host == nil) {
		[self finishWithAction:nil];
		return;
	}

	NSMutableArray *actions = [[NSMutableArray alloc] init];
	if (forEveryone) {
		TGActionSheetAction *everyone = [[TGActionSheetAction alloc]
			initWithTitle:TGStr_Stickers_Delete_ForEveryone()
				   action:TGMessageActionDeleteForEveryone
					 type:TGActionSheetActionTypeDestructive];
		[actions addObject:everyone];
	}
	if (forMe) {
		NSString *meTitle = forEveryone ? TGStr_ChatList_DeleteForMe()
										: TGStr_Common_Delete();
		TGActionSheetActionType meType =
			forEveryone ? TGActionSheetActionTypeGeneric : TGActionSheetActionTypeDestructive;
		TGActionSheetAction *mine = [[TGActionSheetAction alloc]
			initWithTitle:meTitle
				   action:TGMessageActionDeleteForMe
					 type:meType];
		[actions addObject:mine];
	}

	if (actions.count == 0) {
		[self finishWithAction:nil];
		return;
	}

	self.confirming = YES;
	__weak typeof(self) weakSelf = self;
	self.currentActionSheet = [[TGActionSheet alloc]
		initWithTitle:nil
			  actions:actions
		  actionBlock:^(__unused id target, NSString *action) {
			  __strong typeof(weakSelf) strongSelf = weakSelf;
			  strongSelf.currentActionSheet = nil;
			  strongSelf.confirming = NO;
			  if ([action isEqualToString:TGMessageActionDeleteForEveryone] ||
				  [action isEqualToString:TGMessageActionDeleteForMe])
				  [strongSelf finishWithAction:action];
			  else
				  [strongSelf finishWithAction:nil];
		  }
			   target:self];
	UIView *sheetHost = (host.window != nil ? host.window : host);
	[self.currentActionSheet tg_showFromRect:[sheetHost convertRect:CGRectMake(self.menuPoint.x, self.menuPoint.y, 1, 1) fromView:host] inView:sheetHost];
}

#pragma mark - states

- (void)reportUnavailable {
	TGAlertView *alert = [[TGAlertView alloc]
			initWithTitle:TGStr_Tour_Title1()
				  message:TGStr_Conversation_MessageDoesntExist()
		cancelButtonTitle:nil
			okButtonTitle:TGStr_Common_OK()
		  completionBlock:nil];
	[alert show];
	[self finishWithAction:nil];
}

- (void)finishWithAction:(NSString *)action {
	if (self.finished)
		return;
	self.finished = YES;
	[self stopDismissalWatch];

	void (^block)(NSString *) = self.completion;
	self.completion = nil;
	self.actionIds = nil;
	if (block)
		block(action);
}

- (void)dismiss {
	[TGPopupMenu dismiss];
	if (self.currentActionSheet) {
		NSInteger cancelIndex = self.currentActionSheet.cancelButtonIndex;
		[self.currentActionSheet dismissWithClickedButtonIndex:cancelIndex animated:NO];
		self.currentActionSheet = nil;
	}
	self.confirming = NO;
	self.presenting = NO;
	[self finishWithAction:nil];
}

@end
