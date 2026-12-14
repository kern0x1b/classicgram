#import "TGChatViewController.h"
#import "TGDurationText.h"
#import "TGChatViewControllerInternal.h"
#import "TGClient.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGEmoji.h"
#import "TGActionSheet.h"
#import "TGPopupMenu.h"
#import "TGReactionPickerView.h"
#import "TGRichText.h"
#import "TGClient+Contacts.h"
#import "TDUser.h"
#import "TGClient+Messages.h"
#import "TGContactsService.h"
#import "TGCallViewController.h"
#import "TGNewContactViewController.h"
#import "TGSearchViewController.h"
#import "TGSnackbar.h"
#import "TDLib.h"
#import "TGFriendlyError.h"
#import "TGMessageService.h"
#import "TGLazyFramework.h"
#import "TGSettingsService.h"

@implementation TGChatViewController (MessageActions)

#pragma mark - message actions

- (void)messageHeld:(UILongPressGestureRecognizer *)hold {
	if (hold.state != UIGestureRecognizerStateBegan)
		return;

	CGPoint point = [hold locationInView:self.table];
	for (UIView *view = [self.table hitTest:point withEvent:nil]; view; view = view.superview)
		if ([view isKindOfClass:TGReactionChipsView.class])
			return;

	NSIndexPath *path = [self.table indexPathForRowAtPoint:point];
	if (!path)
		return;

	[self anchorSheetToRow:path.row];
	[self.table deselectRowAtIndexPath:path animated:NO];

	UITableViewCell *cell = [self.table cellForRowAtIndexPath:path];
	TGEmojiLabel *body = [self richBodyLabelForCell:cell];
	if (body && !self.selecting) {
		CGPoint inBody = [hold locationInView:body];
		NSString *held = nil;
		TGRichTextLayout *layout = body.richLayout;
		if (layout && !body.hidden) {
			NSDictionary *link = [layout linkAtPoint:inBody
											  inRect:body.bounds];
			if ([self presentEntityMenuForLink:link inRow:path.row atTablePoint:point])
				return;
			NSString *kind = link[TGRichLinkKindKey];
			if ([kind isEqualToString:@"bankcard"]) {
				NSString *cardNumber = link[TGRichLinkValueKey];
				if (cardNumber.length) {
					[self followBankCardNumber:cardNumber];
					return;
				}
			} else if ([kind isEqualToString:@"url"]) {
				held = link[TGRichLinkValueKey];
			}
		} else {
			held = [self urlInLabel:body atPoint:inBody];
		}
		if (held.length) {
			[self showHeldLinkSheetFor:held];
			return;
		}
	}

	[self showActionsForRow:path.row];
}

#pragma mark - entity long-press menus

- (BOOL)presentEntityMenuForLink:(NSDictionary *)link
						   inRow:(NSInteger)row
					atTablePoint:(CGPoint)tablePoint {
	NSString *kind = link[TGRichLinkKindKey];
	NSString *value = link[TGRichLinkValueKey];
	if (![kind isKindOfClass:NSString.class] || ![value isKindOfClass:NSString.class])
		return NO;

	CGPoint where = [self.table convertPoint:tablePoint toView:self.view];

	if ([kind isEqualToString:@"hashtag"]) {
		[self showHashtagMenuFor:value atPoint:where];
		return YES;
	}
	if ([kind isEqualToString:@"mention"]) {
		[self showMentionMenuFor:value atPoint:where];
		return YES;
	}
	if ([kind isEqualToString:@"phone"]) {
		[self showPhoneMenuFor:value atPoint:where];
		return YES;
	}
	if ([kind isEqualToString:@"date"]) {
		[self showDateMenuFor:link atPoint:where];
		return YES;
	}
	if ([kind isEqualToString:@"timestamp"]) {
		[self showTimecodeMenuFor:value atPoint:where];
		return YES;
	}
	return NO;
}

- (void)showHashtagMenuFor:(NSString *)hashtag atPoint:(CGPoint)where {
	NSArray *items = @[
		@{@"title" : TGStr_Chat_Context_Hashtag_Search()},
		@{@"title" : TGStr_HashtagSearch_AllChats()},
		@{@"title" : TGStr_Chat_Context_Hashtag_Copy()},
	];
	__weak typeof(self) weakSelf = self;
	[TGPopupMenu showItems:items atPoint:where inView:self.view
				  onChoice:^(NSInteger index, __unused NSString *title) {
					  TGChatViewController *strongSelf = weakSelf;
					  if (!strongSelf)
						  return;
					  if (index == 0)
						  [strongSelf searchChatForTag:hashtag];
					  else if (index == 1)
						  [strongSelf searchEverywhereForTag:hashtag];
					  else if (index == 2)
						  [UIPasteboard generalPasteboard].string = hashtag;
				  }];
}

- (void)searchEverywhereForTag:(NSString *)hashtag {
	if (!hashtag.length)
		return;
	TGSearchViewController *search = [[TGSearchViewController alloc] init];
	search.presetQuery = hashtag;
	[self.navigationController pushViewController:search animated:YES];
}

