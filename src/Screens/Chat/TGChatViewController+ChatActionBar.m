#import "TDError.h"
#import "TGMessageLayoutBuilder.h"
#import "TGNotificationCatalog.h"
#import "TDLib.h"
#import "TGClient+ChatManagement.h"
#import "TGChatViewController.h"
#import "TGChatViewControllerInternal.h"
#import "TGClient.h"
#import "TGClient+ChatState.h"
#import "TGChatService.h"
#import "TGContactsService.h"
#import "TGPrivacyService.h"
#import "TGProfileService.h"
#import "TGClient+SecretChats.h"
#import "TGTheme.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGGroupMembersViewController.h"
#import "TGNewContactViewController.h"
#import "TGActionSheet.h"
#import "TGSnackbar.h"
#import "TGSettingsService.h"
#import "TGFrozenAccountViewController.h"
#import "TGAlertView.h"

static const CGFloat kChatActionBarHeight = 40.0f;

@implementation TGChatViewController (ChatActionBar)

#pragma mark - chat action bar (stranger strip)

- (void)loadChatActionBar {
	if (!self.chatId || self.chatId == [TGSettingsService savedMessagesChatId])
		return;
	__weak typeof(self) weakSelf = self;
	[TGChatService chatWithChatId:self.chatId completion:^(TDChat *chat, TDError *error) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error != nil) {
			strongSelf.chatActionBarUnavailable = YES;
			[strongSelf setChatActionBarInfo:nil];
			return;
		}
		strongSelf.chatActionBarUnavailable = NO;
		[strongSelf setChatActionBarInfo:chat.actionBar];
	}];
}

- (void)chatActionBarChanged:(TGChatActionBarDidChangePayload *)payload {
	if (payload.chatId != self.chatId)
		return;
	self.chatActionBarUnavailable = NO;
	[self setChatActionBarInfo:payload.actionBar];
}

- (void)setChatActionBarInfo:(TDChatActionBar *)info {
	if ((self.chatActionBar == info) || [self.chatActionBar isEqual:info])
		return;
	self.chatActionBar = info;
	[self rebuildChatActionBar];
}

- (void)rebuildChatActionBar {
	TDChatActionBar *bar = self.chatActionBar;
	if (self.chatActionBarUnavailable || !bar) {
		[self setActionBarShown:NO];
		return;
	}

	NSMutableArray *specs = [NSMutableArray array];
	if ([bar isKindOfClass:TDChatActionBarReportSpam.class]) {
		[specs addObject:@{@"title" : TGStr_Conversation_ReportSpam(), @"destructive" : @YES, @"action" : @"reportSpam"}];
	} else if ([bar isKindOfClass:TDChatActionBarInviteMembers.class]) {
		[specs addObject:@{@"title" : TGStr_Conversation_AddMembers(), @"destructive" : @NO, @"action" : @"addMembers"}];
	} else if ([bar isKindOfClass:TDChatActionBarReportAddBlock.class]) {
		[specs addObject:@{@"title" : TGStr_Conversation_BlockUser(), @"destructive" : @YES, @"action" : @"block"}];
		[specs addObject:@{@"title" : TGStr_Conversation_AddContact(), @"destructive" : @NO, @"action" : @"addContact"}];
	} else if ([bar isKindOfClass:TDChatActionBarAddContact.class]) {
		[specs addObject:@{@"title" : TGStr_Conversation_AddContact(), @"destructive" : @NO, @"action" : @"addContact"}];
	} else if ([bar isKindOfClass:TDChatActionBarSharePhoneNumber.class]) {
		[specs addObject:@{@"title" : TGStr_Conversation_ShareMyPhoneNumber(), @"destructive" : @NO, @"action" : @"sharePhone"}];
	} else if ([bar isKindOfClass:TDChatActionBarJoinRequest.class]) {
		NSString *pendingTitle = ((TDChatActionBarJoinRequest *)bar).title;
		NSString *pendingText = TGStr_Chat_JoinRequestPendingFormat(pendingTitle);
		[specs addObject:@{@"title" : pendingText, @"destructive" : @NO}];
	} else {
		[self setActionBarShown:NO];
		return;
	}

	[self buildActionBarViewWithSpecs:specs];
	[self setActionBarShown:YES];
}

