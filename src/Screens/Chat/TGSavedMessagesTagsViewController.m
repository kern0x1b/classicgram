#import "TGClient+ChatManagement.h"
#import "TGSavedMessagesTagsViewController.h"
#import "TGSavedMessagesTagsScreen.h"
#import "TGSavedMessagesTagData.h"
#import "TGSavedMessagesTagFilterViewController.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGClient.h"
#import "TGClient+SavedMessages.h"
#import "TGClient+Premium.h"
#import "TGTheme.h"
#import "TGActionSheet.h"
#import "TGAlertView.h"
#import "TGSnackbar.h"
#import "TGCustomEmojiCache.h"
#import "TGFlattenSavedMessages.h"
#import "TGTableRow.h"

static const CGFloat kTagsRowHeight = 51.0f;

static NSString *TGTagsCountString(NSInteger count) {
	if (count < 1000)
		return [NSString stringWithFormat:@"%d", (int)count];
	if (count < 1000000)
		return [NSString stringWithFormat:@"%dK", (int)(count / 1000)];
	return [NSString stringWithFormat:@"%dM", (int)(count / 1000000)];
}

#pragma mark - the screen

@interface TGSavedMessagesTagsViewController () <TGSavedMessagesTagsScreenSource, UIAlertViewDelegate, UITextFieldDelegate>

@property (nonatomic, strong) NSMutableArray *tags;
@property (nonatomic, strong) NSMutableDictionary *counts;
@property (nonatomic, strong) NSMutableDictionary *labels;
@property (nonatomic, strong) NSMutableDictionary *customEmojiIds;
@property (nonatomic, strong) TGActionSheet *currentActionSheet;
@property (nonatomic, copy) NSString *pendingRenameKey;
@property (nonatomic, strong) id savedTagsObserverToken;
@property (nonatomic, strong) id customEmojiObserverToken;

@property (nonatomic, assign) BOOL loading;

@end

@implementation TGSavedMessagesTagsViewController

- (instancetype)initWithTopicId:(int64_t)topicId {
	__block __weak TGSavedMessagesTagsViewController *source = nil;
	self = [super initWithBuilder:^{ return TGSavedMessagesTagsScreenBuild(source); } style:TGSavedMessagesTagsScreenStyle()];
	if (self) {
		source = self;
		_topicId = topicId;
		_tags = [NSMutableArray array];
		_counts = [NSMutableDictionary dictionary];
		_labels = [NSMutableDictionary dictionary];
		_customEmojiIds = [NSMutableDictionary dictionary];
	}
	return self;
}

- (void)dealloc {
	if (_savedTagsObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:_savedTagsObserverToken];
	if (_customEmojiObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:_customEmojiObserverToken];
}

#pragma mark - view

- (void)viewDidLoad {
	[super viewDidLoad];

	[[TGTheme shared] styleNavigationBar:self.navigationController.navigationBar];

	__weak typeof(self) weakSelf = self;
	self.savedTagsObserverToken = [[NSNotificationCenter defaultCenter]
		addObserverForName:TGSavedMessagesTagsDidChangeNotification
					object:nil
					 queue:nil
				usingBlock:^(NSNotification *note) {
					__strong typeof(weakSelf) strongSelf = weakSelf;
					if (!strongSelf)
						return;
					int64_t changedTopicId = [note.userInfo[TGSavedMessagesTagsTopicIdKey] longLongValue];
					if (changedTopicId != 0 && strongSelf.topicId != 0 && changedTopicId != strongSelf.topicId)
						return;
					[strongSelf loadTags];
				}];
	self.customEmojiObserverToken = [[NSNotificationCenter defaultCenter]
		addObserverForName:TGCustomEmojiImagesDidChangeNotification
					object:nil
					 queue:nil
				usingBlock:^(NSNotification *note) {
					__strong typeof(weakSelf) strongSelf = weakSelf;
					if (!strongSelf)
						return;
					[strongSelf refreshScreen];
				}];

	[self loadTags];
}

- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	[[TGTheme shared] styleNavigationBar:self.navigationController.navigationBar];
}

- (void)viewWillDisappear:(BOOL)animated {
	[super viewWillDisappear:animated];
	if (self.currentActionSheet) {
		TGActionSheet *sheet = self.currentActionSheet;
		[sheet dismissWithClickedButtonIndex:sheet.cancelButtonIndex animated:NO];
		self.currentActionSheet = nil;
	}
}

#pragma mark - loading

