#import "TDError.h"
#import "TDLib.h"
#import "TGChannelsDerivation.h"
#import "TGFriendlyError.h"
#import "TGMessageInfoViewController.h"
#import "TGMessageInfoScreen.h"
#import "TGPollOptionVotersListBridge.h"
#import "TGPollVoteStatisticsController.h"
#import "TGPublicForwardsViewController.h"
#import "TGMessageInfoRatingData.h"
#import "TGMessageModel.h"
#import "TGMessagePresentation.h"
#import "TGMessageService.h"
#import "TGClient+Private.h"
#import "TGTableRow.h"
#import "TGTableSection.h"
#import "TGStringTruncation.h"
#import "TGDateUtils.h"
#import "TGByteFormat.h"
#import "TGSeenByStatusText.h"
#import "TGSeenByViewController.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGClient.h"
#import "TGClient+Channels.h"
#import "TGClient+MessageContent.h"
#import "TGClient+Messages.h"
#import "TGClient+WebLinks.h"
#import "TGClient+Translation.h"
#import "TGFlattenTranslationAnswer.h"
#import "TGClient+Groups.h"
#import "TGGroupService.h"
#import "TGFriendlyError.h"
#import "TGMessageService.h"
#import "TGStoryService.h"
#import "TGTheme.h"
#import "TGAlertView.h"
#import "TGActionSheet.h"

static const NSInteger kInfoCaptionAlertTag = 71;
static const NSInteger kInfoQuoteOutdatedAlertTag = 126;
static const NSInteger kInfoStopPollActionSheetTag = 217;

static NSString *TGMessageInfoSectionTitle(NSString *key) {
	if ([key isEqualToString:@"Details"])
		return TGStr_Chat_Details();
	if ([key isEqualToString:@"Voice"])
		return TGStr_PeerInfo_PaneVoiceAndVideo();
	if ([key isEqualToString:@"Poll"])
		return TGStr_AttachmentMenu_Poll();
	if ([key isEqualToString:@"Story"])
		return TGStr_Notification_Story();
	if ([key isEqualToString:@"Actions"])
		return TGStr_Stats_GroupTopAdmin_Actions();
	if ([key isEqualToString:@"Seen By"])
		return TGStr_Chat_SeenBy();
	return key;
}

@interface TGMessageInfoViewController () <TGMessageInfoScreenSource>
@end

@implementation TGMessageInfoViewController {
	NSMutableArray *_order;
	NSMutableDictionary *_rows;
	BOOL _resendInFlight;
}

- (instancetype)init {
	__block __weak TGMessageInfoViewController *source = nil;
	self = [super initWithBuilder:^{ return TGMessageInfoScreenBuild(source); } style:TGMessageInfoScreenStyle()];
	if (self) {
		source = self;
	}
	return self;
}

- (void)viewDidLoad {
	_order = [NSMutableArray arrayWithObjects:@"Details", @"Seen By",
		@"Voice", @"Poll", @"Story", @"Actions", nil];
	_rows = [NSMutableDictionary dictionary];
	for (NSString *name in _order)
		_rows[name] = [NSMutableArray array];
	[super viewDidLoad];

	[self loadEverything];
}

- (void)addRow:(NSString *)title
		detail:(NSString *)detail
		action:(NSString *)action
			to:(NSString *)section {
	NSMutableArray *list = _rows[section];
	if (!list)
		return;
	NSMutableDictionary *row = [NSMutableDictionary dictionary];
	row[@"title"] = title.length ? title : @" ";
	if (detail.length)
		row[@"detail"] = detail;
	if (action.length)
		row[@"action"] = action;
	[list addObject:row];
	[self refresh];
}

- (void)clearSection:(NSString *)section {
	[_rows[section] removeAllObjects];
}

- (NSArray *)visibleSectionNames {
	NSMutableArray *visible = [NSMutableArray array];
	for (NSString *name in _order)
		if ([_rows[name] count])
			[visible addObject:name];
	return visible;
}

- (void)refresh {
	[self refreshScreen];
	[self revealFocusSection];
}

