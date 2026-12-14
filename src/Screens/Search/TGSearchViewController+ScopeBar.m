#import "TDError.h"
#import "TGNotificationCatalog.h"
#import "TGClient+ChatManagement.h"
#import "TGDateUtils.h"
#import "TGSearchViewController.h"
#import "TGSearchViewControllerInternal.h"
#import "TGActionSheet.h"
#import "TGActionSheetIndexBuilder.h"
#import "TGSearchCalendarViewController.h"
#import "AppDelegate.h"
#import "TGClient+Search.h"
#import "TGClient+SavedMessages.h"
#import "TGClient+Groups.h"
#import "TGCustomEmojiCache.h"
#import "TGTheme.h"
#import "TGIcons.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import <QuartzCore/QuartzCore.h>
#import "UIView+SafeTint.h"
#import "UIButton+TGScopeButtonStyle.h"
#import "TDLib.h"
#import "TGSavedMessagesText.h"
#import "TGAlertView.h"
#import "TGSettingsService.h"
#import "TGMessageService.h"
#import "TGGroupService.h"

@implementation TGSearchViewController (ScopeBar)

#pragma mark - filter bar

- (void)installFilterObservers {
	__weak typeof(self) weakSelf = self;
	self.savedTagsObserverToken = [TGSavedMessagesTagsDidChange observe:^(TGSavedMessagesTagsDidChangePayload *payload) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf loadSavedTagsIfNeeded];
	}];
	self.savedTagImagesObserverToken = [TGCustomEmojiImagesDidChange observe:^{
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf rebuildSections];
	}];
}

- (void)dealloc {
	if (self.savedTagsObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:self.savedTagsObserverToken];
	if (self.savedTagImagesObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:self.savedTagImagesObserverToken];
}

#pragma mark - sender

- (NSArray *)senderOptionTitles {
	NSMutableArray *options = [NSMutableArray arrayWithObject:TGStr_Search_SenderAnyone()];
	for (NSDictionary *person in self.senderCandidates)
		[options addObject:person[@"name"]];
	return options;
}

- (void)senderOptionsWithCompletion:(void (^)(NSArray *titles))completion {
	if (!_scopedChatId || !_scopedIsGroup) {
		completion(@[]);
		return;
	}
	if (self.senderCandidates.count) {
		completion([self senderOptionTitles]);
		return;
	}
	__weak typeof(self) weakSelf = self;
	[TGGroupService membersInGroup:_scopedChatId
						   filter:TGGroupMembersFilterRecent
						   offset:0
							limit:20
					   completion:^(NSArray *members, NSInteger totalCount, TDError *error) {
						   TGSearchViewController *strongSelf = weakSelf;
						   if (!strongSelf)
							   return;
						   if (error) {
							   [[[TGAlertView alloc] initWithTitle:@"" message:TGStr_Login_UnknownError() delegate:nil cancelButtonTitle:TGStr_Common_OK() otherButtonTitles:nil] show];
							   completion(@[]);
							   return;
						   }
						   NSMutableArray *people = [NSMutableArray array];
						   for (NSDictionary *member in members) {
							   if (![member isKindOfClass:NSDictionary.class])
								   continue;
							   int64_t userId = [member[@"id"] longLongValue];
							   NSString *name = [member[@"name"] isKindOfClass:NSString.class]
								   ? member[@"name"]
								   : nil;
							   if (!userId || !name.length)
								   continue;
							   [people addObject:@{@"userId" : @(userId),
								   @"name" : name}];
							   if (people.count >= 12)
								   break;
						   }
						   strongSelf.senderCandidates = people;
						   completion([strongSelf senderOptionTitles]);
					   }];
}

- (void)applySender:(int64_t)userId name:(NSString *)name {
	_senderUserId = userId;
	_senderName = userId ? name : nil;
	[self rebuildSections];
	[self restartSearch];
}

- (void)leaveScope {
	[self leaveChatScope];
}

#pragma mark - chat scope

