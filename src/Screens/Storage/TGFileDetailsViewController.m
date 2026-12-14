#import "TGFileDetailsViewController.h"
#import "TGFileDetailsListBridge.h"
#import "TGFileDetailsModels.h"
#import "TGFileDetailsFields.h"
#import "TGActionSheet.h"
#import "TGActionSheetIndexBuilder.h"
#import "TGByteFormat.h"
#import "TGFileDownloadService.h"
#import "TDLib.h"
#import "TGTheme.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGChatViewController.h"
#import "TGAlertView.h"

static const long long TGMediaExportChunk = 256 * 1024;
static const long long TGMediaExportLimit = 12 * 1024 * 1024;

@interface TGFileDetailsViewController () <TGFileDetailsListHandler>
@property (nonatomic, strong) TGFileDetailsListBridge *list;
@end

@implementation TGFileDetailsViewController

- (instancetype)init {
	TGFileDetailsListBridge *list = [[TGFileDetailsListBridge alloc] init];
	self = [super initWithBridge:list];
	if (self) {
		_list = list;
		list.handler = self;
		_infoRows = [[NSMutableArray alloc] init];
		_prefixSize = -1;
	}
	return self;
}

- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	[[TGTheme shared] styleNavigationBar:self.navigationController.navigationBar];
}

- (NSString *)fileTitle {
	return self.fileName.length ? self.fileName : TGStr_Attachment_File();
}

- (BOOL)isBusy {
	return self.busy;
}

- (void)setBusy:(BOOL)busy {
	_busy = busy;
	[self refreshScreen];
}

- (void)showAlert:(NSString *)message {
	TGAlertView *alert = [TGAlertView alloc];
	alert = [alert initWithTitle:@""
						 message:message
						delegate:nil
			   cancelButtonTitle:TGStr_Common_OK()
			   otherButtonTitles:nil];
	[alert show];
}

#pragma mark - loading

- (void)loadModelsWithCompletion:(void (^)(TGFileDetailsModels *container, NSError *error))completion {
	if (self.fileId <= 0) {
		[self rebuildInfoRows];
		NSDictionary *modelsByList = [self modelsByList];
		TGFileDetailsModels *container = [[TGFileDetailsModels alloc] init];
		container.infoRows = modelsByList[@"infoRows"];
		container.actionRows = modelsByList[@"actionRows"];
		completion(container, nil);
		return;
	}

	self.busy = YES;
	__weak typeof(self) weakSelf = self;
	[TGFileDownloadService fileInfo:self.fileId completion:^(TDFile *file) {
		typeof(self) strongSelf = weakSelf;
		if (!strongSelf || !strongSelf.isViewLoaded)
			return;
		strongSelf.busy = NO;
		if (!file) {
			[strongSelf rebuildInfoRows];
			[strongSelf showAlert:TGStr_Media_FileNoLongerAvailable()];
			NSDictionary *modelsByList = [strongSelf modelsByList];
			TGFileDetailsModels *container = [[TGFileDetailsModels alloc] init];
			container.infoRows = modelsByList[@"infoRows"];
			container.actionRows = modelsByList[@"actionRows"];
			completion(container, nil);
			return;
		}
		strongSelf.file = file;
		[strongSelf rebuildInfoRows];
		[strongSelf loadPrefixSize];
		[strongSelf loadExtension];
		NSDictionary *modelsByList = [strongSelf modelsByList];
		TGFileDetailsModels *container = [[TGFileDetailsModels alloc] init];
		container.infoRows = modelsByList[@"infoRows"];
		container.actionRows = modelsByList[@"actionRows"];
		completion(container, nil);
	}];
}

- (NSDictionary *)modelsByList {
	return @{@"infoRows": [self infoModels], @"actionRows": [self actionModels]};
}

- (NSArray *)infoModels {
	NSMutableArray *models = [NSMutableArray arrayWithCapacity:self.infoRows.count];
	NSInteger index = 0;
	for (NSDictionary *row in self.infoRows) {
		[models addObject:@{@"identifier": [NSString stringWithFormat:@"info_%ld", (long)index],
			@"title": row[@"title"],
			@"detail": row[@"value"],
			@"link": @NO,
			@"disclosure": @NO}];
		index++;
	}
	return models;
}

- (NSDictionary *)actionModelWithIdentifier:(NSString *)identifier title:(NSString *)title link:(BOOL)link {
	return @{@"identifier": identifier,
		@"title": title,
		@"detail": @"",
		@"link": [NSNumber numberWithBool:link],
		@"disclosure": [NSNumber numberWithBool:!link]};
}