- (void)revealFocusSection {
	if (!self.focusSection.length)
		return;
	NSUInteger where = [[self visibleSectionNames] indexOfObject:self.focusSection];
	if (where == NSNotFound)
		return;
	self.focusSection = nil;
	[self.tableView scrollToRowAtIndexPath:
			[NSIndexPath indexPathForRow:0 inSection:(NSInteger)where]
						  atScrollPosition:UITableViewScrollPositionTop
								  animated:NO];
}

- (NSString *)sizeText:(long long)bytes {
	if (bytes <= 0)
		return nil;
	return TGMediaFormatBytes(bytes);
}

- (NSString *)stringOf:(id)value {
	return [value isKindOfClass:NSString.class] ? value : nil;
}

- (NSTimeInterval)messageDate {
	return TGMessageModel(self.message).date;
}

- (void)loadEverything {
	int64_t messageId = self.messageId;
	int64_t chatId = self.chatId;
	NSString *kind = TGMessageModel(self.message).content.typeName ?: @"message";
	BOOL outgoing = TGMessageModel(self.message).isOutgoing;
	__weak typeof(self) weakSelf = self;

	[TGMessageService hasMediaForMessage:messageId inChat:chatId completion:^(BOOL hasMedia) {
		TGMessageInfoViewController *strongSelf = weakSelf;
		if (!strongSelf || !hasMedia)
			return;
		if (!outgoing)
			return;
		[strongSelf addRow:TGStr_Conversation_EditingCaptionPanelTitle() detail:nil action:@"editCaption" to:@"Actions"];
	}];

	if (outgoing && !self.group) {
		[TGMessageService readDateOfMessage:messageId inChat:chatId completion:^(NSString *status, NSTimeInterval when) {
			TGMessageInfoViewController *strongSelf = weakSelf;
			if (!strongSelf)
				return;
			NSString *detail = TGStr_Chat_NotReadYet();
			if ([status isEqualToString:@"read"] && when > 0)
				detail = [NSDateFormatter
					localizedStringFromDate:[NSDate dateWithTimeIntervalSince1970:when]
								  dateStyle:NSDateFormatterShortStyle
								  timeStyle:NSDateFormatterShortStyle];
			else if ([status isEqualToString:@"tooOld"])
				detail = TGStr_Chat_TooOldToTell();
			else if ([status isEqualToString:@"theirPrivacy"] ||
				[status isEqualToString:@"myPrivacy"])
				detail = TGStr_Chat_HiddenByPrivacy();
			[strongSelf addRow:TGStr_DialogList_Read() detail:detail action:nil to:@"Details"];
		}];
	}

	if (outgoing && self.group) {
		[TGMessageService viewersOfMessage:messageId
						  inChat:chatId
					  completion:^(NSArray *viewers, NSString *unavailableReason) {
						  TGMessageInfoViewController *strongSelf = weakSelf;
						  if (!strongSelf)
							  return;
						  NSInteger count = [viewers isKindOfClass:[NSArray class]]
							  ? (NSInteger)viewers.count
							  : 0;
						  if (count > 0) {
							  [strongSelf addRow:TGStr_Story_Footer_Views(count)
										  detail:nil
										  action:@"seenBy"
											  to:@"Seen By"];
							  return;
						  }
						  [strongSelf addRow:TGSeenByStatusText(unavailableReason)
									  detail:nil
									  action:nil
										  to:@"Seen By"];
					  }];
	}

	[TGMessageService messageThreadWithChatId:chatId messageId:messageId completion:^(TDMessageThreadInfo *thread, TDError *error) {
		TGMessageInfoViewController *strongSelf = weakSelf;
		if (!strongSelf || error != nil || !thread)
			return;
		strongSelf.threadChatId = thread.chatId;
		NSInteger replies = thread.replyInfo.replyCount;
		NSInteger unread = thread.unreadMessageCount;
		NSString *repliesText = TGStr_Conversation_MessageViewComments(replies);
		NSString *comments = unread > 0
			? TGStr_Chat_MessageInfoCommentsUnreadFormat(repliesText, (int)unread)
			: repliesText;
		NSString *open = strongSelf.threadChatId ? @"openThread" : nil;
		[strongSelf addRow:TGStr_Conversation_TitleNoComments() detail:comments action:open to:@"Details"];
	}];

	if ([kind isEqualToString:@"messageVoiceNote"] ||
		[kind isEqualToString:@"messageVideoNote"])
		[self loadTranscript];

	TDPoll *poll = TGMessagePoll(self.message);
	NSArray<TDPollOption *> *options = poll.options;
	BOOL pollCanGetVoters = poll.canGetVoters;
	for (NSInteger i = 0; i < options.count; i++) {
		TDPollOption *option = options[i];
		NSString *label = [self stringOf:option.text.text];
		[self addRow:(label ?: TGStr_CreatePoll_OptionPlaceholder())
			  detail:[NSString stringWithFormat:@"%ld%%",
						 (long)option.votePercentage]
			  action:(pollCanGetVoters ? [NSString stringWithFormat:@"voters:%lu", (unsigned long)i] : nil)
			to:@"Poll"];
	}
	BOOL pollClosed = poll.isClosed;
	[TGMessageService messagePropertiesWithChatId:chatId
										messageId:messageId
									   completion:^(TDMessageProperties *properties, TDError *error) {
										TGMessageInfoViewController *strongSelf = weakSelf;
										if (!strongSelf || error != nil || !properties)
											return;
										if (options.count && !pollClosed && properties.canBeEdited)
											[strongSelf addRow:TGStr_Conversation_StopPoll() detail:nil
												action:@"stopPoll"
													to:@"Poll"];
										if (properties.canGetStatistics)
											[strongSelf addRow:TGStr_Stats_PublicForwards() detail:nil
												action:@"publicForwards"
													to:@"Details"];
										if (options.count && properties.canGetPollVoteStatistics)
											[strongSelf addRow:TGStr_PollStats_Title() detail:nil
												action:@"pollStats"
													to:@"Poll"];
									}];

	if ([kind isEqualToString:@"messageStory"]) {
		[TGStoryService storyForMessageWithChatId:chatId messageId:messageId completion:^(TDStory *story, TDError *error) {
			TGMessageInfoViewController *strongSelf = weakSelf;
			if (!strongSelf)
				return;
			if (error) {
				[strongSelf addRow:TGStr_Notification_Story() detail:TGFriendlyErrorText(error.message, TGStr_Story_TooltipExpired()) action:nil to:@"Story"];
				return;
			}
			NSString *caption = story.caption.text;
			if (caption.length)
				[strongSelf addRow:TGStr_Conversation_InputTextCaptionPlaceholder() detail:caption action:nil to:@"Story"];
		}];
	}

	if (self.canResend)
		[self addRow:TGStr_Conversation_MessageDialogRetry() detail:nil action:@"resend" to:@"Actions"];
	if (!self.group) {
		[self addRow:TGStr_MessageCalendar_ClearHistoryForThisDay() detail:nil action:@"deleteDay" to:@"Actions"];
	} else {
		[TGGroupService groupInfoForChatId:chatId completion:^(__unused TDChat *chat, __unused TDBasicGroup *basicGroup, __unused TDBasicGroupFullInfo *basicGroupFullInfo, TDSupergroup *supergroup, __unused TDSupergroupFullInfo *supergroupFullInfo, TDError *error) {
			TGMessageInfoViewController *strongSelf = weakSelf;
			if (!strongSelf || error || supergroup != nil)
				return;
			[strongSelf addRow:TGStr_MessageCalendar_ClearHistoryForThisDay() detail:nil action:@"deleteDay" to:@"Actions"];
		}];
	}
}