- (void)buildActionBarViewWithSpecs:(NSArray *)specs {
	static const NSInteger kActionBarCloseTag = 8999;
	static const NSInteger kActionBarButtonBase = 9100;
	static const CGFloat kActionBarCloseWidth = 36.0f;

	if (!self.actionBarView) {
		CGRect b = self.view.bounds;
		self.actionBarView = [[UIView alloc] initWithFrame:
				CGRectMake(0, CGRectGetMinY(self.inputBar.frame) - kChatActionBarHeight,
					b.size.width, kChatActionBarHeight)];
		self.actionBarView.backgroundColor = [[TGTheme shared] inputBarColour];
		self.actionBarView.autoresizingMask = UIViewAutoresizingFlexibleWidth |
			UIViewAutoresizingFlexibleTopMargin;
		self.actionBarView.clipsToBounds = YES;

		UIView *hair = [[UIView alloc] initWithFrame:
				CGRectMake(0, 0, b.size.width, kMessageLayoutRetinaPixel)];
		hair.backgroundColor = [[TGTheme shared] separatorColour];
		hair.autoresizingMask = UIViewAutoresizingFlexibleWidth;
		hair.userInteractionEnabled = NO;
		[self.actionBarView addSubview:hair];

		UIButton *close = [UIButton buttonWithType:UIButtonTypeCustom];
		close.tag = kActionBarCloseTag;
		close.titleLabel.font = [UIFont systemFontOfSize:20];
		[close setTitle:@"×" forState:UIControlStateNormal];
		[close setTitleColor:[[TGTheme shared] secondaryTextColour]
					forState:UIControlStateNormal];
		[close addTarget:self action:@selector(actionBarCloseTapped)
			forControlEvents:UIControlEventTouchUpInside];
		close.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin;
		[self.actionBarView addSubview:close];

		[self.view insertSubview:self.actionBarView belowSubview:self.inputBar];
	}

	CGFloat width = self.actionBarView.bounds.size.width;
	for (UIView *sub in [self.actionBarView.subviews copy])
		if (sub.tag >= kActionBarButtonBase)
			[sub removeFromSuperview];

	UIView *close = [self.actionBarView viewWithTag:kActionBarCloseTag];
	close.frame = CGRectMake(width - kActionBarCloseWidth, 0,
		kActionBarCloseWidth, kChatActionBarHeight);

	NSInteger count = (NSInteger)specs.count;
	if (!count) {
		self.actionBarActions = nil;
		return;
	}

	NSMutableArray *actions = [NSMutableArray array];
	CGFloat available = width - kActionBarCloseWidth;
	CGFloat buttonWidth = floor(available / count);
	UIColor *destructiveColour = [UIColor colorWithRed:0.85f green:0.16f blue:0.14f alpha:1.0f];
	for (NSInteger i = 0; i < count; i++) {
		NSDictionary *spec = specs[i];
		[actions addObject:spec[@"action"] ?: NSNull.null];

		UIButton *button = [UIButton buttonWithType:UIButtonTypeCustom];
		button.tag = kActionBarButtonBase + i;
		button.enabled = [spec[@"action"] isKindOfClass:NSString.class];
		button.frame = CGRectMake(i * buttonWidth, 0, buttonWidth, kChatActionBarHeight);
		button.titleLabel.font = [UIFont systemFontOfSize:15];
		BOOL destructive = [spec[@"destructive"] boolValue];
		UIColor *colour = destructive ? destructiveColour : [[TGTheme shared] accentColour];
		[button setTitleColor:colour forState:UIControlStateNormal];
		[button setTitleColor:[colour colorWithAlphaComponent:0.4f]
					 forState:UIControlStateHighlighted];
		[button setTitle:spec[@"title"] forState:UIControlStateNormal];
		[button addTarget:self action:@selector(actionBarButtonTapped:)
			forControlEvents:UIControlEventTouchUpInside];
		[self.actionBarView addSubview:button];

		if (i > 0) {
			UIView *divider = [[UIView alloc] initWithFrame:
					CGRectMake(i * buttonWidth, 9, kMessageLayoutRetinaPixel, kChatActionBarHeight - 18)];
			divider.tag = kActionBarButtonBase + 50 + i;
			divider.backgroundColor = [[TGTheme shared] separatorColour];
			divider.userInteractionEnabled = NO;
			[self.actionBarView addSubview:divider];
		}
	}
	self.actionBarActions = actions;
}

