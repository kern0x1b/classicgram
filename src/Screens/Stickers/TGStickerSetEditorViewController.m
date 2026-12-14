#import "TGStickerSetEditorViewController.h"
#import "TGStickerSetEditorListBridge.h"
#import "TGStickerSetEditorRowModel.h"
#import "TGFriendlyError.h"
#import "TDLib.h"
#import "TGStickerCatalogService.h"
#import "TGStickerDerivation.h"
#import "TGStickerImagePreparer.h"
#import "TGStickerThumbnailCache.h"
#import "TGTheme.h"
#import "TGIcons.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGAlertView.h"
#import "TGActionSheetIndexBuilder.h"

static const NSInteger kAlertEmoji = 1;
static const NSInteger kAlertKeywords = 2;
static const NSInteger kAlertRename = 3;
static const NSInteger kAlertDeleteConfirm = 4;
static const NSInteger kAlertChooseName = 5;
static const NSInteger kAlertChooseLink = 6;

static const NSInteger kSheetNavActions = 10;
static const NSInteger kSheetStickerActions = 20;

typedef NS_ENUM(NSInteger, TGStickerAction) {
	TGStickerActionChangeEmoji,
	TGStickerActionSetKeywords,
	TGStickerActionRemove,
};

@interface TGStickerSetEditorViewController () <TGStickerSetEditorListHandler,
	UIAlertViewDelegate, UIActionSheetDelegate,
	UIImagePickerControllerDelegate, UINavigationControllerDelegate>

@property (nonatomic, strong) TGStickerSetEditorListBridge *list;
@property (nonatomic, strong) NSMutableArray *stickers;
@property (nonatomic, strong) NSString *pendingTitle;
@property (nonatomic, strong) NSString *pendingName;
@property (nonatomic, assign) BOOL busy;
@property (nonatomic, strong) NSIndexPath *actionIndexPath;
@property (nonatomic, copy) NSArray *stickerActions;
@property (nonatomic, strong) NSString *pendingStickerPath;
@property (nonatomic, assign) BOOL promptingNewStickerEmoji;
@property (nonatomic, assign) BOOL pickingThumbnail;
@property (nonatomic, assign) NSInteger navReorderIndex;
@property (nonatomic, assign) NSInteger navThumbnailIndex;
@property (nonatomic, assign) NSInteger navDeleteIndex;

@end

static BOOL TGStickerSetEditorIsPending(id item) {
	return [item isKindOfClass:TDNewSticker.class];
}

static NSString *TGStickerSetEditorPendingPath(id item) {
	return ((TDInputFileLocal *)((TDNewSticker *)item).sticker).path;
}

static long long TGStickerSetEditorFileId(id item) {
	return TGStickerSetEditorIsPending(item) ? 0 : TGStickerFileId(item);
}

@implementation TGStickerSetEditorViewController

- (NSString *)currentSetName {
	return self.set ? self.set.name : self.setInfo.name;
}

- (NSString *)currentSetTitle {
	return self.set ? self.set.title : self.setInfo.title;
}

- (BOOL)isCreated {
	return [self currentSetName].length > 0;
}

- (instancetype)init {
	TGStickerSetEditorListBridge *list = [[TGStickerSetEditorListBridge alloc] init];
	self = [super initWithBridge:list];
	if (self == nil)
		return nil;
	self.list = list;
	list.handler = self;
	self.stickers = [NSMutableArray array];
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	[[TGTheme shared] styleNavigationBar:self.navigationController.navigationBar];
}

- (void)loadModelsWithCompletion:(void (^)(NSDictionary *modelsByList, NSError *error))completion {
	if ([self isCreated] && self.set.stickers.count && self.stickers.count == 0)
		[self.stickers addObjectsFromArray:self.set.stickers];
	if ([self isCreated])
		[self refreshFromServer];
	completion(@{@"fields": [self builtFieldModels], @"stickers": [self builtStickerModels]}, nil);
}

- (NSString *)screenTitle {
	if ([self isCreated])
		return [self currentSetTitle];
	return TGStr_MediaEditor_CreateNewPack();
}