- (void)loadTranscript {
	__weak typeof(self) weakSelf = self;
	[TGMessageService speechTranscriptForMessage:self.messageId inChat:self.chatId completion:^(TDSpeechRecognitionResult *transcript) {
		TGMessageInfoViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf clearSection:@"Voice"];
		NSString *voice = @"Voice";
		if (!transcript) {
			[strongSelf addRow:TGStr_Chat_Transcript() detail:TGStr_Chat_NoneYet() action:nil to:voice];
			return;
		}
		NSString *text = TGTranscriptText(transcript);
		if (transcript.kind == TDSpeechRecognitionResultKindSpeechRecognitionResultError) {
			NSString *why = TGTranscriptErrorText(transcript);
			[strongSelf addRow:TGStr_Chat_Transcript() detail:why action:nil to:voice];
			return;
		}
		if (transcript.kind == TDSpeechRecognitionResultKindSpeechRecognitionResultPending) {
			[strongSelf addRow:TGStr_Chat_Transcript() detail:TGStr_Chat_InProgress() action:@"reloadTranscript" to:voice];
			return;
		}
		[strongSelf addRow:(text.length ? text : TGStr_Cache_ClearEmpty()) detail:nil action:nil to:voice];
		if (!text.length)
			return;
		[strongSelf addRow:TGStr_Chat_AudioTranscriptionRateAction() detail:nil action:@"rateChoice" to:voice];
	}];
}