- (void)loadTags {
	if (self.loading)
		return;

	[self.tags removeAllObjects];
	[self.counts removeAllObjects];
	[self.labels removeAllObjects];
	[self.customEmojiIds removeAllObjects];
	self.loading = YES;
	[self refreshScreen];

	__weak typeof(self) weakSelf = self;
	[[TGClient shared] savedMessagesTagsForTopic:self.topicId completion:^(NSArray *tags) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		for (NSDictionary *entry in tags) {
			if (![entry isKindOfClass:[NSDictionary class]])
				continue;
			NSDictionary *tag = [entry[@"tag"] isKindOfClass:[NSDictionary class]] ? entry[@"tag"] : nil;
			NSString *emoji = [tag[@"emoji"] isKindOfClass:[NSString class]] ? tag[@"emoji"] : nil;
			NSNumber *customEmojiId = emoji.length ? nil : TGSavedTagCustomEmojiId(tag);
			if (!emoji.length && !customEmojiId)
				continue;
			NSString *key = emoji.length ? emoji
				: [NSString stringWithFormat:@"custom:%lld", [customEmojiId longLongValue]];
			NSInteger count = [entry[@"count"] integerValue];
			strongSelf.counts[key] = @(count);
			[strongSelf.tags addObject:key];
			if (customEmojiId)
				strongSelf.customEmojiIds[key] = customEmojiId;
			NSString *label = [entry[@"label"] isKindOfClass:[NSString class]] ? entry[@"label"] : nil;
			if (label.length)
				strongSelf.labels[key] = label;
		}

		NSMutableDictionary *counts = strongSelf.counts;
		[strongSelf.tags sortUsingComparator:^NSComparisonResult(NSString *a, NSString *b) {
			NSInteger countA = [counts[a] integerValue];
			NSInteger countB = [counts[b] integerValue];
			if (countA == countB)
				return [a compare:b];
			return countA > countB ? NSOrderedAscending : NSOrderedDescending;
		}];

		strongSelf.loading = NO;
		[strongSelf refreshScreen];
	}];
}

#pragma mark - screen source

- (NSString *)screenTitle {
	return self.topicTitle.length ? self.topicTitle : TGStr_SavedMessagesTags_Tags();
}

- (BOOL)isLoading {
	return self.loading;
}

- (void)reloadTags {
	[self loadTags];
}

#pragma mark - model helpers

- (NSString *)titleForTagKey:(NSString *)key {
	NSString *label = self.labels[key];
	if ([label isKindOfClass:[NSString class]] && label.length)
		return label;
	if (self.customEmojiIds[key])
		return TGStr_VoiceOver_MessageSelectionButtonTag();
	return key;
}

- (NSArray *)tagRows {
	NSMutableArray *rows = [NSMutableArray arrayWithCapacity:self.tags.count];
	__weak typeof(self) weakSelf = self;
	for (NSString *key in self.tags) {
		NSNumber *customEmojiId = self.customEmojiIds[key];
		NSInteger count = [self.counts[key] integerValue];
		UIImage *glyphImage = nil;
		if (customEmojiId) {
			glyphImage = TGCustomEmojiCachedImage([customEmojiId longLongValue]);
			if (!glyphImage)
				TGCustomEmojiRequestImage([customEmojiId longLongValue]);
		}
		TGSavedMessagesTagData *data = [TGSavedMessagesTagData dataWithGlyph:customEmojiId ? @"" : key
																  glyphImage:glyphImage
																		title:[self titleForTagKey:key]
																	 subtitle:TGStr_ChatList_Search_Messages(count)
																		badge:TGTagsCountString(count)];
		TGTableRow *row = [TGTableRow componentRowWithIdentifier:[@"tag_" stringByAppendingString:key]
														  height:kTagsRowHeight
															data:data];
		row = [row tappedWith:^{
			[weakSelf showActionsForTagKey:key];
		}];
		[rows addObject:row];
	}
	return rows;
}

#pragma mark - actions

- (void)showActionsForTagKey:(NSString *)key {
	NSArray *actions = [NSArray arrayWithObjects:
			[[TGActionSheetAction alloc] initWithTitle:TGStr_Chat_ReactionContextMenu_FilterByTag() action:@"show"],
		[[TGActionSheetAction alloc] initWithTitle:TGStr_Chat_EditTagTitle_TitleEdit() action:@"rename"],
		[[TGActionSheetAction alloc] initWithTitle:TGStr_Common_Cancel() action:@"cancel"
											  type:TGActionSheetActionTypeCancel],
		nil];

	__weak typeof(self) weakSelf = self;
	NSString *chosen = key;
	TGActionSheet *sheet = [TGActionSheet alloc];
	sheet = [sheet initWithTitle:nil
						 actions:actions
					 actionBlock:^(id target, NSString *action) {
						 __strong typeof(weakSelf) strongSelf = weakSelf;
						 if (!strongSelf)
							 return;
						 strongSelf.currentActionSheet = nil;
						 if ([action isEqualToString:@"show"])
							 [strongSelf showMessagesForTagKey:chosen];
						 else if ([action isEqualToString:@"rename"])
							 [strongSelf askRenameForTagKey:chosen];
					 }
						  target:self];
	self.currentActionSheet = sheet;

	NSUInteger index = [self.tags indexOfObject:key];
	UITableViewCell *cell = index == NSNotFound ? nil
		: [self.tableView cellForRowAtIndexPath:[NSIndexPath indexPathForRow:(NSInteger)index inSection:0]];
	[self.currentActionSheet tg_showFromRect:cell.frame inView:self.tableView];
}