- (BOOL)showsCreate {
	return ![self isCreated];
}

- (BOOL)showsActions {
	return [self isCreated];
}

- (BOOL)canCreate {
	return !self.busy && self.stickers.count >= 1;
}

- (NSString *)stickersFooterText {
	if (self.stickers.count == 0)
		return TGStr_Stickers_NoStickersYet();
	return TGStr_Stickers_StickersFooter();
}

- (void)refreshFromServer {
	NSString *name = [self currentSetName];
	if (!name.length)
		return;
	__weak typeof(self) weakSelf = self;
	[TGStickerCatalogService stickerSetWithName:name completion:^(TDStickerSet *set) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf || !set)
			return;
		strongSelf.set = set;
		strongSelf.title = set.title;
		strongSelf.stickers = [set.stickers mutableCopy];
		[strongSelf refreshModels];
	}];
}

#pragma mark - rows

- (NSArray *)builtFieldModels {
	if (![self isCreated])
		return @[];
	TGStickerSetEditorRowModel *title = [[TGStickerSetEditorRowModel alloc] init];
	title.identifier = @"title";
	title.title = TGStr_Stickers_PackTitle();
	title.detail = [self currentSetTitle];
	TGStickerSetEditorRowModel *link = [[TGStickerSetEditorRowModel alloc] init];
	link.identifier = @"name";
	link.title = TGStr_Channel_Edit_LinkItem();
	link.detail = [NSString stringWithFormat:@"t.me/addstickers/%@", [self currentSetName] ?: @""];
	return @[title, link];
}

- (NSArray *)builtStickerModels {
	NSMutableArray *models = [[NSMutableArray alloc] init];
	for (id item in self.stickers) {
		TGStickerSetEditorRowModel *model = [[TGStickerSetEditorRowModel alloc] init];
		model.isSticker = YES;
		if (TGStickerSetEditorIsPending(item)) {
			model.emoji = ((TDNewSticker *)item).emojis;
			model.pending = YES;
			model.path = TGStickerSetEditorPendingPath(item);
			model.identifier = [@"pending." stringByAppendingString:model.path ?: @""];
		} else {
			model.emoji = ((TDSticker *)item).emoji;
			model.uniqueId = TGStickerPreviewUniqueId(item);
			model.thumbFileId = TGStickerPreviewFileId(item);
			model.identifier = [@"sticker." stringByAppendingString:model.uniqueId ?: @""];
		}
		[models addObject:model];
	}
	TGStickerSetEditorRowModel *add = [[TGStickerSetEditorRowModel alloc] init];
	add.identifier = @"add";
	add.isAdd = YES;
	[models addObject:add];
	return models;
}

- (NSInteger)stickerIndexForModel:(TGStickerSetEditorRowModel *)model {
	if (!model.isSticker)
		return NSNotFound;
	for (NSUInteger index = 0; index < self.stickers.count; index++) {
		id item = self.stickers[index];
		NSString *identifier = TGStickerSetEditorIsPending(item)
			? [@"pending." stringByAppendingString:TGStickerSetEditorPendingPath(item)]
			: [@"sticker." stringByAppendingString:TGStickerPreviewUniqueId(item) ?: @""];
		if ([identifier isEqualToString:model.identifier])
			return (NSInteger)index;
	}
	return NSNotFound;
}

- (void)refreshModels {
	self.list.fieldsModels = [self builtFieldModels];
	self.list.stickersModels = [self builtStickerModels];
	[self refreshScreen];
}

- (void)selectFieldsModel:(TGStickerSetEditorRowModel *)model {
	(void)model;
}

- (void)selectStickersModel:(TGStickerSetEditorRowModel *)model {
	if (model.isAdd) {
		[self addStickerTapped];
		return;
	}
	NSInteger index = [self stickerIndexForModel:model];
	if (index == NSNotFound)
		return;
	[self stickerRowTappedAtIndexPath:[NSIndexPath indexPathForRow:index inSection:1]];
}