#pragma mark - table

- (NSArray *)infoSections {
	NSMutableArray *sections = [NSMutableArray array];
	for (NSString *name in [self visibleSectionNames]) {
		NSString *identifier = [NSString stringWithFormat:@"info_%lu", (unsigned long)[_order indexOfObject:name]];
		TGTableSection *section = [TGTableSection sectionWithIdentifier:identifier
																  header:TGMessageInfoSectionTitle(name)
																  footer:nil];
		NSArray *list = _rows[name];
		for (NSUInteger index = 0; index < list.count; index++) {
			NSString *rowIdentifier = [NSString stringWithFormat:@"%@_%lu", identifier, (unsigned long)index];
			[section addRow:[self rowForItem:list[index] identifier:rowIdentifier]];
		}
		[sections addObject:section];
	}
	return sections;
}

- (TGTableRow *)rowForItem:(NSDictionary *)item identifier:(NSString *)identifier {
	NSString *title = item[@"title"];
	NSString *detail = item[@"detail"];
	NSString *action = item[@"action"];
	__weak typeof(self) weakSelf = self;
	if ([action isEqualToString:@"rateChoice"]) {
		TGMessageInfoRatingData *data = [TGMessageInfoRatingData dataWithTitle:title
			good:^{ [weakSelf rateTranscriptGood]; }
			bad:^{ [weakSelf rateTranscriptBad]; }];
		return [TGTableRow componentRowWithIdentifier:identifier height:44 data:data];
	}
	dispatch_block_t tapped = ^{
		[weakSelf performRowAction:action title:title identifier:identifier];
	};
	if ([action isEqualToString:@"deleteDay"])
		return [TGTableRow destructiveRowWithIdentifier:identifier title:title enabled:YES action:tapped];
	if ([action isEqualToString:@"openThread"] || [action isEqualToString:@"seenBy"] ||
		[action isEqualToString:@"pollStats"] || [action isEqualToString:@"publicForwards"] ||
		[action hasPrefix:@"voters:"])
		return [TGTableRow disclosureRowWithIdentifier:identifier title:title detail:detail action:tapped];
	if (action.length)
		return [TGTableRow actionRowWithIdentifier:identifier title:title enabled:YES action:tapped];
	return [TGTableRow valueRowWithIdentifier:identifier title:title detail:detail copyable:NO];
}

