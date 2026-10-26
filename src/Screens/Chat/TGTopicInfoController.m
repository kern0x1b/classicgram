#import "TGTopicInfoController.h"
#import "TGTopicsViewControllerInternal.h"
#import "TGTheme.h"
#import "TGIcons.h"
#import "TGActionSheet.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGClient.h"
#import "TGClient+Forums.h"
#import "TGAlertView.h"
#import "TGTopicMuteText.h"
#import "TGSnackbar.h"

@interface TGTopicInfoController ()

@property (nonatomic, strong) id forumTopicObserverToken;

@end

@implementation TGTopicInfoController

- (void)viewDidLoad {
	[super viewDidLoad];
	self.title = TGStr_Topics_TopicInfo();
	[[TGTheme shared] styleNavigationBar:self.navigationController.navigationBar];

	if ([self respondsToSelector:@selector(setEdgesForExtendedLayout:)])
		self.edgesForExtendedLayout = UIRectEdgeNone;

	self.tableView.backgroundColor = [[TGTheme shared] listBackgroundColour];
	self.tableView.separatorColor = [[TGTheme shared] separatorColour];
	self.details = @[];
	self.recent = @[];

	[self rebuildDetails];
	[self loadTopic];
	[self loadRecent];

	__weak typeof(self) weakSelf = self;
	self.forumTopicObserverToken = [[NSNotificationCenter defaultCenter]
		addObserverForName:TGForumTopicDidChangeNotification
					object:nil
					 queue:nil
				usingBlock:^(NSNotification *note) {
					__strong typeof(weakSelf) strongSelf = weakSelf;
					if (!strongSelf)
						return;
					[strongSelf forumTopicChanged:note];
				}];
}

- (void)dealloc {
	if (self.forumTopicObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:self.forumTopicObserverToken];
}

- (void)forumTopicChanged:(NSNotification *)note {
	int64_t chatId = [note.userInfo[TGForumTopicChatIdKey] longLongValue];
	int32_t topicId = [note.userInfo[TGForumTopicTopicIdKey] intValue];
	if (chatId != self.chatId || topicId != self.topicId)
		return;
	[self loadTopic];
	[self loadRecent];
}

- (void)loadTopic {
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] forumTopic:self.topicId inChat:self.chatId
					   completion:^(NSDictionary *topic) {
						   TGTopicInfoController *strongSelf = weakSelf;
						   if (!strongSelf)
							   return;
						   if (![topic isKindOfClass:NSDictionary.class])
							   return;
						   strongSelf.topic = topic;
						   NSString *name = TGTopicString(topic, @"name");
						   if (name.length)
							   strongSelf.topicName = name;
						   [strongSelf rebuildDetails];
						   [strongSelf.tableView reloadData];
					   }];
}

- (void)loadRecent {
	__weak typeof(self) weakSelf = self;
	[[TGClient shared]
		forumTopicHistoryForChat:self.chatId
						   topic:self.topicId
					 fromMessage:0
						   limit:5
					  completion:^(NSArray *messages) {
						  TGTopicInfoController *strongSelf = weakSelf;
						  if (!strongSelf)
							  return;
						  NSMutableArray *clean = [NSMutableArray array];
						  if ([messages isKindOfClass:NSArray.class]) {
							  for (id message in messages) {
								  if ([message isKindOfClass:NSDictionary.class])
									  [clean addObject:message];
							  }
						  }
						  strongSelf.recent = clean;
						  [strongSelf.tableView reloadData];
					  }];
}

- (void)rebuildDetails {
	NSDictionary *t = self.topic;
	NSMutableArray *rows = [NSMutableArray array];

	NSString *name = self.topicName.length ? self.topicName : TGStr_Topics_Info_DefaultTopicName();
	[rows addObject:@[ TGStr_Checkout_Name(), name ]];

	if (t) {
		[rows addObject:@[ TGStr_SecretChat_Status(),
			TGTopicFlag(t, @"isClosed") ? TGStr_Topics_Info_Closed() : TGStr_Topics_Info_Open() ]];
		if (TGTopicFlag(t, @"isGeneral"))
			[rows addObject:@[ TGStr_Topics_Info_GeneralLabel(),
				TGTopicFlag(t, @"isHidden") ? TGStr_Topics_Hidden() : TGStr_Topics_Info_Shown() ]];
		[rows addObject:@[ TGStr_Topics_Info_PinnedLabel(),
			TGTopicFlag(t, @"isPinned") ? TGStr_Common_Yes() : TGStr_Common_No() ]];
		[rows addObject:@[ TGStr_Notifications_Title(),
			TGTopicMuteText(TGTopicInteger(t, @"muteFor")) ]];
		[rows addObject:@[ TGStr_DialogList_Unread(),
			[NSString stringWithFormat:@"%ld", (long)TGTopicInteger(t, @"unread")] ]];
		NSInteger mentions = TGTopicInteger(t, @"unreadMentions");
		NSInteger reactions = TGTopicInteger(t, @"unreadReactions");
		if (mentions > 0)
			[rows addObject:@[ TGStr_Settings_Mentions(), [NSString stringWithFormat:@"%ld", (long)mentions] ]];
		if (reactions > 0)
			[rows addObject:@[ TGStr_PeerInfo_AllowedReactions_Title(), [NSString stringWithFormat:@"%ld", (long)reactions] ]];
		double date = TGTopicDouble(t, @"date");
		if (date > 0)
			[rows addObject:@[ TGStr_Topics_Info_LastMessageLabel(), TGTopicDate(date) ]];
	}

	self.details = rows;
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
	return self.canPinMessages ? 3 : 2;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
	if (section == 0)
		return self.details.count;
	if (section == 1)
		return MAX((NSInteger)1, (NSInteger)self.recent.count);
	return 1;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
	if (section == 1)
		return TGStr_Topics_Info_RecentMessagesHeader();
	return nil;
}