- (NSArray *)actionModels {
	NSMutableArray *models = [NSMutableArray array];
	[models addObject:[self actionModelWithIdentifier:@"action_copy" title:TGStr_Media_OpenACopy() link:YES]];
	[models addObject:[self actionModelWithIdentifier:@"action_priority" title:TGStr_Media_DownloadPriority() link:NO]];
	[models addObject:[self actionModelWithIdentifier:@"action_fetch" title:TGStr_Media_FetchAgain() link:YES]];
	if ([self canShowInChat])
		[models addObject:[self actionModelWithIdentifier:@"action_chat" title:TGStr_MediaPlayer_ContextMenu_ShowInChat() link:NO]];
	return models;
}

- (void)loadPrefixSize {
	if (self.fileId <= 0)
		return;
	__weak typeof(self) weakSelf = self;
	void (^apply)(long long, TDError *) = ^(long long size, TDError *error) {
		typeof(self) strongSelf = weakSelf;
		if (!strongSelf || !strongSelf.isViewLoaded)
			return;
		if (error)
			strongSelf.prefixSize = -1;
		else
			strongSelf.prefixSize = size;
		[strongSelf rebuildInfoRows];
	};
	[TGFileDownloadService downloadedPrefixSizeForFile:self.fileId offset:0 completion:apply];
}

- (void)loadExtension {
	if (self.mimeType.length == 0)
		return;
	__weak typeof(self) weakSelf = self;
	[TGFileDownloadService fileExtensionForMimeType:self.mimeType
										 completion:^(TDText *text, TDError *error) {
											 typeof(self) strongSelf = weakSelf;
											 if (!strongSelf || !strongSelf.isViewLoaded || error || text.text.length == 0)
												 return;
											 strongSelf.extension = text.text;
											 [strongSelf rebuildInfoRows];
										 }];
}

- (void)addInfoRow:(NSString *)title value:(NSString *)value {
	if (value.length == 0)
		return;
	[self.infoRows addObject:@{@"title" : title, @"value" : value}];
}

- (void)rebuildInfoRows {
	[self.infoRows removeAllObjects];

	TDFile *file = self.file;
	long long total = file.size;
	if (total <= 0)
		total = file.expectedSize;
	long long got = file.local.downloadedSize;

	NSString *status = TGStr_Media_NotDownloaded();
	if (file.local.isDownloadingCompleted)
		status = TGStr_Storage_Downloaded();
	else if (file.local.isDownloadingActive)
		status = TGStr_DownloadList_DownloadingHeader();
	else if (got > 0)
		status = TGStr_Media_PartlyDownloaded();

	[self addInfoRow:TGStr_Media_FileStatus()
			   value:file ? status : TGStr_Media_FileStatusUnknown()];
	if (self.extension.length)
		[self addInfoRow:TGStr_Media_FileKind() value:[self.extension uppercaseString]];
	else if (self.mimeType.length)
		[self addInfoRow:TGStr_Media_FileKind() value:self.mimeType];
	if (total > 0)
		[self addInfoRow:TGStr_Media_FileSize() value:TGMediaFormatBytes(total)];
	if (got > 0)
		[self addInfoRow:TGStr_Media_OnThisDevice()
				   value:TGMediaFormatBytes(got)];
	if (self.prefixSize >= 0)
		[self addInfoRow:TGStr_Media_PlayableFromStart()
				   value:TGMediaFormatBytes(self.prefixSize)];

	[self refreshListModels];
}

- (void)refreshListModels {
	self.list.infoRowsModels = [self infoModels];
	self.list.actionRowsModels = [self actionModels];
	[self refreshScreen];
}

#pragma mark - selection

- (BOOL)canShowInChat {
	return self.chatId != 0 && self.messageId != 0;
}

- (void)selectInfoRowsModel:(NSDictionary *)model {
}

- (void)selectActionRowsModel:(NSDictionary *)model {
	NSString *identifier = TGFileDetailsIdentifier(model[@"identifier"]);
	if ([identifier isEqualToString:@"action_copy"]) {
		if (self.fileId > 0 && !self.busy)
			[self exportCopy];
	} else if ([identifier isEqualToString:@"action_priority"]) {
		if (self.fileId > 0 && !self.busy)
			[self askPriority];
	} else if ([identifier isEqualToString:@"action_fetch"]) {
		if (self.fileId > 0 && !self.busy)
			[self fetchAgain];
	} else if ([identifier isEqualToString:@"action_chat"]) {
		if (!self.busy)
			[self showInChat];
	}
}

#pragma mark - show in chat

