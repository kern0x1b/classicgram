#import "TGClient+ChatState.h"
#import "TGFriendlyError.h"
#import "TGStarsViewController.h"
#import "TGStarsViewControllerInternal.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGStarsService.h"
#import "TDLib.h"
#import "TDError.h"
#import "TGUpgradedGiftInfoViewController.h"
#import "TGForwardPicker.h"
#import "TGAlertView.h"
#import "TGActionSheet.h"
#import "TGTheme.h"
#import "TGIcons.h"
#import "TGContactsService.h"
#import "TGSettingsService.h"
@implementation TGStarsViewController (PaidMessages)

- (void)editPaidMessagePrice {
	int64_t myId = [[TGSettingsService me][@"id"] longLongValue];
	if (!myId) {
		[self showMessage:TGStr_Stars_ThisAccountIsNotReadyYet()];
		return;
	}
	__weak typeof(self) weakSelf = self;
	[self promptWithTitle:TGStr_GroupInfo_Permissions_ChargeForMessages()
				  message:TGStr_Stars_StarsAStrangerPaysToSend()
			  placeholder:TGStr_PeerInfo_BotBalance_Stars()
				  numeric:YES
				maxLength:0
			  actionTitle:TGStr_Conversation_LinkDialogSave()
				  handler:^(NSString *text) {
					  typeof(self) strongSelf = weakSelf;
					  if (!strongSelf)
						  return;
					  long long stars = [text longLongValue];
					  if (stars < 0)
						  return;
					  [TGStarsService setNewChatPrivacyStarCount:stars completion:^(TDError *error) {
						  typeof(self) innerSelf = weakSelf;
						  if (!innerSelf)
							  return;
						  if (error != nil) {
							  [innerSelf showMessage:TGFriendlyErrorText(error.message, TGStr_Stars_TheSettingsCouldNotBeSaved())];
							  return;
						  }
						  [innerSelf showMessage:stars > 0
								  ? TGStr_Stars_PaidMessages_StrangersNowPay([innerSelf starsText:stars signed:NO])
								  : TGStr_Stars_PaidMessages_AnybodyMayWriteFree()];
					  }];
				  }];
}

- (void)allowFreeMessagesFromUser:(int64_t)userId
							 name:(NSString *)name
							stars:(long long)stars
						   refund:(BOOL)refund {
	__weak typeof(self) weakSelf = self;
	NSString *contactName = name.length ? name : TGStr_Stars_PaidMessages_ThisContact();
	[self confirmWithTitle:TGStr_Chat_PaidMessage_RemoveFee_Title()
				   message:TGStr_Chat_PaidMessage_RemoveFee_Text(contactName)
					action:refund
			? TGStr_Chat_PaidMessage_RemoveFee_Refund([self starsText:stars signed:NO])
			: TGStr_Chat_PaidMessage_RemoveFee_Yes()
					 block:^{
						 typeof(self) strongSelf = weakSelf;
						 if (!strongSelf)
							 return;
						 [TGStarsService allowUnpaidMessagesFromUserWithUserId:userId
														  refundPayments:refund
															  completion:^(__unused TDOk *result, TDError *error) {
							 typeof(self) doneSelf = weakSelf;
							 if (!doneSelf)
								 return;
							 if (error != nil) {
								 [doneSelf showMessage:TGFriendlyErrorText(error.message, TGStr_Stars_PaidMessages_RemoveFeeFailed())];
								 return;
							 }
							 [doneSelf.navigationController popViewControllerAnimated:YES];
							 [doneSelf showMessage:refund
									 ? TGStr_Stars_PaidMessages_TheStarsWereReturnedAndThisContact()
									 : TGStr_Stars_PaidMessages_ThisContactWritesForFree()];
						 }];
					 }];
}