- (CGFloat)tableView:(UITableView *)tableView heightForHeaderInSection:(NSInteger)section {
	return [[TGTheme shared] groupedHeaderHeightForTitle:
			[self tableView:tableView titleForHeaderInSection:section]];
}

- (UIView *)tableView:(UITableView *)tableView viewForHeaderInSection:(NSInteger)section {
	NSString *title = [self tableView:tableView titleForHeaderInSection:section];
	return [[TGTheme shared] groupedHeaderViewWithTitle:title width:tableView.bounds.size.width];
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
	if (indexPath.section == 2)
		return [TGIcons actionRowHeight];
	return indexPath.section == 1 ? 52.0f : 44.0f;
}

- (UITableViewCell *)messageCellForTableView:(UITableView *)tableView
								   indexPath:(NSIndexPath *)indexPath {
	TGTheme *theme = [TGTheme shared];
	static NSString *reuse = @"TGTopicInfoMessage";
	UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:reuse];
	if (!cell) {
		cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle
									  reuseIdentifier:reuse];
		cell.detailTextLabel.font = [UIFont systemFontOfSize:12];
		cell.textLabel.font = [UIFont systemFontOfSize:15];
		cell.textLabel.lineBreakMode = NSLineBreakByTruncatingTail;
	}
	cell.selectionStyle = UITableViewCellSelectionStyleNone;
	cell.accessoryType = UITableViewCellAccessoryNone;
	cell.textLabel.textColor = [theme groupedTitleColour];
	cell.detailTextLabel.textColor = [theme secondaryTextColour];

	if (self.recent.count == 0) {
		cell.textLabel.text = TGStr_Conversation_EmptyPlaceholder();
		cell.textLabel.textColor = [theme secondaryTextColour];
		cell.detailTextLabel.text = @"";
		return cell;
	}

	NSDictionary *message = self.recent[self.recent.count - 1 - (NSUInteger)indexPath.row];
	NSString *text = TGTopicString(message, @"text");
	cell.textLabel.text = text.length ? text : TGStr_Message_File();
	NSString *when = TGTopicDate(TGTopicDouble(message, @"date"));
	cell.detailTextLabel.text = TGTopicFlag(message, @"outgoing")
		? TGStr_Topics_Info_YouAtDateFormat(when)
		: when;
	return cell;
}

- (UITableViewCell *)unpinAllCellForTableView:(UITableView *)tableView {
	static NSString *reuse = @"TGTopicInfoAction";
	UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:reuse];
	if (!cell) {
		cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault
									  reuseIdentifier:reuse];
	}
	[TGIcons actionButtonInCell:cell
						  title:TGStr_Chat_PanelUnpinAllMessages()
						   kind:TGActionButtonKindDestructive
						 target:self
						 action:@selector(unpinAllPressed)];
	return cell;
}

- (UITableViewCell *)detailCellForTableView:(UITableView *)tableView
								  indexPath:(NSIndexPath *)indexPath {
	TGTheme *theme = [TGTheme shared];
	static NSString *reuse = @"TGTopicInfoDetail";
	UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:reuse];
	if (!cell)
		cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleValue1
									  reuseIdentifier:reuse];
	cell.selectionStyle = UITableViewCellSelectionStyleNone;
	cell.textLabel.textColor = [theme groupedTitleColour];
	cell.detailTextLabel.textColor = [theme secondaryTextColour];
	cell.textLabel.text = @"";
	cell.detailTextLabel.text = @"";

	if (indexPath.row < (NSInteger)self.details.count) {
		NSArray *pair = self.details[indexPath.row];
		cell.textLabel.text = pair[0];
		cell.detailTextLabel.text = pair[1];
	}
	return cell;
}

- (UITableViewCell *)tableView:(UITableView *)tableView
		 cellForRowAtIndexPath:(NSIndexPath *)indexPath {
	if (indexPath.section == 1)
		return [self messageCellForTableView:tableView indexPath:indexPath];
	if (indexPath.section == 2)
		return [self unpinAllCellForTableView:tableView];
	return [self detailCellForTableView:tableView indexPath:indexPath];
}

- (void)unpinAllPressed {
	int64_t chatId = self.chatId;
	int32_t topicId = self.topicId;
	__weak typeof(self) weakSelf = self;
	[TGSnackbar showInView:self.navigationController.view
					   text:TGStr_Topics_PinnedMessagesRemoved()
					seconds:5
					   kind:TGSnackbarKindDestructiveUndo
				   onCommit:^{
					   [[TGClient shared]
						   unpinAllMessagesInForumTopicInChat:chatId
														topic:topicId
												   completion:^(BOOL success) {
													   TGTopicInfoController *strongSelf = weakSelf;
													   if (!strongSelf)
														   return;
													   if (!success) {
														   [TGSnackbar showInView:strongSelf.navigationController.view
																			 text:TGStr_Chat_CouldNotUnpinAllMessages()
																		  seconds:2
																		 onCommit:nil];
														   return;
													   }
													   [strongSelf loadTopic];
													   [strongSelf loadRecent];
												   }];
				   }];
}

@end