- (void)move:(NSInteger)from to:(NSInteger)to {
	NSInteger count = (NSInteger)self.stickers.count;
	if (from < 0 || from >= count || TGStickerSetEditorIsPending(self.stickers[from])) {
		dispatch_async(dispatch_get_main_queue(), ^{
			[self refreshModels];
		});
		return;
	}
	if (to >= count)
		to = count - 1;
	id moved = self.stickers[from];
	[self.stickers removeObjectAtIndex:from];
	[self.stickers insertObject:moved atIndex:to];

	long long fileId = TGStickerSetEditorFileId(moved);
	__weak typeof(self) weakSelf = self;
	[TGStickerCatalogService setPosition:to forStickerWithFileId:fileId completion:^(TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf || !error)
			return;
		[strongSelf showAlertWithTitle:TGStr_Stickers_CouldNotReorder() message:nil];
		[strongSelf refreshFromServer];
	}];
}

#pragma mark - creating

- (void)createTapped {
	if (self.busy || self.stickers.count == 0)
		return;
	[self promptChooseName];
}

- (void)promptChooseName {
	UIAlertView *alert = [[TGAlertView alloc]
			initWithTitle:TGStr_ImportStickerPack_ChooseName()
				  message:TGStr_ImportStickerPack_ChooseNameDescription()
				 delegate:self
		cancelButtonTitle:TGStr_Common_Cancel()
		otherButtonTitles:TGStr_Common_OK(), nil];
	alert.alertViewStyle = UIAlertViewStylePlainTextInput;
	[alert textFieldAtIndex:0].text = self.pendingTitle;
	[alert textFieldAtIndex:0].placeholder = TGStr_ImportStickerPack_NamePlaceholder();
	alert.tag = kAlertChooseName;
	[alert show];
}

- (void)promptChooseLink {
	UIAlertView *alert = [[TGAlertView alloc]
			initWithTitle:TGStr_ImportStickerPack_ChooseLink()
				  message:TGStr_ImportStickerPack_ChooseLinkDescription()
				 delegate:self
		cancelButtonTitle:TGStr_Common_Cancel()
		otherButtonTitles:TGStr_Common_OK(), nil];
	alert.alertViewStyle = UIAlertViewStylePlainTextInput;
	[alert textFieldAtIndex:0].text = self.pendingName;
	alert.tag = kAlertChooseLink;
	[alert show];
}

- (void)finishCreatingWithTitle:(NSString *)title name:(NSString *)name {
	if (self.busy || self.stickers.count == 0)
		return;
	NSArray *pendingStickers = [self.stickers copy];
	for (id pending in pendingStickers) {
		if (![TGStickerSetEditorPendingPath(pending) length])
			return;
	}

	self.busy = YES;
	[self refreshModels];
	__weak typeof(self) weakSelf = self;
	[TGStickerCatalogService createStickerSetForUser:self.userId
							  title:title
							   name:name
						   stickers:pendingStickers
						 completion:^(TDStickerSet *set, TDError *error) {
							 __strong typeof(weakSelf) strongSelf = weakSelf;
							 if (!strongSelf)
								 return;
							 strongSelf.busy = NO;
							 if (!set) {
								 [strongSelf refreshModels];
								 NSString *failed = TGStr_Stickers_CouldNotCreate();
								 [strongSelf showAlertWithTitle:failed message:TGFriendlyErrorText(error.message, nil)];
								 return;
							 }
							 for (id pending in pendingStickers)
								 [[NSFileManager defaultManager] removeItemAtPath:TGStickerSetEditorPendingPath(pending) error:NULL];
							 strongSelf.pendingTitle = nil;
							 strongSelf.pendingName = nil;
							 strongSelf.set = set;
							 strongSelf.title = set.title;
							 strongSelf.stickers = [set.stickers mutableCopy];
							 [strongSelf refreshModels];
						 }];
}

#pragma mark - actions sheet (nav bar)