- (void)pushPaidMessageDetailForUser:(int64_t)userId name:(NSString *)name {
	NSString *title = name.length ? name : TGStr_Attachment_Contact();
	NSArray *pairs = @[ @[ TGStr_Checkout_TotalPaidAmount(), @"..." ] ];
	TGStarsDetailViewController *controller =
		[[TGStarsDetailViewController alloc] initWithTitle:title pairs:pairs comment:nil];
	__weak typeof(self) weakSelf = self;
	__weak TGStarsDetailViewController *weakController = controller;
	[self.navigationController pushViewController:controller animated:YES];
	[TGStarsService paidMessageRevenueWithUserId:userId completion:^(TDStarCount *result, TDError *error) {
		typeof(self) strongSelf = weakSelf;
		TGStarsDetailViewController *strongController = weakController;
		if (!strongSelf || !strongController)
			return;
		if (error != nil) {
			[strongSelf showMessage:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError())];
			return;
		}
		long long stars = result.starCount;
		strongController.pairs = @[ @[ TGStr_Checkout_TotalPaidAmount(),
			[strongSelf starsText:stars signed:NO] ] ];
		NSMutableArray *actions = [NSMutableArray array];
		[actions addObject:TGStarsAction(TGStr_Stars_PaidMessages_LetThemWriteForFree(), nil, NO, ^{
			typeof(self) innerSelf = weakSelf;
			if (innerSelf)
				[innerSelf allowFreeMessagesFromUser:userId name:name stars:0 refund:NO];
		})];
		if (stars > 0) {
			[actions addObject:TGStarsAction(TGStr_Stars_PaidMessages_FreeAndRefundStars(), nil, YES, ^{
				typeof(self) innerSelf = weakSelf;
				if (innerSelf)
					[innerSelf allowFreeMessagesFromUser:userId name:name stars:stars refund:YES];
			})];
		}
		strongController.actions = actions;
		strongController.actionsComment =
			TGStr_Stars_PaidMessages_AllowingAContactCannotBeUndone();
		[strongController.tableView reloadData];
	}];
}

- (void)pushPaidMessages {
	TGStarsListViewController *list =
		[[TGStarsListViewController alloc] initWithTitle:TGStr_GroupInfo_Permissions_ChargeForMessages()];
	list.comment = TGStr_Privacy_Messages_ChargeForMessagesInfo();
	__weak typeof(self) weakSelf = self;
	[list appendRow:TGStarsRow(TGStr_Stars_PaidMessages_PricePerMessage(), nil, nil, ^{
		typeof(self) strongSelf = weakSelf;
		if (strongSelf)
			[strongSelf editPaidMessagePrice];
	})];
	[list appendRow:TGStarsRow(TGStr_Stars_PaidMessages_FreeForAContact(), nil, nil, ^{
		typeof(self) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf pickUserWithTitle:TGStr_Chat_PaidMessage_RemoveFee_Title()
							  handler:^(int64_t userId, NSString *name) {
								  typeof(self) innerSelf = weakSelf;
								  if (innerSelf)
									  [innerSelf pushPaidMessageDetailForUser:userId name:name];
							  }];
	})];
	[self.navigationController pushViewController:list animated:YES];
}

- (void)pushAffiliatePrograms {
	TGStarsListViewController *list = [[TGStarsListViewController alloc]
		initWithTitle:TGStr_AffiliateSetup_TitleJoin()];
	list.comment = TGStr_AffiliateSetup_TextJoin();
	list.emptyText = TGStr_AffiliateSetup_SuggestedSectionEmpty();
	list.loading = YES;
	[self.navigationController pushViewController:list animated:YES];
	[self reloadAffiliateProgramsInto:list];
}

- (void)reloadAffiliateProgramsInto:(TGStarsListViewController *)list {
	list.rows = [NSMutableArray array];
	__weak typeof(self) weakSelf = self;
	__weak TGStarsListViewController *weakList = list;
	[TGStarsService connectedAffiliateProgramsWithCompletion:^(TDConnectedAffiliatePrograms *result, TDError *error) {
		typeof(self) strongSelf = weakSelf;
		TGStarsListViewController *strongList = weakList;
		if (!strongSelf || !strongList)
			return;
		if (error != nil)
			[strongSelf showMessage:TGFriendlyErrorText(error.message, TGStr_AffiliateProgram_LoadFailed())];
		NSMutableSet *connectedIds = [NSMutableSet set];
		for (TDConnectedAffiliateProgram *program in result.programs) {
			[connectedIds addObject:@(program.botUserId)];
			if (program.isDisconnected)
				continue;
			[strongList appendRow:[strongSelf connectedAffiliateRow:program]];
		}
		[TGStarsService suggestedAffiliateProgramsWithCompletion:^(TDFoundAffiliatePrograms *found, TDError *suggestedError) {
			typeof(self) innerSelf = weakSelf;
			TGStarsListViewController *innerList = weakList;
			if (!innerSelf || !innerList)
				return;
			if (suggestedError != nil)
				[innerSelf showMessage:TGFriendlyErrorText(suggestedError.message, TGStr_AffiliateProgram_LoadFailed())];
			for (TDFoundAffiliateProgram *program in found.programs) {
				if ([connectedIds containsObject:@(program.botUserId)])
					continue;
				[innerList appendRow:[innerSelf suggestedAffiliateRow:program]];
			}
			[innerList finishLoadingWithMore:NO];
		}];
	}];
}

