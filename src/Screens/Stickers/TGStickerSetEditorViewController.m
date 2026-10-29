#import "TGStickerSetEditorViewController.h"
#import "TGStickerSetEditorScreen.h"
#import "TGStickerRowData.h"
#import "TGTableRow.h"
#import "TGFriendlyError.h"
#import "TDLib.h"
#import "TGClient+Stickers.h"
#import "TGClient+TDSenders.h"
#import "TGStickerDerivation.h"
#import "TGStickerImagePreparer.h"
#import "TGStickerThumbnailCache.h"
#import "TGTheme.h"
#import "TGIcons.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGAlertView.h"
#import "TGActionSheetIndexBuilder.h"

static const CGFloat kStickerRowHeight = 51.0f;

static const NSInteger kAlertEmoji = 1;
static const NSInteger kAlertKeywords = 2;
static const NSInteger kAlertRename = 3;
static const NSInteger kAlertDeleteConfirm = 4;
static const NSInteger kAlertChooseName = 5;
static const NSInteger kAlertChooseLink = 6;

static const NSInteger kSheetNavActions = 10;
static const NSInteger kSheetStickerActions = 20;

@interface TGStickerSetEditorViewController () <TGStickerSetEditorScreenSource,
	UIAlertViewDelegate, UIActionSheetDelegate,
	UIImagePickerControllerDelegate, UINavigationControllerDelegate>

@property (nonatomic, strong) NSMutableArray *stickers;
@property (nonatomic, strong) NSString *pendingTitle;
@property (nonatomic, strong) NSString *pendingName;
@property (nonatomic, assign) BOOL busy;
@property (nonatomic, strong) NSIndexPath *actionIndexPath;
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
	__block __weak TGStickerSetEditorViewController *source = nil;
	self = [super initWithBuilder:^{ return TGStickerSetEditorScreenBuild(source); } style:TGStickerSetEditorScreenStyle()];
	if (self == nil)
		return nil;
	source = self;
	self.stickers = [NSMutableArray array];
	return self;
}

- (void)viewDidLoad {
	if ([self isCreated] && self.set.stickers.count)
		[self.stickers addObjectsFromArray:self.set.stickers];
	[super viewDidLoad];
	[[TGTheme shared] styleNavigationBar:self.navigationController.navigationBar];
	if ([self isCreated])
		[self refreshFromServer];
}

- (NSString *)screenTitle {
	if ([self isCreated])
		return [self currentSetTitle] ?: @"";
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
	[[TGClient shared] stickerSetWithName:name completion:^(TDStickerSet *set) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf || !set)
			return;
		strongSelf.set = set;
		strongSelf.title = set.title;
		strongSelf.stickers = [set.stickers mutableCopy];
		[strongSelf refreshScreen];
	}];
}

#pragma mark - rows

- (NSArray *)fieldRows {
	if (![self isCreated])
		return @[];
	TGTableRow *title = [TGTableRow valueRowWithIdentifier:@"title"
													 title:TGStr_Stickers_PackTitle()
													detail:[self currentSetTitle] ?: @""
												  copyable:NO];
	TGTableRow *link = [TGTableRow valueRowWithIdentifier:@"name"
													title:TGStr_Channel_Edit_LinkItem()
												   detail:[NSString stringWithFormat:@"t.me/addstickers/%@", [self currentSetName] ?: @""]
												 copyable:NO];
	return @[title, link];
}

- (NSArray *)stickerRows {
	NSMutableArray *rows = [[NSMutableArray alloc] init];
	__weak typeof(self) weakSelf = self;
	for (NSUInteger index = 0; index < self.stickers.count; index++) {
		id item = self.stickers[index];
		TGStickerRowData *data = [[TGStickerRowData alloc] init];
		if (TGStickerSetEditorIsPending(item)) {
			data.emoji = ((TDNewSticker *)item).emojis;
			data.pending = YES;
			data.path = TGStickerSetEditorPendingPath(item);
		} else {
			data.emoji = ((TDSticker *)item).emoji;
			data.uniqueId = TGStickerUniqueId(item);
			data.thumbFileId = TGStickerThumbId(item) ?: TGStickerFileId(item);
		}

		NSString *identifier = [NSString stringWithFormat:@"sticker.%lu", (unsigned long)index];
		TGTableRow *row = [TGTableRow componentRowWithIdentifier:identifier
														  height:(NSInteger)kStickerRowHeight
															data:data];
		row.action = ^{
			TGStickerSetEditorViewController *strongSelf = weakSelf;
			[strongSelf stickerRowTappedAtIndexPath:[NSIndexPath indexPathForRow:(NSInteger)index inSection:1]];
		};
		[rows addObject:row];
	}
	[rows addObject:[TGTableRow actionRowWithIdentifier:@"add"
												  title:TGStr_StickerPack_AddSticker()
												enabled:YES
												 action:^{
		TGStickerSetEditorViewController *strongSelf = weakSelf;
		[strongSelf addStickerTapped];
	}]];
	return rows;
}

