#import "TGSavedMessagesDataSourceInternal.h"

#import "TGChatViewController.h"
#import "TGSavedMessagesViewController.h"
#import "TGClient.h"
#import "TGClient+ChatManagement.h"
#import "TGClient+Search.h"
#import "TGLocalization.h"
#import "TGMediaViewController.h"
#import "TGSavedMessagesText.h"
#import "TGStrings.h"
#import "RootViewController.h"
#import "TGSettingsService.h"
#import "TGMessageService.h"

static NSInteger TGSavedMediaScopeForSavedScope(NSInteger savedScope) {
	switch (savedScope) {
		case 0:
		case 1:
			return TGMediaScopeMedia;
		case 2:
			return TGMediaScopeFiles;
		case 3:
			return TGMediaScopeMusic;
		case 4:
			return TGMediaScopeLinks;
	}
	return TGMediaScopeMedia;
}

@implementation TGSavedMessagesDataSource (Messages)

- (void)reloadMessages {
	int64_t chatId = [TGSettingsService savedMessagesChatId];
	if (!chatId) {
		self.messageHits = @[];
		self.messagesLoadedOnce = YES;
		self.messagesCanLoadMore = NO;
		self.messagesNextId = 0;
		[self redraw];
		return;
	}

	self.messagesLoading = YES;
	self.messagesCanLoadMore = NO;
	self.messagesNextId = 0;
	[self redraw];

	NSUInteger token = ++self.searchToken;
	__weak typeof(self) weakSelf = self;
	[TGMessageService searchMessagesInChat:chatId
									  query:self.query
							   senderUserId:0
									 filter:TGSavedFilterForScope(kSavedScopeChats)
							  fromMessageId:0
									  limit:kSavedMessagePage
								 completion:^(NSArray *messages, int64_t next, NSInteger total) {
		TGSavedMessagesDataSource *strongSelf = weakSelf;
		if (!strongSelf || token != strongSelf.searchToken)
			return;
		strongSelf.messagesLoading = NO;
		strongSelf.messagesLoadedOnce = YES;
		strongSelf.messageHits = messages;
		strongSelf.messagesNextId = next;
		strongSelf.messagesCanLoadMore = next != 0;
		[strongSelf redraw];
	}];
}

- (void)loadMoreMessages {
	if (self.messagesLoading || !self.messagesCanLoadMore || !self.messagesNextId)
		return;

	int64_t chatId = [TGSettingsService savedMessagesChatId];
	if (!chatId) {
		self.messagesCanLoadMore = NO;
		return;
	}

	self.messagesLoading = YES;
	NSUInteger token = self.searchToken;
	int64_t fromMessageId = self.messagesNextId;
	__weak typeof(self) weakSelf = self;
	[TGMessageService searchMessagesInChat:chatId
									  query:self.query
							   senderUserId:0
									 filter:TGSavedFilterForScope(kSavedScopeChats)
							  fromMessageId:fromMessageId
									  limit:kSavedMessagePage
								 completion:^(NSArray *messages, int64_t next, NSInteger total) {
		TGSavedMessagesDataSource *strongSelf = weakSelf;
		if (!strongSelf || token != strongSelf.searchToken)
			return;
		strongSelf.messagesLoading = NO;
		NSArray *appended = messages;
		if (appended.count)
			strongSelf.messageHits = [strongSelf.messageHits arrayByAddingObjectsFromArray:appended];
		strongSelf.messagesNextId = next;
		strongSelf.messagesCanLoadMore = next != 0;
		[strongSelf redraw];
	}];
}

- (void)reloadForScope {
	if (!self.query.length) {
		[self applyCachedTopics];
		return;
	}
	[self reloadMessages];
}

- (void)selectScope:(NSInteger)scope {
	if (self.reordering || scope == kSavedScopeChats)
		return;
	[self openSharedMediaForScope:scope];
}

- (void)openSharedMediaForScope:(NSInteger)savedScope {
	int64_t chatId = [TGSettingsService savedMessagesChatId];
	UINavigationController *navigation = self.controller.navigationController;
	if (!chatId || !navigation)
		return;

	TGMediaViewController *media = [[TGMediaViewController alloc] initWithChatId:chatId];
	media.initialScope = TGSavedMediaScopeForSavedScope(savedScope);
	media.chatTitle = TGStr_Settings_SavedMessages();
	[navigation pushViewController:media animated:YES];
}

- (void)openMessageWithId:(int64_t)messageId {
	int64_t chatId = [TGSettingsService savedMessagesChatId];
	if (!chatId)
		return;

	TGChatViewController *vc = [[TGChatViewController alloc] init];
	vc.chatId = chatId;
	vc.chatTitle = TGStr_Settings_SavedMessages();
	vc.focusMessageId = messageId;
	[self presentSavedChat:vc];
}

- (void)presentSavedChat:(UIViewController *)controller {
	if (![RootViewController isSplitLayoutActive] || ![RootViewController presentInDetail:controller])
		[self.controller.navigationController pushViewController:controller animated:YES];
}

@end