- (void)performRowAction:(NSString *)action title:(NSString *)title identifier:(NSString *)identifier {
	if (!action.length)
		return;

	if ([action isEqualToString:@"openThread"]) {
		if (self.onOpenChat && self.threadChatId)
			self.onOpenChat(self.threadChatId, @"Comments");
		return;
	}
	if ([action isEqualToString:@"seenBy"]) {
		TGSeenByViewController *seenBy = [[TGSeenByViewController alloc]
			initWithMessageId:self.messageId
					   chatId:self.chatId];
		[self.navigationController pushViewController:seenBy animated:YES];
		return;
	}
	if ([action isEqualToString:@"reloadTranscript"]) {
		[self loadTranscript];
		return;
	}
	if ([action hasPrefix:@"voters:"]) {
		[self showVotersForOption:[[action substringFromIndex:7] integerValue] title:title];
		return;
	}
	if ([action isEqualToString:@"stopPoll"]) {
		TGActionSheet *sheet = [[TGActionSheet alloc]
					 initWithTitle:TGStr_Conversation_StopPollAlertText()
						  delegate:self
				 cancelButtonTitle:TGStr_Common_Cancel()
			destructiveButtonTitle:TGStr_Conversation_StopPoll()
				 otherButtonTitles:nil];
		sheet.tag = kInfoStopPollActionSheetTag;
		[sheet tg_showFromRect:[self rectForRowWithIdentifier:identifier] inView:self.tableView];
		return;
	}
	if ([action isEqualToString:@"publicForwards"]) {
		TGPublicForwardsViewController *forwards = [[TGPublicForwardsViewController alloc] init];
		forwards.chatId = self.chatId;
		forwards.messageId = self.messageId;
		[self.navigationController pushViewController:forwards animated:YES];
		return;
	}
	if ([action isEqualToString:@"pollStats"]) {
		TGPollVoteStatisticsViewController *stats = [[TGPollVoteStatisticsViewController alloc] init];
		stats.chatId = self.chatId;
		stats.messageId = self.messageId;
		[self.navigationController pushViewController:stats animated:YES];
		return;
	}
	if ([action isEqualToString:@"editCaption"]) {
		UIAlertView *ask = [[TGAlertView alloc]
				initWithTitle:TGStr_Conversation_InputTextCaptionPlaceholder()
					  message:nil
					 delegate:self
			cancelButtonTitle:TGStr_Common_Cancel()
			otherButtonTitles:TGStr_Conversation_LinkDialogSave(), nil];
		if ([ask respondsToSelector:@selector(setAlertViewStyle:)])
			ask.alertViewStyle = UIAlertViewStylePlainTextInput;
		ask.tag = kInfoCaptionAlertTag;
		[ask show];
		return;
	}
	if ([action isEqualToString:@"resend"]) {
		if (self.presentation.needAnotherReplyQuote) {
			UIAlertView *ask = [[TGAlertView alloc]
					initWithTitle:TGStr_Conversation_QuoteOutdatedTitle()
							message:TGStr_Conversation_QuoteOutdatedText()
						   delegate:self
				  cancelButtonTitle:TGStr_Common_Cancel()
				  otherButtonTitles:TGStr_Conversation_RetryWithoutQuote(), nil];
			ask.tag = kInfoQuoteOutdatedAlertTag;
			[ask show];
			return;
		}
		[self resendDroppingQuote:self.presentation.needDropReply];
		return;
	}
	if ([action isEqualToString:@"deleteDay"]) {
		TGActionSheet *sheet = [[TGActionSheet alloc]
					 initWithTitle:TGStr_MessageCalendar_DeleteAlertText(1)
						  delegate:self
				 cancelButtonTitle:TGStr_Common_Cancel()
			destructiveButtonTitle:TGStr_Common_Delete()
				 otherButtonTitles:nil];
		[sheet tg_showFromRect:[self rectForRowWithIdentifier:identifier] inView:self.tableView];
	}
}

- (void)showVotersForOption:(NSInteger)index title:(NSString *)title {
	TGPollOptionVotersViewController *voters = [[TGPollOptionVotersViewController alloc] init];
	voters.chatId = self.chatId;
	voters.messageId = self.messageId;
	voters.optionIndex = index;
	voters.optionTitle = title;
	[self.navigationController pushViewController:voters animated:YES];
}

- (void)rateTranscriptGood {
	[self rateTranscript:YES];
}

- (void)rateTranscriptBad {
	[self rateTranscript:NO];
}

- (void)rateTranscript:(BOOL)good {
	__weak typeof(self) weakSelf = self;
	[TGMessageService rateSpeechRecognitionWithChatId:self.chatId messageId:self.messageId isGood:good completion:^(__unused TDOk *ok, TDError *error) {
		if (error)
			[weakSelf say:@"" message:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError())];
	}];
	[self say:@"" message:TGStr_Chat_AudioTranscriptionFeedbackTip()];
	NSMutableArray *list = _rows[@"Voice"];
	for (NSInteger i = (NSInteger)list.count - 1; i >= 0; i--)
		if ([list[i][@"action"] isEqualToString:@"rateChoice"])
			[list removeObjectAtIndex:(NSUInteger)i];
	[self refresh];
}