- (void)setActionBarShown:(BOOL)shown {
	if (!self.actionBarView && !shown)
		return;

	BOOL onScreen = self.actionBarView && !self.actionBarView.hidden &&
		self.actionBarView.alpha > 0.01f;
	if (onScreen == shown)
		return;

	UIEdgeInsets insets = self.table.contentInset;
	insets.bottom += shown ? kChatActionBarHeight : -self.actionBarInset;
	self.actionBarInset = shown ? kChatActionBarHeight : 0.0f;
	self.table.contentInset = insets;
	self.table.scrollIndicatorInsets = insets;

	if (shown) {
		self.actionBarView.frame = CGRectMake(0,
			CGRectGetMinY(self.inputBar.frame) - kChatActionBarHeight,
			self.view.bounds.size.width, kChatActionBarHeight);
		self.actionBarView.alpha = 0.0f;
		self.actionBarView.hidden = NO;
	}
	[self layoutFloatingButtons];
	if (self.composeBannerInset > 0.0f)
		[self repositionComposeBanner];

	[UIView animateWithDuration:0.2 delay:0.0
		options:UIViewAnimationOptionBeginFromCurrentState
		animations:^{ self.actionBarView.alpha = shown ? 1.0f : 0.0f; }
		completion:^(BOOL finished) {
			if (finished && self.actionBarView.alpha < 0.01f)
				self.actionBarView.hidden = YES;
		}];
}

- (void)repositionComposeBanner {
	if (!self.composeBanner || self.composeBanner.hidden)
		return;
	self.composeBanner.frame = CGRectMake(0,
		CGRectGetMinY(self.inputBar.frame) - self.actionBarInset - kComposeBannerHeight,
		self.view.bounds.size.width, kComposeBannerHeight);
}

- (void)actionBarButtonTapped:(UIButton *)sender {
	NSInteger index = sender.tag - 9100;
	if (index < 0 || index >= (NSInteger)self.actionBarActions.count)
		return;
	id entry = self.actionBarActions[index];
	if (![entry isKindOfClass:NSString.class])
		return;
	NSString *action = entry;
	if ([action isEqualToString:@"reportSpam"]) {
		[self actionBarReportSpam];
	} else if ([action isEqualToString:@"addMembers"]) {
		[self actionBarAddMembers];
	} else if ([action isEqualToString:@"block"]) {
		[self actionBarBlockUser];
	} else if ([action isEqualToString:@"addContact"]) {
		[self actionBarAddContact];
	} else if ([action isEqualToString:@"sharePhone"]) {
		[self actionBarSharePhoneNumber];
	}
}

- (void)actionBarCloseTapped {
	int64_t chatId = self.chatId;
	TDChatActionBar *dismissed = self.chatActionBar;
	[self setChatActionBarInfo:nil];
	__weak typeof(self) weakSelf = self;
	[TGChatService removeChatActionBarWithChatId:chatId completion:^(TDOk *result, TDError *error) {
		BOOL ok = !error;
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf || ok)
			return;
		[strongSelf setChatActionBarInfo:dismissed];
		[TGSnackbar showInView:strongSelf.view
						  text:TGStr_Toast_CouldNotOpenLink()
					   seconds:2
					  onCommit:nil];
	}];
}

- (void)actionBarReportSpam {
	NSString *reportMessage = self.group
		? TGStr_Conversation_ReportSpamGroupConfirmation()
		: TGStr_Conversation_ReportSpamConfirmation();
	TGAlertView *confirmAlloc = [TGAlertView alloc];
	UIAlertView *confirm = [confirmAlloc initWithTitle:TGStr_Conversation_ReportSpam()
											   message:reportMessage
											  delegate:self
									 cancelButtonTitle:TGStr_Common_Cancel()
									 otherButtonTitles:TGStr_ReportPeer_Report(), nil];
	confirm.tag = kActionBarReportAlertTag;
	[confirm show];
}

- (void)performActionBarReportSpam {
	[self setChatActionBarInfo:nil];
	[self reportMessages:@[] optionId:[NSData data] text:@""];
}

