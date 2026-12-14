#import "TGNotificationCatalog.h"
#import "TGSavedMessagesTagsViewController.h"
#import "TGSavedMessagesTagsListBridge.h"
#import "TGSavedMessagesTagsModels.h"
#import "TGSavedMessagesTagRow.h"
#import "TGSavedMessagesTagFields.h"
#import "TGSavedMessagesTagFilterViewController.h"
#import "TGStrings.h"
#import "TGTheme.h"
#import "TGActionSheet.h"
#import "TGAlertView.h"
#import "TGSnackbar.h"
#import "TDLib.h"
#import "TGSavedMessagesText.h"
#import "TGSettingsService.h"
#import "TGMessageService.h"

@interface TGSavedMessagesTagsViewController () <TGSavedMessagesTagsListHandler, UIAlertViewDelegate, UITextFieldDelegate>

@property (nonatomic, strong) TGSavedMessagesTagsListBridge *list;
@property (nonatomic, strong) NSArray *models;
@property (nonatomic, strong) NSMutableDictionary *labels;
@property (nonatomic, strong) TGActionSheet *currentActionSheet;
@property (nonatomic, copy) NSString *pendingRenameKey;
@property (nonatomic, strong) id savedTagsObserverToken;
@property (nonatomic, strong) id customEmojiObserverToken;
@property (nonatomic, assign) BOOL loading;

@end

@implementation TGSavedMessagesTagsViewController

- (instancetype)initWithTopicId:(int64_t)topicId {
	TGSavedMessagesTagsListBridge *list = [[TGSavedMessagesTagsListBridge alloc] init];
	self = [super initWithBridge:list];
	if (self) {
		_topicId = topicId;
		_list = list;
		list.handler = self;
		_models = @[];
		_labels = [NSMutableDictionary dictionary];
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
	self.savedTagsObserverToken = [TGSavedMessagesTagsDidChange
		observe:^(TGSavedMessagesTagsDidChangePayload *payload) {
			__strong typeof(weakSelf) strongSelf = weakSelf;
			if (!strongSelf)
				return;
			if (payload.topicId != 0 && strongSelf.topicId != 0 && payload.topicId != strongSelf.topicId)
				return;
			[strongSelf reload];
		}];
	self.customEmojiObserverToken = [TGCustomEmojiImagesDidChange observe:^{
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf refreshScreen];
	}];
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

- (void)reload {
	self.list.loadFailed = NO;
	__weak typeof(self) weakSelf = self;
	[self.list loadWithCompletion:^(NSError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (strongSelf)
			[strongSelf refreshScreen];
	}];
}

- (void)loadModelsWithCompletion:(void (^)(TGSavedMessagesTagsModels *container, NSError *error))completion {
	if (self.loading) {
		TGSavedMessagesTagsModels *container = [[TGSavedMessagesTagsModels alloc] init];
		container.models = self.models;
		completion(container, nil);
		return;
	}

	self.loading = YES;
	self.models = @[];
	self.list.models = @[];
	[self refreshScreen];

	__weak typeof(self) weakSelf = self;
	[TGMessageService savedMessagesTagsForTopic:self.topicId completion:^(NSArray<TDSavedMessagesTag *> *tags) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;

		NSMutableArray *models = [NSMutableArray arrayWithCapacity:tags.count];
		NSMutableDictionary *counts = [NSMutableDictionary dictionary];
		for (TDSavedMessagesTag *entry in tags) {
			NSString *emoji = TGSavedTagEmoji(entry);
			int64_t customEmojiId = TGSavedTagCustomEmojiId(entry);
			if (!emoji.length && !customEmojiId)
				continue;
			NSString *key = emoji.length ? emoji : [NSString stringWithFormat:@"custom:%lld", customEmojiId];
			counts[key] = @(entry.countValue);
			NSString *label = entry.label.length ? entry.label : nil;
			NSString *override = strongSelf.labels[key];
			if ([override isKindOfClass:[NSString class]])
				label = override;
			[models addObject:[TGSavedMessagesTagRow rowWithKey:key label:label customEmojiId:customEmojiId count:entry.countValue]];
		}

		[models sortUsingComparator:^NSComparisonResult(TGSavedMessagesTagRow *a, TGSavedMessagesTagRow *b) {
			NSInteger countA = [counts[a.key] integerValue];
			NSInteger countB = [counts[b.key] integerValue];
			if (countA == countB)
				return [a.key compare:b.key];
			return countA > countB ? NSOrderedAscending : NSOrderedDescending;
		}];

		strongSelf.models = [models copy];
		strongSelf.loading = NO;
		TGSavedMessagesTagsModels *container = [[TGSavedMessagesTagsModels alloc] init];
		container.models = strongSelf.models;
		completion(container, nil);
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
	[self reload];
}

#pragma mark - model helpers

- (TGSavedMessagesTagRow *)rowForKey:(NSString *)key {
	for (TGSavedMessagesTagRow *row in self.models) {
		if ([row.key isEqualToString:key])
			return row;
	}
	return nil;
}

#pragma mark - actions

- (void)selectModel:(TGSavedMessagesTagRow *)model {
	[self showActionsForTagKey:model.key];
}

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

	NSUInteger index = NSNotFound;
	for (NSUInteger i = 0; i < self.models.count; i++) {
		if ([[(TGSavedMessagesTagRow *)self.models[i] key] isEqualToString:key]) {
			index = i;
			break;
		}
	}
	UITableViewCell *cell = index == NSNotFound ? nil
		: [self.tableView cellForRowAtIndexPath:[NSIndexPath indexPathForRow:(NSInteger)index inSection:0]];
	[self.currentActionSheet tg_showFromRect:cell.frame inView:self.tableView];
}

- (void)showMessagesForTagKey:(NSString *)key {
	TGSavedMessagesTagRow *row = [self rowForKey:key];
	NSString *title = TGSavedMessagesTagTitle(row);
	TGSavedMessagesTagFilterViewController *controller = nil;
	if (row.customEmojiId)
		controller = [[TGSavedMessagesTagFilterViewController alloc] initWithTagCustomEmojiId:row.customEmojiId
																					  topicId:self.topicId
																						title:title];
	else
		controller = [[TGSavedMessagesTagFilterViewController alloc] initWithTagEmoji:key topicId:self.topicId title:title];
	[self.navigationController pushViewController:controller animated:YES];
}

- (void)askRenameForTagKey:(NSString *)key {
	if (![TGSettingsService isPremiumAccount]) {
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
		NSString *label = [self rowForKey:key].label;
		if ([label isKindOfClass:[NSString class]])
			field.text = label;
	}
	[alert show];
}

- (BOOL)textField:(UITextField *)textField
	shouldChangeCharactersInRange:(NSRange)range
				replacementString:(NSString *)string {
	NSString *current = textField.text;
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
	int64_t customEmojiId = [self rowForKey:key].customEmojiId;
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
		[strongSelf rowForKey:chosen].label = newLabel.length ? newLabel : nil;
		[strongSelf refreshScreen];
	};

	if (customEmojiId)
		[TGMessageService setSavedMessagesTagLabel:newLabel
								forCustomEmojiId:customEmojiId
									  completion:handleResult];
	else
		[TGMessageService setSavedMessagesTagLabel:newLabel forEmoji:chosen completion:handleResult];
}

@end