- (void)showMessagesForTagKey:(NSString *)key {
	NSString *title = [self titleForTagKey:key];
	NSNumber *customEmojiId = self.customEmojiIds[key];
	TGSavedMessagesTagFilterViewController *controller = nil;
	if (customEmojiId)
		controller = [[TGSavedMessagesTagFilterViewController alloc] initWithTagCustomEmojiId:[customEmojiId longLongValue]
																					  topicId:self.topicId
																						title:title];
	else
		controller = [[TGSavedMessagesTagFilterViewController alloc] initWithTagEmoji:key topicId:self.topicId title:title];
	[self.navigationController pushViewController:controller animated:YES];
}

- (void)askRenameForTagKey:(NSString *)key {
	if (![[TGClient shared] isPremiumAccount]) {
		UIAlertView *premiumAlert = [TGAlertView alloc];
		premiumAlert = [premiumAlert initWithTitle:nil
											message:TGStr_Chat_RenameTagRequiresPremium()
										   delegate:nil
								  cancelButtonTitle:TGStr_Common_OK()
								  otherButtonTitles:nil];
		[premiumAlert show];
		return;
	}

	self.pendingRenameKey = key;

	UIAlertView *alert = [TGAlertView alloc];
	alert = [alert initWithTitle:nil
						 message:TGStr_Chat_EditTagTitle_Text()
						delegate:self
			   cancelButtonTitle:TGStr_Common_Cancel()
			   otherButtonTitles:TGStr_Common_Done(), nil];
	if ([alert respondsToSelector:@selector(setAlertViewStyle:)]) {
		alert.alertViewStyle = UIAlertViewStylePlainTextInput;
		UITextField *field = [alert textFieldAtIndex:0];
		field.autocapitalizationType = UITextAutocapitalizationTypeSentences;
		field.delegate = self;
		NSString *label = self.labels[key];
		if ([label isKindOfClass:[NSString class]])
			field.text = label;
	}
	[alert show];
}

- (BOOL)textField:(UITextField *)textField
	shouldChangeCharactersInRange:(NSRange)range
				replacementString:(NSString *)string {
	NSString *current = textField.text ?: @"";
	if (range.location > current.length)
		return NO;
	NSString *next = [current stringByReplacingCharactersInRange:range withString:string];
	return next.length <= 12;
}

- (void)alertView:(UIAlertView *)alertView clickedButtonAtIndex:(NSInteger)buttonIndex {
	if (buttonIndex == alertView.cancelButtonIndex) {
		self.pendingRenameKey = nil;
		return;
	}

	NSString *key = self.pendingRenameKey;
	self.pendingRenameKey = nil;
	if (!key.length)
		return;

	NSString *label = @"";
	if ([alertView respondsToSelector:@selector(textFieldAtIndex:)]) {
		UITextField *field = [alertView textFieldAtIndex:0];
		if (field.text)
			label = [field.text stringByTrimmingCharactersInSet:
					[NSCharacterSet whitespaceAndNewlineCharacterSet]];
	}

	__weak typeof(self) weakSelf = self;
	NSString *chosen = key;
	NSString *newLabel = label;
	NSNumber *customEmojiId = self.customEmojiIds[key];
	void (^handleResult)(BOOL) = ^(BOOL ok) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (!ok) {
			UIView *host = strongSelf.navigationController.view ? strongSelf.navigationController.view : strongSelf.view;
			[TGSnackbar showInView:host
							  text:TGStr_Chat_CouldNotRenameTag()
						   seconds:2
						  onCommit:nil];
			return;
		}
		if (newLabel.length)
			strongSelf.labels[chosen] = newLabel;
		else
			[strongSelf.labels removeObjectForKey:chosen];
		[strongSelf refreshScreen];
	};

	if (customEmojiId)
		[[TGClient shared] setSavedMessagesTagLabel:newLabel
									forCustomEmojiId:[customEmojiId longLongValue]
										  completion:handleResult];
	else
		[[TGClient shared] setSavedMessagesTagLabel:newLabel forEmoji:chosen completion:handleResult];
}

@end