- (NSInteger)reorderEligibleCount {
	NSInteger count = 0;
	for (id sticker in self.stickers)
		if (!TGStickerSetEditorIsPending(sticker))
			count++;
	return count;
}

- (void)actionsTapped {
	NSMutableArray *titles = [NSMutableArray array];

	self.navReorderIndex = [self reorderEligibleCount] > 1 ? (NSInteger)titles.count : -1;
	if (self.navReorderIndex >= 0)
		[titles addObject:TGStr_StickerPack_Reorder()];

	self.navThumbnailIndex = (NSInteger)titles.count;
	[titles addObject:TGStr_Stickers_SetThumbnail()];

	[titles addObject:TGStr_PeerInfo_Gifts_RenameCollection()];

	self.navDeleteIndex = (NSInteger)titles.count;
	[titles addObject:TGStr_StickerPack_Delete_Title()];

	NSInteger cancelIndex;
	UIActionSheet *sheet = [TGActionSheetIndexBuilder
				sheetWithTitle:nil
					  delegate:self
				   otherTitles:titles
			  destructiveIndex:self.navDeleteIndex
				   cancelTitle:TGStr_Common_Cancel()
		destructiveButtonIndex:NULL
			 cancelButtonIndex:&cancelIndex];
	sheet.tag = kSheetNavActions;
	[self showSheet:sheet];
}

- (void)beginReordering {
	self.tableView.editing = YES;
	self.navigationItem.rightBarButtonItem = [TGIcons headerBarButtonItemWithTitle:TGStr_Common_Done() bold:YES
		target:self action:@selector(finishReordering)];
}

- (void)finishReordering {
	self.tableView.editing = NO;
}

- (void)promptRename {
	UIAlertView *alert = [TGAlertView alloc];
	alert = [alert initWithTitle:TGStr_PeerInfo_Gifts_RenameCollection()
						 message:nil
						delegate:self
			   cancelButtonTitle:TGStr_Common_Cancel()
			   otherButtonTitles:TGStr_Common_OK(), nil];
	alert.alertViewStyle = UIAlertViewStylePlainTextInput;
	[alert textFieldAtIndex:0].text = [self currentSetTitle];
	alert.tag = kAlertRename;
	[alert show];
}

- (void)promptDelete {
	TGAlertView *alert = [[TGAlertView alloc]
			initWithTitle:TGStr_StickerPack_Delete_Title()
				  message:TGStr_StickerPack_Delete_Text()
				 delegate:self
		cancelButtonTitle:TGStr_Common_Cancel()
		otherButtonTitles:TGStr_Common_Delete(), nil];
	alert.tag = kAlertDeleteConfirm;
	[alert show];
}

#pragma mark - stickers

- (void)addStickerTapped {
	if (![UIImagePickerController isSourceTypeAvailable:UIImagePickerControllerSourceTypePhotoLibrary])
		return;
	self.pickingThumbnail = NO;
	[self.view endEditing:YES];
	UIImagePickerController *picker = [[UIImagePickerController alloc] init];
	picker.sourceType = UIImagePickerControllerSourceTypePhotoLibrary;
	picker.delegate = self;
	picker.allowsEditing = YES;
	[self presentViewController:picker animated:YES completion:nil];
}

- (void)pickThumbnailTapped {
	if (![self isCreated] || ![UIImagePickerController isSourceTypeAvailable:UIImagePickerControllerSourceTypePhotoLibrary])
		return;
	self.pickingThumbnail = YES;
	[self.view endEditing:YES];
	UIImagePickerController *picker = [[UIImagePickerController alloc] init];
	picker.sourceType = UIImagePickerControllerSourceTypePhotoLibrary;
	picker.delegate = self;
	picker.allowsEditing = YES;
	[self presentViewController:picker animated:YES completion:nil];
}