- (void)actionBarAddMembers {
	if (self.navigationController) {
		TGGroupMembersViewController *members =
			[[TGGroupMembersViewController alloc] init];
		members.chatId = self.chatId;
		members.initialMode = 0;
		__weak typeof(self) weakSelf = self;
		members.onChatUpgraded = ^(int64_t newChatId) {
			TGChatViewController *strongSelf = weakSelf;
			if (!strongSelf)
				return;
			if (strongSelf.selecting)
				[strongSelf endSelection];
			[strongSelf reloadForChatIdentityChangedTo:newChatId];
		};
		[self.navigationController pushViewController:members animated:YES];
	}
}

- (void)actionBarBlockUser {
	TGActionSheet *sheetAlloc = [TGActionSheet alloc];
	UIActionSheet *sheet = [sheetAlloc initWithTitle:
			TGStr_UserInfo_BlockConfirmation(self.chatTitle ?: TGStr_GroupMembers_FallbackName())
											delegate:self
								   cancelButtonTitle:nil
							  destructiveButtonTitle:nil
								   otherButtonTitles:TGStr_Conversation_Moderate_Report(), TGStr_BlockedUsers_BlockTitle(), nil];
	sheet.cancelButtonIndex = [sheet addButtonWithTitle:TGStr_Common_Cancel()];
	sheet.tag = kActionBarBlockSheetTag;
	[sheet tg_showFromRect:self.actionBarView.bounds inView:self.actionBarView];
}

- (int64_t)resolvedActionBarUserId {
	return [TGContactsService isSecretChat:self.chatId]
		? [TGChatService secretChatUserIdForChat:self.chatId]
		: self.chatId;
}

- (void)runActionBarBlockOption:(NSString *)title {
	if (![title length])
		return;
	BOOL block = [title isEqualToString:TGStr_BlockedUsers_BlockTitle()];
	BOOL report = [title isEqualToString:TGStr_Conversation_Moderate_Report()];
	int64_t userId = [self resolvedActionBarUserId];
	__weak typeof(self) weakSelf = self;
	[self setChatActionBarInfo:nil];
	if (block && userId) {
		[TGPrivacyService setUser:userId blocked:YES completion:^(TDError *error) {
			if (!error)
				return;
			TGChatViewController *strongSelf = weakSelf;
			if (!strongSelf)
				return;
			[TGSnackbar showInView:strongSelf.view
							   text:TGStr_Toast_CouldNotBlockUser()
							seconds:3
						   onCommit:nil];
		}];
	}
	[self recomputeComposerState];
	if (report)
		[self reportMessages:@[] optionId:[NSData data] text:@""];
}

- (void)actionBarAddContact {
	int64_t userId = [self resolvedActionBarUserId];
	__weak typeof(self) weakSelf = self;
	[TGContactsService userWithUserId:userId completion:^(TDUser *user, TDError *error) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf || error)
			return;
		NSString *firstName = user.firstName;
		NSString *lastName = user.lastName;
		TGNewContactViewController *form = [[TGNewContactViewController alloc] init];
		form.peerUserId = userId;
		form.prefillFirstName = firstName;
		form.prefillLastName = lastName;
		form.offersShareException = YES;
		__weak typeof(strongSelf) weakInnerSelf = strongSelf;
		form.onDone = ^(BOOL saved, int64_t resolvedUserId) {
			(void)resolvedUserId;
			TGChatViewController *innerSelf = weakInnerSelf;
			if (!innerSelf)
				return;
			if (saved) {
				[innerSelf setChatActionBarInfo:nil];
				return;
			}
			[TGSnackbar showInView:innerSelf.view
							   text:TGStr_Toast_CouldNotSaveContact()
							seconds:2
						   onCommit:nil];
		};
		[strongSelf.navigationController pushViewController:form animated:YES];
	}];
}

- (void)actionBarSharePhoneNumber {
	NSString *shareMessage = TGStr_Conversation_ShareMyPhoneNumberConfirmation(self.chatTitle ?: @"this user");
	TGAlertView *confirmAlloc = [TGAlertView alloc];
	UIAlertView *confirm = [confirmAlloc initWithTitle:TGStr_Conversation_ShareMyPhoneNumber()
											   message:shareMessage
											  delegate:self
									 cancelButtonTitle:TGStr_Common_Cancel()
									 otherButtonTitles:TGStr_Share_Title(), nil];
	confirm.tag = kActionBarSharePhoneAlertTag;
	[confirm show];
}