- (NSString *)affiliateBotName:(int64_t)botUserId {
	NSString *name = [TGContactsService nameForUserId:botUserId];
	return name.length ? name : TGStr_Stars_Transaction_Subscription_Bot();
}

- (NSString *)affiliateDurationText:(NSInteger)months {
	if (months <= 0)
		return TGStr_AffiliateProgram_DurationLifetime();
	return TGStr_AffiliateProgram_ValueLongMonths(months);
}

- (NSString *)affiliatePercentBadgeText:(NSInteger)commission {
	if (commission % 10 == 0)
		return [NSString stringWithFormat:@"%ld%%", (long)(commission / 10)];
	return [NSString stringWithFormat:@"%.1f%%", commission / 10.0];
}

- (NSDictionary *)connectedAffiliateRow:(TDConnectedAffiliateProgram *)program {
	int64_t botUserId = program.botUserId;
	NSInteger commission = program.parameters.commissionPerMille;
	__weak typeof(self) weakSelf = self;
	return TGStarsBadgeRow([self affiliateBotName:botUserId],
		[self affiliatePercentBadgeText:commission],
		[self affiliateDurationText:program.parameters.monthCount], ^{
		typeof(self) strongSelf = weakSelf;
		if (strongSelf)
			[strongSelf pushConnectedAffiliateDetail:program];
	});
}

- (NSDictionary *)suggestedAffiliateRow:(TDFoundAffiliateProgram *)found {
	int64_t botUserId = found.botUserId;
	NSInteger commission = found.info.parameters.commissionPerMille;
	__weak typeof(self) weakSelf = self;
	return TGStarsBadgeRow([self affiliateBotName:botUserId],
		[self affiliatePercentBadgeText:commission],
		[self affiliateDurationText:found.info.parameters.monthCount], ^{
		typeof(self) strongSelf = weakSelf;
		if (strongSelf)
			[strongSelf pushSuggestedAffiliateDetail:found];
	});
}

- (void)pushConnectedAffiliateDetail:(TDConnectedAffiliateProgram *)program {
	int64_t botUserId = program.botUserId;
	NSString *url = program.url;
	NSArray *pairs = @[
		@[ TGStr_AffiliateSetup_AlertApply_SectionCommission(),
			[NSString stringWithFormat:@"%.1f%%", program.parameters.commissionPerMille / 10.0] ],
		@[ TGStr_AffiliateSetup_SectionDuration(), [self affiliateDurationText:program.parameters.monthCount] ],
	];
	TGStarsDetailViewController *controller = [[TGStarsDetailViewController alloc]
		initWithTitle:[self affiliateBotName:botUserId]
				pairs:pairs
			  comment:nil];
	__weak typeof(self) weakSelf = self;
	__weak TGStarsDetailViewController *weakController = controller;
	NSMutableArray *actions = [NSMutableArray array];
	[actions addObject:TGStarsAction(TGStr_AffiliateProgram_ActionCopyLink(), nil, NO, ^{
		if (url.length)
			[[UIPasteboard generalPasteboard] setString:url];
		typeof(self) strongSelf = weakSelf;
		if (strongSelf)
			[strongSelf showMessage:TGStr_AffiliateProgram_ToastLinkCopied_Title()];
	})];
	[actions addObject:TGStarsAction(TGStr_AffiliateSetup_ProgramLeave(), nil, YES, ^{
		typeof(self) strongSelf = weakSelf;
		if (strongSelf)
			[strongSelf disconnectAffiliate:url controller:weakController];
	})];
	controller.actions = actions;
	[self.navigationController pushViewController:controller animated:YES];
}

- (void)disconnectAffiliate:(NSString *)url controller:(TGStarsDetailViewController *)controller {
	__weak typeof(self) weakSelf = self;
	__weak TGStarsDetailViewController *weakController = controller;
	controller.busy = YES;
	[controller.tableView reloadData];
	[TGStarsService disconnectAffiliateProgramWithUrl:url completion:^(__unused TDConnectedAffiliateProgram *result, TDError *error) {
		typeof(self) strongSelf = weakSelf;
		TGStarsDetailViewController *innerController = weakController;
		if (!strongSelf)
			return;
		if (error != nil) {
			if (innerController) {
				innerController.busy = NO;
				[innerController.tableView reloadData];
			}
			[strongSelf showMessage:TGFriendlyErrorText(error.message, TGStr_Toast_CouldNotDisconnectBot())];
			return;
		}
		if (innerController.navigationController)
			[innerController.navigationController popViewControllerAnimated:YES];
	}];
}