- (void)imagePickerController:(UIImagePickerController *)picker didFinishPickingMediaWithInfo:(NSDictionary *)info {
	UIImage *image = info[UIImagePickerControllerEditedImage] ?: info[UIImagePickerControllerOriginalImage];
	[picker dismissViewControllerAnimated:YES completion:nil];
	if (!image) {
		self.pickingThumbnail = NO;
		return;
	}

	BOOL forThumbnail = self.pickingThumbnail;
	self.pickingThumbnail = NO;
	__weak typeof(self) weakSelf = self;
	dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
		NSError *error = nil;
		NSString *path = [TGStickerImagePreparer stickerFilePathFromImage:image error:&error];
		dispatch_async(dispatch_get_main_queue(), ^{
			__strong typeof(weakSelf) strongSelf = weakSelf;
			if (!strongSelf)
				return;
			if (!path) {
				[strongSelf showAlertWithTitle:TGStr_Stickers_CouldNotPrepareImage()
									   message:error.localizedDescription];
				return;
			}
			if (forThumbnail) {
				[strongSelf applyThumbnailAtPath:path];
				return;
			}
			[strongSelf promptEmojiForNewStickerAtPath:path];
		});
	});
}

- (void)applyThumbnailAtPath:(NSString *)path {
	NSString *name = [self currentSetName];
	if (!name.length) {
		[[NSFileManager defaultManager] removeItemAtPath:path error:NULL];
		return;
	}
	__weak typeof(self) weakSelf = self;
	[TGStickerCatalogService setThumbnailForStickerSetNamed:name
									userId:self.userId
									atPath:path
								completion:^(TDError *error) {
									[[NSFileManager defaultManager] removeItemAtPath:path error:NULL];
									__strong typeof(weakSelf) strongSelf = weakSelf;
									if (!strongSelf || !error)
										return;
									NSString *failed = TGStr_Stickers_CouldNotSetThumbnail();
									[strongSelf showAlertWithTitle:failed message:TGFriendlyErrorText(error.message, nil)];
								}];
}

- (void)imagePickerControllerDidCancel:(UIImagePickerController *)picker {
	[picker dismissViewControllerAnimated:YES completion:nil];
}

- (void)promptEmojiForNewStickerAtPath:(NSString *)path {
	self.pendingStickerPath = path;
	self.promptingNewStickerEmoji = YES;
	UIAlertView *alert = [[TGAlertView alloc]
			initWithTitle:TGStr_Stickers_PickEmojiTitle()
				  message:TGStr_Stickers_PickEmojiMessage()
				 delegate:self
		cancelButtonTitle:TGStr_Common_Cancel()
		otherButtonTitles:TGStr_Common_OK(), nil];
	alert.alertViewStyle = UIAlertViewStylePlainTextInput;
	[alert textFieldAtIndex:0].text = @"🙂";
	alert.tag = kAlertEmoji;
	[alert show];
}

- (void)addPendingSticker:(NSString *)path emoji:(NSString *)emoji {
	if (![self isCreated]) {
		[self.stickers addObject:TGStickerNewStickerObject(path, emoji)];
		[self refreshModels];
		return;
	}

	self.busy = YES;
	__weak typeof(self) weakSelf = self;
	[TGStickerCatalogService addStickerForUser:self.userId
				   toSetNamed:[self currentSetName]
			  stickerFilePath:path
						emoji:emoji
				   completion:^(TDError *error) {
					   __strong typeof(weakSelf) strongSelf = weakSelf;
					   if (!strongSelf)
						   return;
					   strongSelf.busy = NO;
					   [[NSFileManager defaultManager] removeItemAtPath:path error:NULL];
					   if (error) {
						   NSString *failed = TGStr_Stickers_CouldNotAddSticker();
						   [strongSelf showAlertWithTitle:failed message:TGFriendlyErrorText(error.message, nil)];
						   return;
					   }
					   [strongSelf refreshFromServer];
				   }];
}