- (void)performActionBarSharePhoneNumber {
	int64_t userId = [self resolvedActionBarUserId];
	__weak typeof(self) weakSelf = self;
	[TGContactsService sharePhoneNumberWithUser:userId completion:^(TDError *error) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error != nil) {
			[TGSnackbar showInView:strongSelf.view
							   text:TGStr_Login_UnknownError()
							seconds:3
						   onCommit:nil];
			return;
		}
		[strongSelf setChatActionBarInfo:nil];
	}];
}

#pragma mark - channel action bar (posting blocked)

- (BOOL)postingBlocked {
	return self.composerState != nil && !self.composerState.canPost;
}

- (BOOL)blockSendForSlowMode {
	if (!self.composerState.slowModeBlocked)
		return NO;
	NSInteger seconds = MAX(self.composerState.slowModeSecondsRemaining, (NSInteger)1);
	[TGSnackbar showInView:self.view
					   text:TGStr_Toast_SlowModeWaitFormat(TGStr_MessageTimer_Seconds(seconds))
					seconds:3
				   onCommit:nil];
	return YES;
}

- (void)recomputeComposerState {
	__weak typeof(self) weakSelf = self;
	[TGChatService canSendInChat:self.chatId
							   topic:self.threadId
						  completion:^(BOOL canSend, BOOL isChannel, TDChatPermissions *permissions, NSInteger slowModeSecondsRemaining, BOOL isMember, BOOL topicClosed, TDError *error) {
							  TGChatViewController *strongSelf = weakSelf;
							  if (!strongSelf)
								  return;

							  BOOL wasBlocked = strongSelf.postingBlocked;
							  BOOL accountFrozen = [TGSettingsService isFrozen];
							  strongSelf.composerState = [TGChatComposerState stateWithCanSend:(canSend && !error && !accountFrozen)
																					 isChannel:isChannel
																				   permissions:permissions
																	  slowModeSecondsRemaining:slowModeSecondsRemaining
																					  isMember:isMember
																				   topicClosed:topicClosed];

							  strongSelf.sendButton.enabled = !strongSelf.composerState.slowModeBlocked;

							  if (strongSelf.composerState.slowModeBlocked && !strongSelf.slowModeRefreshScheduled) {
								  strongSelf.slowModeRefreshScheduled = YES;
								  NSInteger waitSeconds = strongSelf.composerState.slowModeSecondsRemaining;
								  dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(waitSeconds * NSEC_PER_SEC)),
									  dispatch_get_main_queue(), ^{
										  TGChatViewController *delayedSelf = weakSelf;
										  if (!delayedSelf)
											  return;
										  delayedSelf.slowModeRefreshScheduled = NO;
										  [delayedSelf recomputeComposerState];
									  });
							  }

							  if (strongSelf.postingBlocked == wasBlocked)
								  return;

							  if (strongSelf.postingBlocked) {
								  strongSelf.inputBar.hidden = YES;
								  [strongSelf.input resignFirstResponder];
								  [strongSelf buildChannelActionBar];
							  } else {
								  strongSelf.inputBar.hidden = NO;
								  strongSelf.secretChatBlockedStatusText = nil;
								  [strongSelf removeChannelActionBar];
							  }
						  }];
}

- (void)applyPostingRights {
	[self recomputeComposerState];
}

- (void)composerPermissionsChanged:(TGChatPermissionsDidChangePayload *)payload {
	if (payload.chatId && payload.chatId.longLongValue != self.chatId)
		return;
	[self recomputeComposerState];
}

- (void)frozenAccountStateChanged {
	[self recomputeComposerState];
}

- (void)chatMemberChanged:(TGChatMemberDidChangePayload *)payload {
	if (payload.chatId != self.chatId)
		return;
	int64_t affectedUserId = payload.userId;
	int64_t myId = [[TGSettingsService me][@"id"] longLongValue];
	if (!affectedUserId || !myId || affectedUserId != myId)
		return;
	[self recomputeComposerState];
}

- (void)secretChatStateNotificationReceived:(TGSecretChatStateDidChangePayload *)payload {
	if (![TGContactsService isSecretChat:self.chatId] ||
		payload.secretChatId != [TGContactsService secretChatIdForChat:self.chatId])
		return;
	[self recomputeComposerState];
}