- (NSString *)affiliateJoinSubtitle:(TDFoundAffiliateProgram *)found {
	NSString *botName = [self affiliateBotName:found.botUserId];
	NSString *commissionText = [self affiliatePercentBadgeText:found.info.parameters.commissionPerMille];
	NSInteger months = found.info.parameters.monthCount;

	NSString *format;
	if (months <= 0) {
		format = TGStr_AffiliateProgram_JoinSubtitleLifetime();
	} else if (months < 12) {
		format = TGStr_AffiliateProgram_JoinSubtitleMonths(months);
	} else {
		format = TGStr_AffiliateProgram_JoinSubtitleYears(months / 12);
	}

	format = [format stringByReplacingOccurrencesOfString:@"{bot}" withString:botName];
	format = [format stringByReplacingOccurrencesOfString:@"{commission}" withString:commissionText];
	return format;
}

- (void)pushSuggestedAffiliateDetail:(TDFoundAffiliateProgram *)found {
	int64_t botUserId = found.botUserId;
	NSArray *pairs = @[
		@[ TGStr_AffiliateSetup_AlertApply_SectionCommission(),
			[NSString stringWithFormat:@"%.1f%%", found.info.parameters.commissionPerMille / 10.0] ],
		@[ TGStr_AffiliateSetup_SectionDuration(), [self affiliateDurationText:found.info.parameters.monthCount] ],
	];
	TGStarsDetailViewController *controller = [[TGStarsDetailViewController alloc]
		initWithTitle:[self affiliateBotName:botUserId]
				pairs:pairs
			  comment:[self affiliateJoinSubtitle:found]];
	__weak typeof(self) weakSelf = self;
	__weak TGStarsDetailViewController *weakController = controller;
	controller.actions = @[ TGStarsAction(TGStr_AffiliateProgram_ActionJoin(), nil, NO, ^{
		typeof(self) strongSelf = weakSelf;
		if (strongSelf)
			[strongSelf connectAffiliateProgram:botUserId controller:weakController];
	}) ];
	[self.navigationController pushViewController:controller animated:YES];
}

- (void)connectAffiliateProgram:(int64_t)botUserId controller:(TGStarsDetailViewController *)controller {
	__weak typeof(self) weakSelf = self;
	__weak TGStarsDetailViewController *weakController = controller;
	controller.busy = YES;
	[controller.tableView reloadData];
	[TGStarsService connectAffiliateProgramForBotWithUserId:botUserId completion:^(TDConnectedAffiliateProgram *program, TDError *error) {
		typeof(self) strongSelf = weakSelf;
		TGStarsDetailViewController *innerController = weakController;
		if (!strongSelf)
			return;
		if (error != nil || !program.url.length) {
			[strongSelf showMessage:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError())];
			if (innerController) {
				innerController.busy = NO;
				[innerController.tableView reloadData];
			}
			return;
		}
		[strongSelf showMessage:TGStr_AffiliateProgram_ToastJoined_Text()];
		if (innerController.navigationController)
			[innerController.navigationController popViewControllerAnimated:YES];
	}];
}

- (void)clearSavedPaymentInfo {
	__weak typeof(self) weakSelf = self;
	[self confirmWithTitle:TGStr_Privacy_PaymentsClearInfo()
				   message:TGStr_Privacy_PaymentsClearInfoHelp()
					action:TGStr_WebSearch_RecentSectionClear()
					 block:^{
						 typeof(self) strongSelf = weakSelf;
						 if (!strongSelf)
							 return;
						 [TGStarsService clearSavedPaymentInfoWithCompletion:^(TDError *error) {
							 typeof(self) innerSelf = weakSelf;
							 if (!innerSelf)
								 return;
							 NSString *cleared = TGStr_Stars_PaidMessages_SavedPaymentDetailsWereCleared();
							 NSString *failed = TGStr_Stars_PaidMessages_TheDetailsCouldNotBeCleared();
							 [innerSelf showMessage:error == nil ? cleared : failed];
						 }];
					 }];
}

@end