- (void)stickerRowTappedAtIndexPath:(NSIndexPath *)indexPath {
	if ((NSUInteger)indexPath.row >= self.stickers.count)
		return;
	self.actionIndexPath = indexPath;
	BOOL pending = TGStickerSetEditorIsPending(self.stickers[indexPath.row]);

	self.stickerActions = pending
		? @[ @(TGStickerActionChangeEmoji), @(TGStickerActionRemove) ]
		: @[ @(TGStickerActionChangeEmoji), @(TGStickerActionSetKeywords), @(TGStickerActionRemove) ];
	NSMutableArray *titles = [NSMutableArray array];
	for (NSNumber *action in self.stickerActions) {
		switch ((TGStickerAction)action.integerValue) {
			case TGStickerActionChangeEmoji:
				[titles addObject:TGStr_Stickers_ChangeEmoji()];
				break;
			case TGStickerActionSetKeywords:
				[titles addObject:TGStr_Stickers_SetKeywords()];
				break;
			case TGStickerActionRemove:
				[titles addObject:TGStr_PeerInfo_Gifts_RemoveCollectionAction()];
				break;
		}
	}
	NSInteger cancelIndex;
	UIActionSheet *sheet = [TGActionSheetIndexBuilder
				sheetWithTitle:nil
					  delegate:self
				   otherTitles:titles
			  destructiveIndex:(NSInteger)titles.count - 1
				   cancelTitle:TGStr_Common_Cancel()
		destructiveButtonIndex:NULL
			 cancelButtonIndex:&cancelIndex];
	sheet.tag = kSheetStickerActions;
	[self showSheet:sheet];
}

- (void)promptEmojiForExistingStickerAtIndexPath:(NSIndexPath *)indexPath {
	if ((NSUInteger)indexPath.row >= self.stickers.count)
		return;
	id sticker = self.stickers[indexPath.row];
	self.promptingNewStickerEmoji = NO;
	UIAlertView *alert = [[TGAlertView alloc]
			initWithTitle:TGStr_Stickers_ChangeEmoji()
				  message:nil
				 delegate:self
		cancelButtonTitle:TGStr_Common_Cancel()
		otherButtonTitles:TGStr_Common_OK(), nil];
	alert.alertViewStyle = UIAlertViewStylePlainTextInput;
	[alert textFieldAtIndex:0].text = TGStickerSetEditorIsPending(sticker) ? ((TDNewSticker *)sticker).emojis : ((TDSticker *)sticker).emoji;
	alert.tag = kAlertEmoji;
	[alert show];
}

- (void)promptKeywordsAtIndexPath:(NSIndexPath *)indexPath {
	UIAlertView *alert = [[TGAlertView alloc]
			initWithTitle:TGStr_Stickers_SetKeywords()
				  message:TGStr_Stickers_SetKeywordsMessage()
				 delegate:self
		cancelButtonTitle:TGStr_Common_Cancel()
		otherButtonTitles:TGStr_Common_OK(), nil];
	alert.alertViewStyle = UIAlertViewStylePlainTextInput;
	alert.tag = kAlertKeywords;
	[alert show];
}

- (void)removeStickerAtIndexPath:(NSIndexPath *)indexPath {
	if ((NSUInteger)indexPath.row >= self.stickers.count)
		return;
	id sticker = self.stickers[indexPath.row];
	if (TGStickerSetEditorIsPending(sticker)) {
		[[NSFileManager defaultManager] removeItemAtPath:TGStickerSetEditorPendingPath(sticker) error:NULL];
		[self.stickers removeObjectAtIndex:indexPath.row];
		[self refreshModels];
		return;
	}

	if (self.busy)
		return;
	self.busy = YES;
	long long fileId = TGStickerFileId(sticker);
	__weak typeof(self) weakSelf = self;
	[TGStickerCatalogService removeStickerWithFileId:fileId completion:^(TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.busy = NO;
		if (error) {
			[strongSelf showAlertWithTitle:TGStr_Stickers_CouldNotRemoveSticker() message:nil];
			return;
		}
		if ((NSUInteger)indexPath.row < strongSelf.stickers.count)
			[strongSelf.stickers removeObjectAtIndex:indexPath.row];
		[strongSelf refreshModels];
	}];
}

#pragma mark - alert / sheet delegates