- (void)removeChannelActionBar {
	[self.channelActionBarView removeFromSuperview];
	self.channelActionBarView = nil;
	self.channelActionButton = nil;
}

- (void)buildChannelActionBar {
	if (self.channelActionBarView)
		return;
	CGRect b = self.view.bounds;
	UIView *bar = [[UIView alloc] initWithFrame:
			CGRectMake(0, b.size.height - kInputHeight, b.size.width, kInputHeight)];
	bar.backgroundColor = [[TGTheme shared] inputBarColour];
	bar.autoresizingMask = UIViewAutoresizingFlexibleWidth |
		UIViewAutoresizingFlexibleTopMargin;
	bar.clipsToBounds = NO;

	UIImage *strip = [UIImage imageNamed:@"ConversationInputPanel_Background"];
	if (strip) {
		UIImageView *stripView = [[UIImageView alloc] initWithFrame:
				CGRectMake(0, 0, b.size.width, kInputHeight)];
		stripView.image = [strip stretchableImageWithLeftCapWidth:0 topCapHeight:0];
		stripView.autoresizingMask = UIViewAutoresizingFlexibleWidth |
			UIViewAutoresizingFlexibleHeight;
		stripView.userInteractionEnabled = NO;
		[bar addSubview:stripView];
	}

	UIImage *shadow = [UIImage imageNamed:@"ChatInputContainer_Shadow"];
	if (shadow) {
		UIImageView *shadowView = [[UIImageView alloc] initWithFrame:
				CGRectMake(0, -shadow.size.height, b.size.width, shadow.size.height)];
		shadowView.image = [shadow stretchableImageWithLeftCapWidth:0 topCapHeight:0];
		shadowView.autoresizingMask = UIViewAutoresizingFlexibleWidth |
			UIViewAutoresizingFlexibleBottomMargin;
		shadowView.userInteractionEnabled = NO;
		[bar addSubview:shadowView];
	} else {
		UIView *hair = [[UIView alloc] initWithFrame:CGRectMake(0, 0, b.size.width, 1)];
		hair.backgroundColor = [[TGTheme shared] separatorColour];
		hair.autoresizingMask = UIViewAutoresizingFlexibleWidth;
		hair.userInteractionEnabled = NO;
		[bar addSubview:hair];
	}

	UIButton *action = [UIButton buttonWithType:UIButtonTypeCustom];
	action.frame = CGRectMake(0, 0, b.size.width, kInputHeight);
	action.autoresizingMask = UIViewAutoresizingFlexibleWidth |
		UIViewAutoresizingFlexibleHeight;
	action.backgroundColor = [UIColor clearColor];
	action.titleLabel.font = [UIFont systemFontOfSize:17];
	BOOL frozenAccount = [TGSettingsService isFrozen];
	BOOL topicClosed = self.composerState.topicClosed;
	BOOL secretChatBlocked = [TGContactsService isSecretChat:self.chatId];
	BOOL blockedPrivateChat = !self.group && !secretChatBlocked;
	BOOL notMember = !self.composerState.isMember;
	if (!frozenAccount && (topicClosed || secretChatBlocked)) {
		[action setTitleColor:[[TGTheme shared] secondaryTextColour]
					 forState:UIControlStateNormal];
		action.userInteractionEnabled = NO;
	} else {
		UIColor *accent = frozenAccount ? [UIColor redColor] : [[TGTheme shared] accentColour];
		[action setTitleColor:accent forState:UIControlStateNormal];
		[action setTitleColor:[accent colorWithAlphaComponent:0.4f]
					 forState:UIControlStateHighlighted];
		SEL actionSelector = frozenAccount
			? @selector(openFrozenAccountDetails:)
			: (notMember
				? @selector(joinFromChat:)
				: (blockedPrivateChat ? @selector(unblockFromChat:) : @selector(muteFromChat:)));
		[action addTarget:self
					action:actionSelector
			forControlEvents:UIControlEventTouchUpInside];
	}
	[bar addSubview:action];

	self.channelActionButton = action;
	self.channelActionBarView = bar;
	if (frozenAccount) {
		[self.channelActionButton setTitle:TGStr_Chat_PanelFrozenAccount_Title()
								  forState:UIControlStateNormal];
	} else if (topicClosed) {
		[self.channelActionButton setTitle:TGStr_Chat_ThisTopicIsClosed()
								  forState:UIControlStateNormal];
	} else if (secretChatBlocked) {
		NSString *cachedStatus = self.secretChatBlockedStatusText;
		[self.channelActionButton
			setTitle:(cachedStatus.length ? cachedStatus : TGStr_SecretChat_CannotSendYet())
			forState:UIControlStateNormal];
		if (!cachedStatus.length)
			[self refreshSecretChatBlockedStatusText];
	} else if (notMember) {
		[self.channelActionButton setTitle:TGStr_Channel_JoinChannel()
								  forState:UIControlStateNormal];
	} else if (blockedPrivateChat) {
		[self.channelActionButton setTitle:TGStr_Conversation_UnblockUser()
								  forState:UIControlStateNormal];
	} else {
		self.channelMuted = [TGProfileService isChatMuted:self.chatId];
		[self updateChannelActionTitle];
	}

	[self.view addSubview:bar];
}