- (void)showInChat {
	if (![self canShowInChat] || !self.navigationController)
		return;

	for (UIViewController *existing in self.navigationController.viewControllers) {
		if (![existing isKindOfClass:[TGChatViewController class]])
			continue;
		TGChatViewController *chat = (TGChatViewController *)existing;
		if (chat.chatId != self.chatId)
			continue;
		[self.navigationController popToViewController:existing animated:YES];
		[chat scrollToMessageId:self.messageId];
		return;
	}

	TGChatViewController *controller = [[TGChatViewController alloc] init];
	controller.chatId = self.chatId;
	controller.focusMessageId = self.messageId;
	[self.navigationController pushViewController:controller animated:YES];
}

#pragma mark - priority

- (void)askPriority {
	self.sheetActions = @[ @(32), @(16), @(1) ];
	NSInteger destructiveButtonIndex, cancelButtonIndex;
	UIActionSheet *sheet = [TGActionSheetIndexBuilder
				sheetWithTitle:TGStr_Media_DownloadPriority()
					  delegate:self
				   otherTitles:@[ TGStr_AutoDownloadSettings_DataUsageHigh(), TGStr_AutoDownloadSettings_DataUsageMedium(), TGStr_AutoDownloadSettings_DataUsageLow() ]
			  destructiveIndex:-1
				   cancelTitle:TGStr_Common_Cancel()
		destructiveButtonIndex:&destructiveButtonIndex
			 cancelButtonIndex:&cancelButtonIndex];
	[sheet tg_showFromRect:CGRectMake(CGRectGetMidX(self.view.bounds), CGRectGetMidY(self.view.bounds), 1, 1) inView:self.view];
}

- (void)actionSheet:(UIActionSheet *)sheet clickedButtonAtIndex:(NSInteger)index {
	if (index < 0 || index >= (NSInteger)self.sheetActions.count)
		return;

	NSInteger priority = [self.sheetActions[index] integerValue];
	self.busy = YES;
	__weak typeof(self) weakSelf = self;
	[TGFileDownloadService startDownloadingFile:self.fileId
									   priority:priority
									 completion:^(TDFile *file) {
										 typeof(self) strongSelf = weakSelf;
										 if (!strongSelf || !strongSelf.isViewLoaded)
											 return;
										 strongSelf.busy = NO;
										 if (!file) {
											 [strongSelf showAlert:TGStr_Media_CouldNotChangePriority()];
											 return;
										 }
										 strongSelf.file = file;
										 [strongSelf rebuildInfoRows];
									 }];
}

#pragma mark - fetch again

- (void)fetchAgain {
	self.busy = YES;
	__weak typeof(self) weakSelf = self;
	[TGFileDownloadService fileInfo:self.fileId completion:^(TDFile *file) {
		typeof(self) strongSelf = weakSelf;
		if (!strongSelf || !strongSelf.isViewLoaded)
			return;

		if (file && file.local.canBeDownloaded) {
			strongSelf.file = file;
			[strongSelf startDownloadOfFile:strongSelf.fileId];
			return;
		}

		NSString *remoteId = file.remote.identifier;
		NSString *type = strongSelf.fileType.length ? strongSelf.fileType : [TGFileDownloadService fileTypeDocument];
		if (![remoteId isKindOfClass:NSString.class] || remoteId.length == 0) {
			strongSelf.busy = NO;
			[strongSelf showAlert:TGStr_Media_FileCannotBeDownloadedAgain()];
			return;
		}

		[TGFileDownloadService resolveRemoteFileId:remoteId type:type
										completion:^(TDFile *resolved) {
											typeof(self) innerSelf = weakSelf;
											if (!innerSelf || !innerSelf.isViewLoaded)
												return;
											if (!resolved) {
												innerSelf.busy = NO;
												[innerSelf showAlert:TGStr_Media_FileCannotBeDownloadedAgain()];
												return;
											}
											innerSelf.file = resolved;
											innerSelf.fileId = resolved.identifier;
											[innerSelf startDownloadOfFile:innerSelf.fileId];
										}];
	}];
}

- (void)startDownloadOfFile:(long long)fileId {
	__weak typeof(self) weakSelf = self;
	[TGFileDownloadService startDownloadingFile:fileId priority:16 completion:^(TDFile *file) {
		typeof(self) strongSelf = weakSelf;
		if (!strongSelf || !strongSelf.isViewLoaded)
			return;
		strongSelf.busy = NO;
		if (!file) {
			[strongSelf showAlert:TGStr_Media_CouldNotStartDownload()];
			return;
		}
		strongSelf.file = file;
		[strongSelf rebuildInfoRows];
		[strongSelf loadPrefixSize];
	}];
}