- (void)alertView:(UIAlertView *)alertView clickedButtonAtIndex:(NSInteger)buttonIndex {
	if (buttonIndex == alertView.cancelButtonIndex) {
		if (alertView.tag == kAlertEmoji) {
			if (self.pendingStickerPath.length)
				[[NSFileManager defaultManager] removeItemAtPath:self.pendingStickerPath error:NULL];
			self.pendingStickerPath = nil;
			self.promptingNewStickerEmoji = NO;
		}
		return;
	}

	if (alertView.tag == kAlertEmoji) {
		NSString *emoji = [[alertView textFieldAtIndex:0].text
			stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
		if (self.promptingNewStickerEmoji) {
			self.promptingNewStickerEmoji = NO;
			if (self.pendingStickerPath.length)
				[self addPendingSticker:self.pendingStickerPath emoji:emoji];
			self.pendingStickerPath = nil;
			return;
		}
		if (!self.actionIndexPath || (NSUInteger)self.actionIndexPath.row >= self.stickers.count)
			return;
		id sticker = self.stickers[self.actionIndexPath.row];
		if (TGStickerSetEditorIsPending(sticker)) {
			[self.stickers replaceObjectAtIndex:self.actionIndexPath.row
									 withObject:TGStickerNewStickerObject(TGStickerSetEditorPendingPath(sticker), emoji)];
			[self refreshModels];
			return;
		}
		long long fileId = TGStickerFileId(sticker);
		NSIndexPath *indexPath = self.actionIndexPath;
		__weak typeof(self) weakEmojiSelf = self;
		[TGStickerCatalogService setEmoji:emoji forStickerWithFileId:fileId completion:^(TDError *error) {
			__strong typeof(weakEmojiSelf) strongSelf = weakEmojiSelf;
			if (!strongSelf)
				return;
			if (error) {
				[strongSelf showAlertWithTitle:TGStr_Stickers_CouldNotChangeEmoji() message:nil];
				return;
			}
			[strongSelf refreshFromServer];
		}];
		return;
	}

	if (alertView.tag == kAlertChooseName) {
		NSString *title = [[alertView textFieldAtIndex:0].text
			stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
		if (!title.length)
			return;
		self.pendingTitle = title;
		__weak typeof(self) weakSelf = self;
		[TGStickerCatalogService suggestedStickerSetNameWithTitle:title completion:^(TDText *text, TDError *error) {
			__strong typeof(weakSelf) strongSelf = weakSelf;
			if (!strongSelf)
				return;
			if (error == nil && text.text.length)
				strongSelf.pendingName = text.text;
			[strongSelf promptChooseLink];
		}];
		return;
	}

	if (alertView.tag == kAlertChooseLink) {
		NSString *name = [[alertView textFieldAtIndex:0].text
			stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
		if (!name.length)
			return;
		self.pendingName = name;
		__weak typeof(self) weakSelf = self;
		[TGStickerCatalogService checkStickerSetNameWithName:name completion:^(TDCheckStickerSetNameResult *result, TDError *error) {
			__strong typeof(weakSelf) strongSelf = weakSelf;
			if (!strongSelf)
				return;
			if (error) {
				[strongSelf showAlertWithTitle:TGFriendlyErrorText(error.message, TGStr_Error_RequestDidNotFinish()) message:nil];
				[strongSelf promptChooseLink];
				return;
			}
			if (result.kind == TDCheckStickerSetNameResultKindCheckStickerSetNameResultOk) {
				[strongSelf finishCreatingWithTitle:strongSelf.pendingTitle name:name];
				return;
			}
			NSString *reason = result.kind == TDCheckStickerSetNameResultKindCheckStickerSetNameResultNameOccupied
				? TGStr_ImportStickerPack_LinkTaken()
				: TGStr_ImportStickerPack_ChooseLinkDescription();
			[strongSelf showAlertWithTitle:reason message:nil];
			[strongSelf promptChooseLink];
		}];
		return;
	}

	if (alertView.tag == kAlertKeywords) {
		if (!self.actionIndexPath || (NSUInteger)self.actionIndexPath.row >= self.stickers.count)
			return;
		long long fileId = TGStickerSetEditorFileId(self.stickers[self.actionIndexPath.row]);
		NSArray *rawParts = [[alertView textFieldAtIndex:0].text componentsSeparatedByString:@","];
		NSMutableArray *keywords = [NSMutableArray array];
		for (NSString *part in rawParts) {
			NSString *trimmed = [part stringByTrimmingCharactersInSet:
					[NSCharacterSet whitespaceAndNewlineCharacterSet]];
			if (trimmed.length)
				[keywords addObject:trimmed];
		}
		[TGStickerCatalogService setKeywords:keywords forStickerWithFileId:fileId completion:nil];
		return;
	}

	if (alertView.tag == kAlertRename) {
		NSString *title = [[alertView textFieldAtIndex:0].text
			stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
		if (!title.length)
			return;
		NSString *name = [self currentSetName];
		__weak typeof(self) weakSelf = self;
		[TGStickerCatalogService setStickerSetTitleWithName:name title:title completion:^(__unused TDOk *ok, TDError *error) {
			__strong typeof(weakSelf) strongSelf = weakSelf;
			if (!strongSelf)
				return;
			if (error) {
				[strongSelf showAlertWithTitle:TGStr_Stickers_CouldNotRenameSet() message:nil];
				return;
			}
			[strongSelf refreshFromServer];
		}];
		return;
	}

	if (alertView.tag == kAlertDeleteConfirm) {
		if (self.busy)
			return;
		self.busy = YES;
		NSString *name = [self currentSetName];
		__weak typeof(self) weakSelf = self;
		[TGStickerCatalogService deleteStickerSetWithName:name completion:^(__unused TDOk *ok, TDError *error) {
			__strong typeof(weakSelf) strongSelf = weakSelf;
			if (!strongSelf)
				return;
			strongSelf.busy = NO;
			if (error) {
				[strongSelf showAlertWithTitle:TGStr_Stickers_CouldNotDeleteSet() message:nil];
				return;
			}
			[strongSelf.navigationController popViewControllerAnimated:YES];
		}];
	}
}

- (void)actionSheet:(UIActionSheet *)actionSheet clickedButtonAtIndex:(NSInteger)buttonIndex {
	if (buttonIndex == actionSheet.cancelButtonIndex)
		return;

	if (actionSheet.tag == kSheetNavActions) {
		if (buttonIndex == self.navReorderIndex)
			[self beginReordering];
		else if (buttonIndex == self.navThumbnailIndex)
			[self pickThumbnailTapped];
		else if (buttonIndex == self.navDeleteIndex)
			[self promptDelete];
		else
			[self promptRename];
		return;
	}

	if (actionSheet.tag == kSheetStickerActions) {
		NSIndexPath *indexPath = self.actionIndexPath;
		if (!indexPath)
			return;
		if (buttonIndex < 0 || buttonIndex >= (NSInteger)self.stickerActions.count)
			return;
		switch ((TGStickerAction)[self.stickerActions[(NSUInteger)buttonIndex] integerValue]) {
			case TGStickerActionChangeEmoji:
				[self promptEmojiForExistingStickerAtIndexPath:indexPath];
				break;
			case TGStickerActionSetKeywords:
				[self promptKeywordsAtIndexPath:indexPath];
				break;
			case TGStickerActionRemove:
				[self removeStickerAtIndexPath:indexPath];
				break;
		}
	}
}

- (void)showSheet:(UIActionSheet *)sheet {
	if (UI_USER_INTERFACE_IDIOM() != UIUserInterfaceIdiomPad) {
		[sheet showInView:self.view];
		return;
	}
	[sheet showFromBarButtonItem:self.navigationItem.rightBarButtonItem animated:YES];
}

- (void)showAlertWithTitle:(NSString *)title message:(NSString *)message {
	TGAlertView *alert = [[TGAlertView alloc] initWithTitle:title message:message delegate:nil
										  cancelButtonTitle:TGStr_Common_OK()
										  otherButtonTitles:nil];
	[alert show];
}

@end