- (void)showMentionMenuFor:(NSString *)mention atPoint:(CGPoint)where {
	NSString *username = mention.length > 1 ? [mention substringFromIndex:1] : mention;
	NSArray *items = @[
		@{@"title" : TGStr_Chat_Context_Username_SendMessage()},
		@{@"title" : TGStr_Conversation_LinkDialogCopy()},
		@{@"title" : TGStr_Conversation_OpenProfile()},
	];
	__weak typeof(self) weakSelf = self;
	[TGPopupMenu showItems:items atPoint:where inView:self.view
				  onChoice:^(NSInteger index, __unused NSString *title) {
					  TGChatViewController *strongSelf = weakSelf;
					  if (!strongSelf)
						  return;
					  if (index == 0) {
						  [strongSelf followTextTarget:@{@"mention" : username} anchorRect:strongSelf.sheetAnchorRect anchorView:strongSelf.view];
					  } else if (index == 1) {
						  [UIPasteboard generalPasteboard].string = mention;
					  } else if (index == 2) {
						  [TGContactsService userIdForUsername:username completion:^(int64_t userId, TDError *error) {
							  TGChatViewController *innerSelf = weakSelf;
							  if (!innerSelf)
								  return;
							  if (userId > 0) {
								  [innerSelf openProfileForUserId:userId];
							  } else {
								  [innerSelf showAlertTitle:@"" message:TGStr_Resolve_ErrorNotFound()];
							  }
						  }];
					  }
				  }];
}

- (void)showPhoneMenuFor:(NSString *)number atPoint:(CGPoint)where {
	[self showPhoneMenuFor:number atPoint:where firstName:nil lastName:nil];
}

- (void)showPhoneMenuFor:(NSString *)number atPoint:(CGPoint)where
				firstName:(NSString *)firstName
				 lastName:(NSString *)lastName {
	NSMutableString *digits = [NSMutableString string];
	for (NSInteger i = 0; i < number.length; i++) {
		unichar c = [number characterAtIndex:i];
		if ((c >= '0' && c <= '9') || (c == '+' && digits.length == 0))
			[digits appendFormat:@"%C", c];
	}
	NSArray *items = @[
		@{@"title" : TGStr_Chat_Context_Phone_AddToContacts()},
		@{@"title" : TGStr_Chat_Context_Phone_TelegramVoiceCall()},
		@{@"title" : TGStr_Chat_Context_Phone_TelegramVideoCall()},
		@{@"title" : TGStr_Chat_Context_Phone_CallViaCarrier()},
		@{@"title" : TGStr_Conversation_LinkDialogCopy()},
	];
	__weak typeof(self) weakSelf = self;
	[TGPopupMenu showItems:items atPoint:where inView:self.view
				  onChoice:^(NSInteger index, __unused NSString *title) {
					  TGChatViewController *strongSelf = weakSelf;
					  if (!strongSelf)
						  return;
					  if (index == 0) {
						  [strongSelf presentAddToContactsForPhone:number
														  firstName:firstName
														   lastName:lastName];
					  } else if (index == 1 || index == 2) {
						  BOOL video = (index == 2);
						  [TGContactsService userForPhoneNumber:digits
									   onlyLocal:NO
									  completion:^(TDUser *user, TDError *error) {
										  TGChatViewController *innerSelf = weakSelf;
										  if (!innerSelf)
											  return;
										  int64_t userId = user.identifier;
										  if (!userId) {
											  NSString *absent = TGStr_Chat_Context_Phone_NotOnTelegram();
											  [innerSelf showAlertTitle:@"" message:absent];
											  return;
										  }
										  NSString *first = user.firstName;
										  NSString *last = user.lastName;
										  NSString *raw = [NSString stringWithFormat:@"%@ %@", first, last];
										  NSCharacterSet *blanks = [NSCharacterSet whitespaceCharacterSet];
										  NSString *name = [raw stringByTrimmingCharactersInSet:blanks];
										  [TGCallViewController presentForUserId:userId name:name outgoing:YES video:video];
									  }];
					  } else if (index == 3) {
						  [strongSelf openLink:[@"tel:" stringByAppendingString:digits] anchorRect:CGRectZero anchorView:nil];
					  } else if (index == 4) {
						  [UIPasteboard generalPasteboard].string = number;
					  }
				  }];
}

- (void)presentAddToContactsForPhone:(NSString *)number {
	[self presentAddToContactsForPhone:number firstName:nil lastName:nil];
}

- (void)presentAddToContactsForPhone:(NSString *)number
							firstName:(NSString *)firstName
							 lastName:(NSString *)lastName {
	TGNewContactViewController *form = [[TGNewContactViewController alloc] init];
	form.prefillPhone = number;
	form.prefillFirstName = firstName;
	form.prefillLastName = lastName;
	form.offersShareException = YES;
	__weak typeof(self) weakSelf = self;
	form.onDone = ^(BOOL saved, int64_t resolvedUserId) {
		(void)resolvedUserId;
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[TGSnackbar showInView:strongSelf.view
						   text:(saved
							   ? TGStr_Toast_ContactAdded()
							   : TGStr_Toast_CouldNotSaveContact())
						seconds:2
					   onCommit:nil];
	};
	[self.navigationController pushViewController:form animated:YES];
}

