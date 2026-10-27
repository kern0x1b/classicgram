#import "TGGroupedCaption.h"
#import "TGListBackground.h"
#import "TGChatEventsSpamController.h"
#import "TGChatEventsFields.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGEmoji.h"
#import "TGClient.h"
#import "TGClient+ChatManagement.h"
#import "TGClient+Messages.h"
#import "TGChatViewController.h"
#import "TGActionSheet.h"
#import "TGAlertView.h"
#import "TGTheme.h"
#import "TGIcons.h"
#import "TGDateUtils.h"
#import "UIView+SafeTint.h"
#import "TGHexColour.h"

@interface TGChatEventsSpamController ()

@property (nonatomic, assign) int64_t chatId;
@property (nonatomic, strong) NSArray *entries;
@property (nonatomic, strong) NSMutableArray *selection;
@property (nonatomic, strong) UIButton *reportButton;

@end

@implementation TGChatEventsSpamController

- (instancetype)initWithEntries:(NSArray *)entries chatId:(int64_t)chatId {
	self = [super initWithStyle:UITableViewStyleGrouped];
	if (self) {
		_chatId = chatId;
		_entries = [entries isKindOfClass:[NSArray class]] ? entries : [NSArray array];
		_selection = [NSMutableArray array];
	}
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	self.title = TGStr_Group_AdminLog_AntiSpamTitle();
	self.tableView.backgroundColor = TGGroupedListBackground();
	self.tableView.separatorStyle = UITableViewCellSeparatorStyleNone;

	self.reportButton = [TGIcons headerButtonWithTitle:TGStr_ReportPeer_Report() bold:YES
												target:self
												action:@selector(reportPressed)];
	self.navigationItem.rightBarButtonItem =
		[[UIBarButtonItem alloc] initWithCustomView:self.reportButton];
	[self updateReportButton];
}

- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	[[TGTheme shared] styleNavigationBar:self.navigationController.navigationBar];
}

- (void)updateReportButton {
	BOOL enabled = self.selection.count != 0;
	self.reportButton.enabled = enabled;
	self.reportButton.alpha = enabled ? 1.0f : 0.4f;
}

- (NSDictionary *)entryAtRow:(NSInteger)row {
	if (row < 0 || row >= (NSInteger)self.entries.count)
		return nil;
	NSDictionary *entry = self.entries[row];
	return [entry isKindOfClass:[NSDictionary class]] ? entry : nil;
}

- (NSNumber *)messageIdAtRow:(NSInteger)row {
	NSNumber *messageId = TGEventsNumber([self entryAtRow:row], @"messageId");
	return [messageId longLongValue] != 0 ? messageId : nil;
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
	return 1;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
	return (NSInteger)self.entries.count;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
	return TGStr_ChatEvents_RemovedByTheFilter();
}

- (CGFloat)tableView:(UITableView *)tableView heightForHeaderInSection:(NSInteger)section {
	NSString *title = [self tableView:tableView titleForHeaderInSection:section];
	return [[TGTheme shared] groupedHeaderHeightForTitle:title];
}

- (UIView *)tableView:(UITableView *)tableView viewForHeaderInSection:(NSInteger)section {
	NSString *title = [self tableView:tableView titleForHeaderInSection:section];
	return [[TGTheme shared] groupedHeaderViewWithTitle:title width:tableView.bounds.size.width];
}

- (NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section {
	return TGStr_ChatEvents_ReportFalsePositivesFooter();
}

- (CGFloat)tableView:(UITableView *)tableView heightForFooterInSection:(NSInteger)section {
	return TGGroupedTableFooterHeight(tableView, [self tableView:tableView titleForFooterInSection:section]);
}

- (UIView *)tableView:(UITableView *)tableView viewForFooterInSection:(NSInteger)section {
	return TGGroupedTableFooterView(tableView, [self tableView:tableView titleForFooterInSection:section]);
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
	return 56;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
	UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"spam"];
	if (!cell)
		cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle
									  reuseIdentifier:@"spam"];
	[[TGTheme shared] styleCell:cell];
	cell.accessoryView = nil;
	cell.accessoryType = UITableViewCellAccessoryNone;

	NSDictionary *entry = [self entryAtRow:indexPath.row];
	NSString *name = TGEventsText(entry, @"name");
	cell.textLabel.font = [UIFont boldSystemFontOfSize:16];
	cell.textLabel.textColor = [[TGTheme shared] groupedTitleColour];
	cell.textLabel.text = name.length ? name : TGStr_Premium_GiftedTitle_Someone();

	NSString *summary = TGEventsText(entry, @"text");
	cell.detailTextLabel.font = [UIFont systemFontOfSize:13];
	cell.detailTextLabel.textColor = [[TGTheme shared] secondaryTextColour];
	cell.detailTextLabel.text = [NSString stringWithFormat:@"%@ · %@",
		[TGDateUtils stringForShortTime:TGEventsInt(entry, @"date")],
		summary.length ? summary : TGStr_ChatEvents_MessageRemoved()];

	NSNumber *messageId = [self messageIdAtRow:indexPath.row];
	if (messageId && [self.selection containsObject:messageId])
		cell.accessoryType = UITableViewCellAccessoryCheckmark;
	return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
	[tableView deselectRowAtIndexPath:indexPath animated:YES];
	NSNumber *messageId = [self messageIdAtRow:indexPath.row];
	if (!messageId)
		return;
	if ([self.selection containsObject:messageId])
		[self.selection removeObject:messageId];
	else
		[self.selection addObject:messageId];
	[self updateReportButton];
	[tableView reloadRowsAtIndexPaths:@[ indexPath ]
					 withRowAnimation:UITableViewRowAnimationNone];
}

- (void)showAlertWithMessage:(NSString *)message {
	[[[TGAlertView alloc] initWithTitle:nil message:message cancelButtonTitle:TGStr_Common_OK()
						  okButtonTitle:nil
						completionBlock:nil] show];
}

- (void)reportPressed {
	if (!self.selection.count || self.chatId == 0)
		return;
	NSArray *messageIds = [NSArray arrayWithArray:self.selection];
	self.reportButton.enabled = NO;
	self.reportButton.alpha = 0.4f;

	__weak typeof(self) weakSelf = self;
	TGClient *client = [TGClient shared];
	[client reportNotSpamMessages:messageIds
						   inChat:self.chatId
					   completion:^(NSArray *succeededMessageIds) {
						   __strong typeof(weakSelf) strongSelf = weakSelf;
						   if (!strongSelf)
							   return;
						   if (succeededMessageIds.count) {
							   [strongSelf.selection removeObjectsInArray:succeededMessageIds];
							   if (strongSelf.completion)
								   strongSelf.completion(succeededMessageIds);
						   }
						   if (succeededMessageIds.count == messageIds.count) {
							   [strongSelf.navigationController popViewControllerAnimated:YES];
							   return;
						   }
						   [strongSelf updateReportButton];
						   [strongSelf.tableView reloadData];
						   [strongSelf showAlertWithMessage:
									succeededMessageIds.count
										? TGStr_ChatEvents_SomeDeletionsCouldNotBeReported()
										: TGStr_ChatEvents_DeletionsCouldNotBeReported()];
					   }];
}

@end