- (void)moveSticker:(NSInteger)from to:(NSInteger)to {
	NSInteger count = (NSInteger)self.stickers.count;
	if (from < 0 || from >= count || TGStickerSetEditorIsPending(self.stickers[from])) {
		dispatch_async(dispatch_get_main_queue(), ^{
			[self refreshScreen];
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
	[[TGClient shared] setPosition:to forStickerWithFileId:fileId completion:^(TDError *error) {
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
	[alert textFieldAtIndex:0].text = self.pendingTitle ?: @"";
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
	[alert textFieldAtIndex:0].text = self.pendingName ?: @"";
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
	[self refreshScreen];
	__weak typeof(self) weakSelf = self;
	TGClient *client = [TGClient shared];
	[client createStickerSetForUser:self.userId
							  title:title
							   name:name
						   stickers:pendingStickers
						 completion:^(TDStickerSet *set, TDError *error) {
							 __strong typeof(weakSelf) strongSelf = weakSelf;
							 if (!strongSelf)
								 return;
							 strongSelf.busy = NO;
							 if (!set) {
								 [strongSelf refreshScreen];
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
							 [strongSelf refreshScreen];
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
	UIBarButtonItem *done = [UIBarButtonItem alloc];
	done = [done initWithTitle:TGStr_Common_Done()
						 style:UIBarButtonItemStyleDone
						target:self
						action:@selector(finishReordering)];
	self.navigationItem.rightBarButtonItem = done;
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
	UIAlertView *alert = [[UIAlertView alloc]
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
	TGClient *client = [TGClient shared];
	[client setThumbnailForStickerSetNamed:name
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
		[self refreshScreen];
		return;
	}

	self.busy = YES;
	__weak typeof(self) weakSelf = self;
	TGClient *client = [TGClient shared];
	[client addStickerForUser:self.userId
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

	NSArray *titles = pending
		? @[ TGStr_Stickers_ChangeEmoji(), TGStr_PeerInfo_Gifts_RemoveCollectionAction() ]
		: @[ TGStr_Stickers_ChangeEmoji(), TGStr_Stickers_SetKeywords(),
			  TGStr_PeerInfo_Gifts_RemoveCollectionAction() ];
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
		[self refreshScreen];
		return;
	}

	if (self.busy)
		return;
	self.busy = YES;
	long long fileId = TGStickerFileId(sticker);
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] removeStickerWithFileId:fileId completion:^(TDError *error) {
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
		[strongSelf refreshScreen];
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
			[self refreshScreen];
			return;
		}
		long long fileId = TGStickerFileId(sticker);
		NSIndexPath *indexPath = self.actionIndexPath;
		__weak typeof(self) weakEmojiSelf = self;
		[[TGClient shared] setEmoji:emoji forStickerWithFileId:fileId completion:^(TDError *error) {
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
		[[TGClient shared] suggestedStickerSetNameForTitle:title completion:^(NSString *name) {
			__strong typeof(weakSelf) strongSelf = weakSelf;
			if (!strongSelf)
				return;
			if (name.length)
				strongSelf.pendingName = name;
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
		[[TGClient shared] checkStickerSetNameAvailability:name completion:^(TDCheckStickerSetNameResult *result, TDError *error) {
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
		[[TGClient shared] setKeywords:keywords forStickerWithFileId:fileId completion:nil];
		return;
	}

	if (alertView.tag == kAlertRename) {
		NSString *title = [[alertView textFieldAtIndex:0].text
			stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
		if (!title.length)
			return;
		NSString *name = [self currentSetName];
		__weak typeof(self) weakSelf = self;
		[[TGClient shared] tdSetStickerSetTitleWithName:name title:title completion:^(__unused TDOk *ok, TDError *error) {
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
		[[TGClient shared] tdDeleteStickerSetWithName:name completion:^(__unused TDOk *ok, TDError *error) {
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
		if (buttonIndex == actionSheet.destructiveButtonIndex) {
			[self removeStickerAtIndexPath:indexPath];
			return;
		}
		NSString *title = [actionSheet buttonTitleAtIndex:buttonIndex];
		if ([title isEqualToString:TGStr_Stickers_ChangeEmoji()])
			[self promptEmojiForExistingStickerAtIndexPath:indexPath];
		else if ([title isEqualToString:TGStr_Stickers_SetKeywords()])
			[self promptKeywordsAtIndexPath:indexPath];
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
	UIAlertView *alert = [[UIAlertView alloc] initWithTitle:title message:message delegate:nil
										  cancelButtonTitle:TGStr_Common_OK()
										  otherButtonTitles:nil];
	[alert show];
}

@end
