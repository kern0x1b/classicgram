#import "TGListBackground.h"
#import "TGChatIdPickerViewController.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGClient.h"
#import "TGClient+ChatList.h"
#import "TGTheme.h"
#import "TGIcons.h"
#import "TGChatListHelpers.h"
#import "TGSimpleAvatarCache.h"

@implementation TGChatIdPickerViewController {
	NSMutableSet *_selected;
	TGSimpleAvatarCache *_avatarCache;
	UIButton *_confirmButton;
	BOOL _confirmed;
}

- (id)init {
	self = [super initWithStyle:UITableViewStyleGrouped];
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	_selected = self.singleSelection
		? [NSMutableSet set]
		: [NSMutableSet setWithArray:(self.chatIds ?: @[])];
	_avatarCache = [[TGSimpleAvatarCache alloc] initWithAvatarSide:40];
	_avatarCache.tableView = self.tableView;

	self.tableView.backgroundColor = TGGroupedListBackground();
	self.tableView.separatorColor = [[TGTheme shared] groupedSeparatorColour];
	[[TGTheme shared] styleNavigationBar:self.navigationController.navigationBar];

	if (!self.singleSelection) {
		_confirmButton = [TGIcons headerButtonWithTitle:(self.confirmTitle.length ? self.confirmTitle : TGStr_Contacts_AddContact())
													bold:YES
												  target:self
												  action:@selector(confirmTapped)];
		self.navigationItem.rightBarButtonItem =
			[[UIBarButtonItem alloc] initWithCustomView:_confirmButton];
	}

	if (!self.titles.count && self.chatIds.count) {
		__weak typeof(self) weakSelf = self;
		[[TGClient shared] titlesForChatIds:self.chatIds completion:^(NSDictionary *reply) {
			TGChatIdPickerViewController *strongSelf = weakSelf;
			if (!strongSelf)
				return;
			strongSelf.titles = TGReplyDictionary(reply) ?: @{};
			[strongSelf.tableView reloadData];
		}];
	}
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
	return self.prompt.length ? self.prompt : nil;
}

- (UIView *)tableView:(UITableView *)tableView viewForHeaderInSection:(NSInteger)section {
	NSString *title = [self tableView:tableView titleForHeaderInSection:section];
	return [[TGTheme shared] groupedHeaderViewWithTitle:title width:tableView.bounds.size.width];
}

- (CGFloat)tableView:(UITableView *)tableView heightForHeaderInSection:(NSInteger)section {
	NSString *title = [self tableView:tableView titleForHeaderInSection:section];
	return [[TGTheme shared] groupedHeaderHeightForTitle:title];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
	return (NSInteger)self.chatIds.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
	static NSString *reuse = @"TGChatIdPickerCell";
	UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:reuse];
	if (!cell)
		cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault
									  reuseIdentifier:reuse];

	NSNumber *key = self.chatIds[indexPath.row];
	NSString *title = TGReplyString(self.titles[key]);
	if (!title.length)
		title = [[TGClient shared] cachedTitleForChatId:[key longLongValue]];
	NSString *shownTitle = title.length ? title : TGStr_ChatList_UnnamedChat();
	cell.textLabel.text = shownTitle;
	cell.textLabel.textColor = [[TGTheme shared] primaryTextColour];
	cell.imageView.image = [_avatarCache avatarForChatId:[key longLongValue] title:shownTitle];
	cell.accessoryType = [_selected containsObject:key]
		? UITableViewCellAccessoryCheckmark
		: UITableViewCellAccessoryNone;
	return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
	[tableView deselectRowAtIndexPath:indexPath animated:YES];
	NSNumber *key = self.chatIds[indexPath.row];
	if (self.singleSelection) {
		[_selected removeAllObjects];
		[_selected addObject:key];
		[self confirmTapped];
		return;
	}
	if ([_selected containsObject:key])
		[_selected removeObject:key];
	else
		[_selected addObject:key];
	[tableView reloadRowsAtIndexPaths:@[ indexPath ]
					 withRowAnimation:UITableViewRowAnimationNone];
}

- (void)confirmTapped {
	if (_confirmed)
		return;
	_confirmed = YES;
	_confirmButton.enabled = NO;

	NSMutableArray *picked = [NSMutableArray array];
	for (NSNumber *key in (self.chatIds ?: @[]))
		if ([_selected containsObject:key])
			[picked addObject:key];
	void (^confirm)(NSArray *) = self.onConfirm;
	[self dismissPicker];
	if (confirm)
		confirm(picked);
}

- (void)dismissPicker {
	UINavigationController *navigation = self.navigationController;
	if (navigation.viewControllers.count > 1) {
		[navigation popViewControllerAnimated:YES];
		return;
	}
	UIViewController *presented = navigation ?: self;
	if ([presented respondsToSelector:@selector(dismissViewControllerAnimated:completion:)])
		[presented dismissViewControllerAnimated:YES completion:nil];
	else
		[presented dismissModalViewControllerAnimated:YES];
}

@end