- (void)enterChatScope:(int64_t)chatId title:(NSString *)title isGroup:(BOOL)isGroup {
	_scopedChatId = chatId;
	_scopedChatTitle = title.length ? title : TGStr_ChatList_UnnamedChat();
	_scopedIsGroup = isGroup;
	_scope = 0;
	_tagEmoji = nil;
	_tagCustomEmojiId = 0;
	_senderUserId = 0;
	_senderName = nil;
	self.senderCandidates = @[];
	[self loadSavedTagsIfNeeded];
	[self loadLiveLocations];
	[self focusSearchField];
	[self restartSearch];
	[self rebuildSections];
}

- (void)leaveChatScope {
	if (!_scopedChatId)
		return;
	_scopedChatId = 0;
	_scopedChatTitle = nil;
	_scopedIsGroup = NO;
	_tagEmoji = nil;
	_tagCustomEmojiId = 0;
	_senderUserId = 0;
	_senderName = nil;
	self.senderCandidates = @[];
	self.savedTags = nil;
	self.liveLocations = @[];
	[self restartSearch];
	[self rebuildSections];
}

- (void)loadLiveLocations {
	self.liveLocations = @[];
	int64_t chatId = _scopedChatId;
	if (!chatId)
		return;
	__weak typeof(self) weakSelf = self;
	[TGMessageService recentLocationMessagesInChat:chatId
										  limit:10
									 completion:^(NSArray *messages) {
										 TGSearchViewController *strongSelf = weakSelf;
										 if (!strongSelf || strongSelf->_scopedChatId != chatId)
											 return;
										 strongSelf.liveLocations = [strongSelf rowsForMessages:messages inChat:YES saved:NO];
										 if (![strongSelf hasActiveQuery])
											 [strongSelf rebuildSections];
									 }];
}

#pragma mark - jumping to a day

- (void)openCalendarForChat:(int64_t)chatId title:(NSString *)title isGroup:(BOOL)isGroup {
	if (!chatId)
		return;
	TGSearchCalendarViewController *calendar =
		[[TGSearchCalendarViewController alloc] initWithStyle:UITableViewStylePlain];
	calendar.chatId = chatId;
	calendar.chatTitle = title;
	NSString *scopeFilter = [[self class] filterForScope:_scope];
	BOOL scoped = _scopedChatId == chatId && scopeFilter != nil;
	calendar.calendarFilterName = scoped ? scopeFilter : @"searchMessagesFilterPhotoAndVideo";
	calendar.positionsFilterName = scoped ? scopeFilter : @"searchMessagesFilterEmpty";

	NSString *name = title;
	__weak typeof(self) weakSelf = self;
	calendar.onPickDate = ^(NSInteger date) {
		TGSearchViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf jumpToDate:date chat:chatId title:name isGroup:isGroup];
	};
	[self.view endEditing:YES];
	[self.navigationController pushViewController:calendar animated:YES];
}

- (void)jumpToDate:(NSInteger)date chat:(int64_t)chatId title:(NSString *)title
		   isGroup:(BOOL)isGroup {
	__weak typeof(self) weakSelf = self;
	void (^jump)(int64_t, TDError *) = ^(int64_t messageId, TDError *error) {
		TGSearchViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf.navigationController popToViewController:strongSelf animated:YES];
		if (error)
			return;
		NSString *label = [TGDateUtils stringForFullDate:(int)date];
		[strongSelf anchorChat:chatId title:title isGroup:isGroup atMessage:messageId label:label];
	};
	[TGMessageService messageInChat:chatId closestToDate:(date + 86399) completion:jump];
}

- (void)anchorChat:(int64_t)chatId title:(NSString *)title isGroup:(BOOL)isGroup
		 atMessage:(int64_t)messageId
			 label:(NSString *)label {
	if (_scopedChatId != chatId)
		[self enterChatScope:chatId title:title isGroup:isGroup];

	_generation++;
	_pending = 1;
	_debouncing = NO;
	_loadingMore = NO;
	_query = @"";
	[self setSearchText:@""];
	self.messageHits = @[];
	self.globalHits = @[];
	self.hashtagHits = @[];
	_messagesOffset = @"";
	_messagesFromId = messageId;
	_dateAnchored = YES;
	_anchorLabel = label;
	[self.view endEditing:YES];
	[self rebuildSections];
	[self loadChatMessagesPage:@"" generation:_generation];
}