- (void)openFrozenAccountDetails:(UIButton *)button {
	(void)button;
	TGFrozenAccountViewController *screen = [[TGFrozenAccountViewController alloc] init];
	UINavigationController *nav = [[UINavigationController alloc]
		initWithRootViewController:screen];
	[[TGTheme shared] styleNavigationBar:nav.navigationBar];
	[self presentViewController:nav animated:YES completion:nil];
}

- (void)joinFromChat:(UIButton *)button {
	if (!button.userInteractionEnabled)
		return;
	button.userInteractionEnabled = NO;
	__weak typeof(self) weakSelf = self;
	[TGProfileService setChat:self.chatId joined:YES completion:^(TDError *error) {
		if (!error)
			return;
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		button.userInteractionEnabled = YES;
		[TGSnackbar showInView:strongSelf.view
						   text:TGStr_Login_UnknownError()
						seconds:3
					   onCommit:nil];
	}];
	[self recomputeComposerState];
}

- (void)unblockFromChat:(UIButton *)button {
	if (!button.userInteractionEnabled)
		return;
	button.userInteractionEnabled = NO;
	int64_t userId = self.chatId;
	__weak typeof(self) weakSelf = self;
	[TGPrivacyService setUser:userId blocked:NO completion:^(TDError *error) {
		if (!error)
			return;
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		button.userInteractionEnabled = YES;
		[TGSnackbar showInView:strongSelf.view
						   text:TGStr_Toast_CouldNotUnblockUser()
						seconds:3
					   onCommit:nil];
	}];
	[self recomputeComposerState];
}

- (void)refreshSecretChatBlockedStatusText {
	int64_t chatId = self.chatId;
	__weak typeof(self) weakSelf = self;
	[TGChatService secretChatStatusForChat:chatId completion:^(NSString *status, TDError *error) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf || strongSelf.chatId != chatId || error != nil || !status.length)
			return;
		strongSelf.secretChatBlockedStatusText = status;
		if (strongSelf.postingBlocked && [TGContactsService isSecretChat:chatId])
			[strongSelf.channelActionButton setTitle:status forState:UIControlStateNormal];
	}];
}

- (void)updateChannelActionTitle {
	[self.channelActionButton setTitle:(self.channelMuted ? TGStr_Conversation_Unmute() : TGStr_Call_Mute())
							  forState:UIControlStateNormal];
}

- (void)chatMuteStateChanged:(TGChatNotificationSettingsDidChangePayload *)payload {
	if (payload.chatId != self.chatId)
		return;
	[self layoutTitleView];
	if (!self.channelActionButton || !self.postingBlocked)
		return;

	BOOL frozenAccount = [TGSettingsService isFrozen];
	BOOL topicClosed = self.composerState.topicClosed;
	BOOL secretChatBlocked = [TGContactsService isSecretChat:self.chatId];
	BOOL blockedPrivateChat = !self.group && !secretChatBlocked;
	BOOL notMember = !self.composerState.isMember;
	if (frozenAccount || topicClosed || secretChatBlocked || notMember || blockedPrivateChat)
		return;

	self.channelMuted = [TGProfileService isChatMuted:self.chatId];
	[self updateChannelActionTitle];
}

@end