static NSString *TGFormattedTimecode(NSTimeInterval seconds) {
	NSInteger total = (NSInteger)llround(seconds);
	if (total < 0)
		total = 0;
	return TGDurationText(total);
}

- (void)showTimecodeMenuFor:(NSString *)secondsText atPoint:(CGPoint)where {
	NSString *display = TGFormattedTimecode([secondsText doubleValue]);
	NSArray *items = @[ @{@"title" : TGStr_Conversation_LinkDialogCopy()} ];
	[TGPopupMenu showItems:items atPoint:where inView:self.view
				  onChoice:^(NSInteger index, __unused NSString *title) {
					  if (index == 0)
						  [UIPasteboard generalPasteboard].string = display;
				  }];
}

- (void)showDateMenuFor:(NSDictionary *)link atPoint:(CGPoint)where {
	NSString *unixTimeText = link[TGRichLinkValueKey];
	NSString *displayText = [link[@"text"] isKindOfClass:NSString.class] ? link[@"text"] : unixTimeText;
	NSTimeInterval unixTime = [unixTimeText doubleValue];

	NSArray *items = @[
		@{@"title" : TGStr_Conversation_LinkDialogCopy()},
		@{@"title" : TGStr_Chat_Context_Date_AddToCalendar()},
		@{@"title" : TGStr_Chat_Context_Date_SetReminder()},
	];
	__weak typeof(self) weakSelf = self;
	[TGPopupMenu showItems:items atPoint:where inView:self.view
				  onChoice:^(NSInteger index, __unused NSString *title) {
					  TGChatViewController *strongSelf = weakSelf;
					  if (!strongSelf)
						  return;
					  if (index == 0)
						  [UIPasteboard generalPasteboard].string = displayText;
					  else if (index == 1)
						  [strongSelf addToCalendarAtUnixTime:unixTime];
					  else if (index == 2)
						  [strongSelf setReminderAtUnixTime:unixTime title:displayText];
				  }];
}

- (EKEventStore *)sharedEventStore {
	if (!self.eventStore) {
		Class storeClass = TGFrameworkClass(@"EventKit", @"EKEventStore");
		if (!storeClass)
			return nil;
		self.eventStore = [[storeClass alloc] init];
	}
	return self.eventStore;
}

- (void)addToCalendarAtUnixTime:(NSTimeInterval)unixTime {
	EKEventStore *store = [self sharedEventStore];
	if (!store)
		return;
	__weak typeof(self) weakSelf = self;
	void (^presentEditor)(void) = ^{
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		Class eventClass = TGFrameworkClass(@"EventKit", @"EKEvent");
		Class editorClass = TGFrameworkClass(@"EventKitUI", @"EKEventEditViewController");
		if (!eventClass || !editorClass)
			return;
		EKEvent *event = [eventClass eventWithEventStore:strongSelf.eventStore];
		event.startDate = [NSDate dateWithTimeIntervalSince1970:unixTime];
		event.endDate = [NSDate dateWithTimeIntervalSince1970:unixTime + 3600];

		EKEventEditViewController *editor = [[editorClass alloc] init];
		editor.eventStore = strongSelf.eventStore;
		editor.event = event;
		editor.editViewDelegate = strongSelf;
		[strongSelf presentViewController:editor animated:YES completion:nil];
	};
	if ([store respondsToSelector:@selector(requestAccessToEntityType:completion:)]) {
		[store requestAccessToEntityType:EKEntityTypeEvent completion:^(BOOL granted, NSError *error) {
			dispatch_async(dispatch_get_main_queue(), ^{
				TGChatViewController *strongSelf = weakSelf;
				if (!strongSelf || !granted)
					return;
				presentEditor();
			});
		}];
	} else {
		presentEditor();
	}
}

- (void)eventEditViewController:(EKEventEditViewController *)controller
		  didCompleteWithAction:(EKEventEditViewAction)action {
	[controller dismissViewControllerAnimated:YES completion:nil];
}

- (void)setReminderAtUnixTime:(NSTimeInterval)unixTime title:(NSString *)title {
	NSDictionary *me = [TGSettingsService me];
	int64_t savedMessagesChatId = [me[@"id"] longLongValue];
	if (!savedMessagesChatId) {
		[self showAlertTitle:@"" message:TGStr_Chat_RemindersAreNotAvailable()];
		return;
	}
	NSString *text = title.length ? title : TGStr_ScheduledMessages_ReminderNotification();
	__weak typeof(self) weakSelf = self;
	[TGMessageService sendText:text
						  toChat:savedMessagesChatId
						  thread:0
						 options:@{@"sendDate" : @(unixTime)}
					  completion:^(TDMessage *message, TDError *error) {
						  TGChatViewController *strongSelf = weakSelf;
						  if (!strongSelf)
							  return;
						  [strongSelf showAlertTitle:@""
											  message:(error ? TGFriendlyErrorText(error.message, TGStr_Chat_RemindersAreNotAvailable())
															 : TGStr_Conversation_DateReminderSet())];
					  }];
}

@end