- (void)resendDroppingQuote:(BOOL)dropQuote {
	if (_resendInFlight)
		return;
	_resendInFlight = YES;
	__weak typeof(self) weakSelf = self;
	[TGMessageService resendMessages:@[ @(self.messageId) ] inChat:self.chatId dropQuote:dropQuote
						paidStarCount:self.presentation.requiredPaidMessageStarCount
						   completion:^(__unused TDMessages *messages, TDError *error) {
		TGMessageInfoViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf->_resendInFlight = NO;
		if (error)
			[strongSelf say:@"" message:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError())];
	}];
}

- (void)alertView:(UIAlertView *)alertView clickedButtonAtIndex:(NSInteger)buttonIndex {
	if (alertView.tag == kInfoQuoteOutdatedAlertTag) {
		if (buttonIndex == alertView.cancelButtonIndex)
			return;
		[self resendDroppingQuote:YES];
		return;
	}
	if (alertView.tag != kInfoCaptionAlertTag || buttonIndex == alertView.cancelButtonIndex)
		return;
	NSString *caption = @"";
	if ([alertView respondsToSelector:@selector(textFieldAtIndex:)])
		caption = [alertView textFieldAtIndex:0].text;
	[TGMessageService editCaptionOfMessage:self.messageId inChat:self.chatId caption:caption
						 entities:nil
		  showCaptionAboveMedia:[TGMessagePresentation presentationOfFlat:self.message context:TGCurrentFlattenContext()].captionAboveMedia
					  completion:nil];
}

- (void)actionSheet:(UIActionSheet *)sheet clickedButtonAtIndex:(NSInteger)index {
	if (index != sheet.destructiveButtonIndex)
		return;
	if (sheet.tag == kInfoStopPollActionSheetTag) {
		__weak typeof(self) weakSelf = self;
		[TGMessageService stopPollWithChatId:self.chatId messageId:self.messageId completion:^(__unused TDOk *ok, TDError *error) {
			TGMessageInfoViewController *strongSelf = weakSelf;
			if (!strongSelf)
				return;
			if (error) {
				[strongSelf say:@"" message:TGStr_Toast_CouldNotStopPoll()];
				return;
			}
			NSMutableArray *list = strongSelf->_rows[@"Poll"];
			for (NSInteger i = (NSInteger)list.count - 1; i >= 0; i--)
				if ([list[i][@"action"] isEqualToString:@"stopPoll"])
					[list removeObjectAtIndex:(NSUInteger)i];
			[strongSelf refresh];
		}];
		return;
	}
	NSTimeInterval date = [self messageDate];
	if (date <= 0) {
		[self say:@"" message:TGStr_Chat_ThisMessageHasNoDateTo()];
		return;
	}
	NSCalendar *calendar = [NSCalendar currentCalendar];
	NSDateComponents *parts = [calendar components:
			(NSYearCalendarUnit | NSMonthCalendarUnit | NSDayCalendarUnit)
										  fromDate:[NSDate dateWithTimeIntervalSince1970:date]];
	NSTimeInterval start = [[calendar dateFromComponents:parts] timeIntervalSince1970];
	__weak typeof(self) weakSelf = self;
	[TGMessageService deleteChatMessagesByDateWithChatId:self.chatId minDate:(int32_t)start maxDate:(int32_t)(start + 86399) completion:^(__unused TDOk *ok, TDError *error) {
									 TGMessageInfoViewController *strongSelf = weakSelf;
									 if (!strongSelf)
										 return;
									 if (error) {
										 [strongSelf say:@"" message:TGStr_Toast_CouldNotDeleteMessages()];
										 return;
									 }
									 [strongSelf.navigationController popViewControllerAnimated:YES];
								 }];
}

- (void)say:(NSString *)title message:(NSString *)message {
	[[[TGAlertView alloc] initWithTitle:title
								message:message
							   delegate:nil
					  cancelButtonTitle:TGStr_Common_OK()
					  otherButtonTitles:nil] show];
}

@end

@interface TGPollVoteStatisticsViewController () <TGPollVoteStatisticsBridge>
@property (nonatomic, assign) BOOL loading;
@property (nonatomic, strong) NSArray *chartPoints;
@property (nonatomic, copy) NSString *leftDateText;
@property (nonatomic, copy) NSString *rightDateText;
@end