#pragma mark - export a copy

- (void)exportCopy {
	long long total = self.file.size;
	if (total <= 0)
		total = self.file.expectedSize;
	if (total <= 0) {
		[self showAlert:TGStr_Media_FileSizeNotKnownYet()];
		return;
	}
	if (total > TGMediaExportLimit) {
		[self showAlert:TGStr_Media_FileTooLargeToOpen()];
		return;
	}

	NSString *name = self.fileName.length ? [self.fileName lastPathComponent] : @"file";
	if (self.extension.length && [[name pathExtension] length] == 0)
		name = [name stringByAppendingPathExtension:self.extension];

	NSString *path = [NSTemporaryDirectory() stringByAppendingPathComponent:name];
	[[NSFileManager defaultManager] removeItemAtPath:path error:NULL];
	if (![[NSFileManager defaultManager] createFileAtPath:path contents:nil attributes:nil]) {
		[self showAlert:TGStr_Media_CouldNotOpenACopy()];
		return;
	}

	self.exportPath = path;
	self.exportHandle = [NSFileHandle fileHandleForWritingAtPath:path];
	self.exportOffset = 0;
	self.exportTotal = total;
	if (!self.exportHandle) {
		[self showAlert:TGStr_Media_CouldNotOpenACopy()];
		return;
	}

	self.busy = YES;
	[self pullNextChunk];
}

- (void)finishExportWithError:(NSString *)message {
	[self.exportHandle closeFile];
	self.exportHandle = nil;
	self.busy = NO;

	if (message.length) {
		[[NSFileManager defaultManager] removeItemAtPath:self.exportPath error:NULL];
		self.exportPath = nil;
		[self showAlert:message];
		return;
	}

	self.documentController = [UIDocumentInteractionController
		interactionControllerWithURL:[NSURL fileURLWithPath:self.exportPath]];
	self.documentController.delegate = self;
	if ([self.documentController presentPreviewAnimated:YES])
		return;
	if (![self.documentController presentOpenInMenuFromRect:self.view.bounds inView:self.view animated:YES])
		[self showAlert:TGStr_Media_NothingCanOpenThatFile()];
}

- (void)pullNextChunk {
	long long remaining = self.exportTotal - self.exportOffset;
	if (remaining <= 0) {
		[self finishExportWithError:nil];
		return;
	}

	long long count = remaining < TGMediaExportChunk ? remaining : TGMediaExportChunk;
	long long offset = self.exportOffset;
	BOOL onDisk = self.file.local.isDownloadingCompleted;

	__weak typeof(self) weakSelf = self;
	void (^handleData)(NSData *) = ^(NSData *data) {
		typeof(self) strongSelf = weakSelf;
		if (!strongSelf || !strongSelf.isViewLoaded)
			return;
		if (data.length == 0) {
			[strongSelf finishExportWithError:TGStr_Media_CouldNotReadTheWholeFile()];
			return;
		}
		@try {
			[strongSelf.exportHandle writeData:data];
		} @catch (NSException *exception) {
			[strongSelf finishExportWithError:TGStr_Media_CouldNotWriteTheCopy()];
			return;
		}
		strongSelf.exportOffset += (long long)data.length;
		[strongSelf pullNextChunk];
	};

	if (onDisk)
		[TGFileDownloadService readFile:self.fileId offset:offset count:count
							 completion:handleData];
	else
		[TGFileDownloadService streamFile:self.fileId offset:offset count:count
							   completion:handleData];
}

- (UIViewController *)documentInteractionControllerViewControllerForPreview:
	(UIDocumentInteractionController *)controller {
	return self;
}

- (void)documentInteractionControllerDidEndPreview:(UIDocumentInteractionController *)controller {
	if (self.exportPath.length) {
		[[NSFileManager defaultManager] removeItemAtPath:self.exportPath error:NULL];
		self.exportPath = nil;
	}
}

- (void)documentInteractionControllerDidDismissOpenInMenu:(UIDocumentInteractionController *)controller {
	if (self.exportPath.length) {
		[[NSFileManager defaultManager] removeItemAtPath:self.exportPath error:NULL];
		self.exportPath = nil;
	}
}

- (BOOL)shouldAutorotateToInterfaceOrientation:(UIInterfaceOrientation)orientation {
	return orientation != UIInterfaceOrientationPortraitUpsideDown;
}

- (void)dealloc {
	[_exportHandle closeFile];
	if (_exportPath.length)
		[[NSFileManager defaultManager] removeItemAtPath:_exportPath error:NULL];
}

@end
