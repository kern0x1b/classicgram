#import "TGChatIdPickerViewController.h"
#import "TDError.h"
#import "TGChatIdPickerScreen.h"
#import "TGTableRow.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGClient.h"
#import "TGClient+ChatList.h"
#import "TGChatListHelpers.h"

@interface TGChatIdPickerViewController () <TGChatIdPickerScreenSource> {
	NSMutableSet *_selected;
	BOOL _confirmed;
}

@end

@implementation TGChatIdPickerViewController

- (id)init {
	__block __weak TGChatIdPickerViewController *source = nil;
	self = [super initWithBuilder:^{ return TGChatIdPickerScreenBuild(source); } style:TGChatIdPickerScreenStyle()];
	if (self == nil)
		return nil;
	source = self;
	return self;
}

- (void)viewDidLoad {
	_selected = self.singleSelection
		? [NSMutableSet set]
		: [NSMutableSet setWithArray:(self.chatIds ?: @[])];
	[super viewDidLoad];

	if (!self.titles.count && self.chatIds.count) {
		__weak typeof(self) weakSelf = self;
		[[TGClient shared] titlesForChatIds:self.chatIds completion:^(NSDictionary *reply, TDError *error) {
			TGChatIdPickerViewController *strongSelf = weakSelf;
			if (!strongSelf || error)
				return;
			strongSelf.titles = TGReplyDictionary(reply) ?: @{};
			[strongSelf refreshScreen];
		}];
	}
}

- (NSString *)pickerTitle {
	return self.title;
}

- (NSString *)promptText {
	return self.prompt.length ? self.prompt : nil;
}

- (NSString *)confirmButtonTitle {
	return self.confirmTitle.length ? self.confirmTitle : TGStr_Contacts_AddContact();
}

- (BOOL)showsConfirm {
	return !self.singleSelection;
}

- (BOOL)canConfirm {
	return !_confirmed;
}

- (NSArray *)chatRows {
	__weak typeof(self) weakSelf = self;
	NSMutableArray *rows = [NSMutableArray array];
	for (NSNumber *key in (self.chatIds ?: @[])) {
		int64_t chatId = [key longLongValue];
		NSString *title = TGReplyString(self.titles[key]);
		if (!title.length)
			title = [[TGClient shared] cachedTitleForChatId:chatId];
		NSString *shownTitle = title.length ? title : TGStr_ChatList_UnnamedChat();
		TGTableRow *row = [TGTableRow chatAvatarRowWithIdentifier:[NSString stringWithFormat:@"chat.%lld", chatId]
															title:shownTitle
														 subtitle:nil
														   chatId:chatId
														   action:^{ [weakSelf pickChat:key]; }];
		[rows addObject:[row checkedWhen:[_selected containsObject:key]]];
	}
	return rows;
}

- (void)pickChat:(NSNumber *)key {
	if (self.singleSelection) {
		[_selected removeAllObjects];
		[_selected addObject:key];
		[self confirm];
		return;
	}
	if ([_selected containsObject:key])
		[_selected removeObject:key];
	else
		[_selected addObject:key];
	[self refreshScreen];
}

- (void)confirm {
	if (_confirmed)
		return;
	_confirmed = YES;
	[self refreshScreen];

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