@implementation TGPollVoteStatisticsViewController

- (instancetype)init {
	self = [super init];
	if (self) {
		self.bridge = self;
		_loading = YES;
		_chartPoints = @[];
	}
	return self;
}

- (TGPollVoteStatisticsContent *)content {
	TGPollVoteStatisticsContent *content = [[TGPollVoteStatisticsContent alloc] init];
	content.isLoading = self.loading;
	content.hasChart = self.chartPoints.count >= 2;
	content.chartPoints = self.chartPoints;
	content.leftDateText = self.leftDateText;
	content.rightDateText = self.rightDateText;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[TGMessageService pollVoteStatisticsWithChatId:self.chatId messageId:self.messageId isDark:NO completion:^(TDPollVoteStatistics *result, TDError *error) {
		TGPollVoteStatisticsViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			[strongSelf showLoadFailureWithCompletion:completion];
			return;
		}
		TDStatisticalGraph *graph = TGChannelsGraphJson(result.voteGraph) ? result.voteGraph : nil;
		NSString *token = TGChannelsGraphToken(graph);
		if (!TGChannelsGraphJson(graph) && token.length) {
			[TGMessageService statisticalGraphWithChatId:strongSelf.chatId token:token zoomAtX:0 completion:^(TDStatisticalGraph *loaded, TDError *loadError) {
				if (loadError) {
					[strongSelf showLoadFailureWithCompletion:completion];
					return;
				}
				[strongSelf applyGraph:loaded completion:completion];
			}];
			return;
		}
		[strongSelf applyGraph:graph completion:completion];
	}];
}

- (void)showLoadFailureWithCompletion:(void (^)(NSError *error))completion {
	[self applyGraph:nil completion:completion];
	[[[TGAlertView alloc] initWithTitle:@""
								message:TGStr_Login_UnknownError()
							   delegate:nil
					  cancelButtonTitle:TGStr_Common_OK()
					  otherButtonTitles:nil] show];
}

- (void)applyGraph:(TDStatisticalGraph *)graph completion:(void (^)(NSError *error))completion {
	NSString *json = TGChannelsGraphJson(graph);
	NSArray *points = nil;
	NSString *left = nil, *right = nil;
	if (json.length) {
		NSData *data = [json dataUsingEncoding:NSUTF8StringEncoding];
		id parsed = data.length ? [NSJSONSerialization JSONObjectWithData:data options:0 error:NULL] : nil;
		NSArray *columns = [parsed isKindOfClass:NSDictionary.class] ? parsed[@"columns"] : nil;
		NSArray *xColumn = nil, *yColumn = nil;
		for (id column in columns) {
			if (![column isKindOfClass:NSArray.class] || [(NSArray *)column count] < 2)
				continue;
			NSString *key = [column[0] isKindOfClass:NSString.class] ? column[0] : nil;
			if ([key isEqualToString:@"x"])
				xColumn = column;
			else if (!yColumn)
				yColumn = column;
		}
		if (yColumn.count > 1) {
			NSMutableArray *values = [NSMutableArray array];
			for (NSInteger i = 1; i < yColumn.count; i++)
				if ([yColumn[i] isKindOfClass:NSNumber.class])
					[values addObject:yColumn[i]];
			if (values.count > 30)
				[values removeObjectsInRange:NSMakeRange(0, values.count - 30)];
			points = values;
			if (xColumn.count >= 2 && [xColumn.lastObject isKindOfClass:NSNumber.class]) {
				NSInteger total = xColumn.count - 1;
				NSInteger firstIndex = total > points.count ? total - points.count + 1 : 1;
				double firstMs = [xColumn[firstIndex] doubleValue];
				double lastMs = [xColumn.lastObject doubleValue];
				left = [TGDateUtils stringForFullDate:(int)(firstMs / 1000.0)];
				right = [TGDateUtils stringForFullDate:(int)(lastMs / 1000.0)];
			}
		}
	}

	self.loading = NO;
	self.chartPoints = points;
	self.leftDateText = left;
	self.rightDateText = right;
	completion(nil);
}