- (void)restartSearch {
	_generation++;
	_pending = 0;
	_debouncing = NO;
	_loadingMore = NO;
	_dateAnchored = NO;
	_anchorLabel = nil;
	_messagesOffset = @"";
	_messagesFromId = 0;
	self.messageHits = @[];
	self.globalHits = @[];
	self.hashtagHits = @[];
	[self runLocalSearch];
	if (![self hasActiveQuery])
		return;
	[self runServerSearch:_query generation:_generation];
}

#pragma mark - saved messages tags

- (BOOL)scopeIsSavedMessages {
	int64_t saved = [TGSettingsService savedMessagesChatId];
	return saved != 0 && _scopedChatId == saved;
}

- (void)loadSavedTagsIfNeeded {
	if (![self scopeIsSavedMessages]) {
		self.savedTags = nil;
		[self rebuildSections];
		return;
	}
	__weak typeof(self) weakSelf = self;
	[TGMessageService savedMessagesTagsForTopic:0 completion:^(NSArray<TDSavedMessagesTag *> *tags) {
		TGSearchViewController *strongSelf = weakSelf;
		if (!strongSelf || ![strongSelf scopeIsSavedMessages])
			return;
		NSMutableArray *clean = [NSMutableArray array];
		for (TDSavedMessagesTag *tag in tags) {
			if (!TGSavedTagEmoji(tag).length && !TGSavedTagCustomEmojiId(tag))
				continue;
			[clean addObject:tag];
		}
		strongSelf.savedTags = clean;
		[strongSelf rebuildSections];
	}];
}

- (BOOL)tagIsSelected:(TDSavedMessagesTag *)tag {
	int64_t customEmojiId = TGSavedTagCustomEmojiId(tag);
	if (customEmojiId)
		return _tagCustomEmojiId == customEmojiId;
	return [_tagEmoji isEqualToString:TGSavedTagEmoji(tag)];
}

- (void)selectTag:(NSInteger)value {
	if (value < 0 || value >= (NSInteger)self.savedTags.count)
		return;
	TDSavedMessagesTag *tag = self.savedTags[(NSUInteger)value];
	int64_t customEmojiId = TGSavedTagCustomEmojiId(tag);
	if (customEmojiId) {
		_tagCustomEmojiId = (_tagCustomEmojiId == customEmojiId) ? 0 : customEmojiId;
		_tagEmoji = nil;
	} else {
		NSString *emoji = TGSavedTagEmoji(tag);
		_tagEmoji = [_tagEmoji isEqualToString:emoji] ? nil : emoji;
		_tagCustomEmojiId = 0;
	}
	[self rebuildSections];
	[self restartSearch];
}

- (void)selectChatType:(NSInteger)value {
	if (value == _chatTypeIndex)
		return;
	_chatTypeIndex = value;
	[self rebuildSections];
	[self restartSearch];
}

- (void)loadTaggedSavedMessagesPage:(NSString *)query generation:(NSUInteger)generation {
	__weak typeof(self) weakSelf = self;
	[TGMessageService searchSavedMessagesWithQuery:query
										   tagEmoji:_tagEmoji
								   tagCustomEmojiId:_tagCustomEmojiId
											topicId:0
									  fromMessageId:_messagesFromId
											  limit:40
										 completion:^(NSArray<TDMessage *> *messages, int64_t nextFromMessageId) {
											 TGSearchViewController *strongSelf = weakSelf;
											 if (!strongSelf || generation != strongSelf->_generation)
												 return;
											 [strongSelf appendMessageRows:[strongSelf rowsForMessages:[TGClient presentationsOfMessages:messages] inChat:YES saved:YES]];
											 strongSelf->_messagesFromId = nextFromMessageId;
											 if (messages.count < 40)
												 strongSelf->_messagesFromId = 0;
											 strongSelf->_loadingMore = NO;
											 if (strongSelf->_pending > 0)
												 strongSelf->_pending--;
											 [strongSelf rebuildSections];
										 }];
}

@end
