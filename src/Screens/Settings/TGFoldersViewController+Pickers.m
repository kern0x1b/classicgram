#import "TGFoldersViewController.h"
#import "TGFolderChatPickerViewController.h"
#import "TGFolderIconViewController.h"
#import "TGStringTruncation.h"
#import "TGFoldersInternal.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGClient+ChatList.h"
#import "TGTheme.h"
#import "TGIcons.h"

@implementation TGFoldersViewController (Pickers)

#pragma mark - chat picker

- (void)pushPickerForKey:(NSString *)key title:(NSString *)title {
	__weak typeof(self) weakSelf = self;
	TGFolderChatPickerViewController *picker = [[TGFolderChatPickerViewController alloc]
			initWithTitle:title
				selection:self.draft[key]
					limit:self.chosenChatLimit
			   fixedChats:nil
			   completion:^(NSArray *chatIds) {
				   TGFoldersViewController *strongSelf = weakSelf;
				   if (!strongSelf)
					   return;
				   strongSelf.draft[key] = [chatIds mutableCopy];
				   [strongSelf.tableView reloadData];
				   [strongSelf refreshDefaultIcon];
			   }];
	[self.navigationController pushViewController:picker animated:YES];
}

- (void)pushChatPickerWithFixedChats:(NSArray *)chats
							selected:(NSArray *)selectedChatIds
							   title:(NSString *)title
						  completion:(void (^)(NSArray *chatIds))completion {
	TGFolderChatPickerViewController *picker = [[TGFolderChatPickerViewController alloc]
			initWithTitle:title
				selection:selectedChatIds
					limit:0
			   fixedChats:chats
			   completion:completion];
	[self.navigationController pushViewController:picker animated:YES];
}

- (NSString *)titleForChatId:(NSNumber *)identifier {
	NSArray *pools = @[ [TGClient shared].chats ?: @[], [TGClient shared].archivedChats ?: @[] ];
	for (NSArray *pool in pools) {
		if (![pool isKindOfClass:[NSArray class]])
			continue;
		for (NSDictionary *row in pool) {
			if (![row isKindOfClass:[NSDictionary class]])
				continue;
			if ([row[@"id"] isEqual:identifier]) {
				NSString *title = row[@"title"];
				if ([title isKindOfClass:[NSString class]] && title.length)
					return title;
			}
		}
	}
	return TGStr_ChatList_UnnamedChat();
}

- (NSString *)initialsForTitle:(NSString *)title {
	if (!title.length)
		return @"#";
	return [TGSafeFirstCharacter(title) uppercaseString];
}

#pragma mark - icon picker

- (void)pushIconPicker {
	NSString *icon = self.draft[@"icon"];
	__weak typeof(self) weakSelf = self;
	TGFolderIconViewController *picker = [[TGFolderIconViewController alloc]
			initWithCurrentIcon:[icon isKindOfClass:[NSString class]] ? icon : @""
					 completion:^(NSString *iconName) {
						 TGFoldersViewController *strongSelf = weakSelf;
						 if (!strongSelf)
							 return;
						 strongSelf.draft[@"icon"] = iconName ?: @"";
						 [strongSelf.tableView reloadData];
					 }];
	[self.navigationController pushViewController:picker animated:YES];
}

#pragma mark - tag colour

- (NSInteger)draftColourId {
	NSNumber *value = self.draft[@"colorId"];
	if (![value isKindOfClass:[NSNumber class]])
		return -1;
	NSInteger colourId = value.integerValue;
	return (colourId >= 0 && colourId < 7) ? colourId : -1;
}

- (void)selectDraftColourId:(NSInteger)colourId {
	self.draft[@"colorId"] = @(colourId);
	[self.tableView reloadRowsAtIndexPaths:
			@[ [NSIndexPath indexPathForRow:2 inSection:0] ]
						   withRowAnimation:UITableViewRowAnimationNone];
}

@end