@end

static const NSInteger kPollOptionVotersPageSize = 50;

@interface TGPollOptionVotersViewController () <TGPollOptionVotersListHandler>
@property (nonatomic, strong) TGPollOptionVotersListBridge *list;
@property (nonatomic, strong) NSMutableArray *voters;
@property (nonatomic, assign) BOOL loading;
@property (nonatomic, assign) BOOL exhausted;
@property (nonatomic, assign) BOOL failed;
@property (nonatomic, assign) NSInteger votersGeneration;
@end

@implementation TGPollOptionVotersViewController

- (instancetype)init {
	TGPollOptionVotersListBridge *list = [[TGPollOptionVotersListBridge alloc] init];
	self = [super initWithBridge:list];
	if (self) {
		self.list = list;
		list.handler = self;
		self.voters = [NSMutableArray array];
	}
	return self;
}

- (NSString *)screenTitle {
	return self.optionTitle.length ? self.optionTitle : TGStr_AttachmentMenu_Poll();
}

- (BOOL)isLoading {
	return self.loading;
}

- (BOOL)didFail {
	return self.failed;
}

- (BOOL)canLoadMore {
	return !self.loading && !self.exhausted && self.voters.count > 0;
}

- (void)appendVoters:(NSArray *)voters total:(NSInteger)total {
	if ([voters isKindOfClass:NSArray.class])
		[self.voters addObjectsFromArray:voters];
	self.exhausted = !voters.count || (total > 0 && (NSInteger)self.voters.count >= total);
}

- (void)loadFirstPageWithCompletion:(void (^)(NSArray *models, NSError *error))completion {
	self.loading = YES;
	self.failed = NO;
	self.exhausted = NO;
	self.votersGeneration++;
	[self.voters removeAllObjects];
	self.list.models = @[];
	NSInteger generation = self.votersGeneration;
	[self refreshScreen];

	__weak typeof(self) weakSelf = self;
	[TGMessageService votersForPollOption:self.optionIndex ofMessage:self.messageId
									 inChat:self.chatId offset:0 limit:kPollOptionVotersPageSize
								 completion:^(BOOL ok, NSArray *voters, NSInteger total) {
									 TGPollOptionVotersViewController *strongSelf = weakSelf;
									 if (!strongSelf || strongSelf.votersGeneration != generation) {
										 if (completion)
											 completion(nil, [NSError errorWithDomain:@"TGPollOptionVoters" code:1 userInfo:nil]);
										 return;
									 }
									 strongSelf.loading = NO;
									 if (ok) {
										 [strongSelf appendVoters:voters total:total];
									 } else {
										 strongSelf.exhausted = YES;
										 strongSelf.failed = YES;
									 }
									 strongSelf.list.models = [strongSelf.voters copy];
									 [strongSelf refreshScreen];
									 if (completion)
										 completion(ok ? strongSelf.list.models : nil, ok ? nil : [NSError errorWithDomain:@"TGPollOptionVoters" code:1 userInfo:nil]);
								 }];
}

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion {
	[self loadFirstPageWithCompletion:completion];
}

- (void)loadFirstPage {
	[self loadFirstPageWithCompletion:nil];
}

- (void)loadMoreVoters {
	if (self.loading || self.exhausted || !self.voters.count)
		return;
	self.loading = YES;
	NSInteger generation = self.votersGeneration;
	[self refreshScreen];

	__weak typeof(self) weakSelf = self;
	[TGMessageService votersForPollOption:self.optionIndex ofMessage:self.messageId
									 inChat:self.chatId offset:(NSInteger)self.voters.count
									  limit:kPollOptionVotersPageSize
								 completion:^(BOOL ok, NSArray *voters, NSInteger total) {
									 TGPollOptionVotersViewController *strongSelf = weakSelf;
									 if (!strongSelf || strongSelf.votersGeneration != generation)
										 return;
									 strongSelf.loading = NO;
									 if (ok) {
										 [strongSelf appendVoters:voters total:total];
										 strongSelf.list.models = [strongSelf.voters copy];
									 }
									 [strongSelf refreshScreen];
								 }];
}

@end
