#import "TGFileDetailsViewController.h"
#import "TGFileDetailsScreen.h"
#import "TGActionSheet.h"
#import "TGActionSheetIndexBuilder.h"
#import "TGByteFormat.h"
#import "TGFileDownloadService.h"
#import "TGTheme.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGChatViewController.h"
#import "TGTableRow.h"

static const long long TGMediaExportChunk = 256 * 1024;
static const long long TGMediaExportLimit = 12 * 1024 * 1024;

@interface TGFileDetailsViewController () <TGFileDetailsScreenSource>
@end

@implementation TGFileDetailsViewController

- (id)init {
	__block __weak TGFileDetailsViewController *source = nil;
	self = [super initWithBuilder:^{ return TGFileDetailsScreenBuild(source); } style:TGFileDetailsScreenStyle()];
	if (self) {
		source = self;
		_infoRows = [[NSMutableArray alloc] init];
		_prefixSize = -1;
	}
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	[self reloadFile];
}

- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	[[TGTheme shared] styleNavigationBar:self.navigationController.navigationBar];
}

- (NSString *)fileTitle {
	return self.fileName.length ? self.fileName : TGStr_Attachment_File();
}

- (void)setBusy:(BOOL)busy {
	_busy = busy;
	[self refreshScreen];
}

- (void)showAlert:(NSString *)message {
	UIAlertView *alert = [UIAlertView alloc];
	alert = [alert initWithTitle:@""
						 message:message
						delegate:nil
			   cancelButtonTitle:TGStr_Common_OK()
			   otherButtonTitles:nil];
	[alert show];
}

- (void)reloadFile {
	if (self.fileId <= 0) {
		[self rebuildInfoRows];
		return;
	}

	self.busy = YES;
	__weak typeof(self) weakSelf = self;
	[TGFileDownloadService fileInfo:self.fileId completion:^(NSDictionary *file) {
		typeof(self) strongSelf = weakSelf;
		if (!strongSelf || !strongSelf.isViewLoaded)
			return;
		strongSelf.busy = NO;
		if (!file) {
			[strongSelf rebuildInfoRows];
			[strongSelf showAlert:TGStr_Media_FileNoLongerAvailable()];
			return;
		}
		strongSelf.file = file;
		[strongSelf rebuildInfoRows];
		[strongSelf loadPrefixSize];
		[strongSelf loadExtension];
	}];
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
										 completion:^(NSString *extension) {
											 typeof(self) strongSelf = weakSelf;
											 if (!strongSelf || !strongSelf.isViewLoaded || extension.length == 0)
												 return;
											 strongSelf.extension = extension;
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

	NSDictionary *file = self.file;
	long long total = [file[@"size"] longLongValue];
	if (total <= 0)
		total = [file[@"expectedSize"] longLongValue];
	long long got = [file[@"downloadedSize"] longLongValue];

	NSString *status = TGStr_Media_NotDownloaded();
	if ([file[@"isDownloaded"] boolValue])
		status = TGStr_Storage_Downloaded();
	else if ([file[@"isDownloading"] boolValue])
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

	[self refreshScreen];
}

- (NSArray *)infoTableRows {
	NSMutableArray *rows = [NSMutableArray array];
	NSInteger index = 0;
	for (NSDictionary *row in self.infoRows) {
		NSString *identifier = [NSString stringWithFormat:@"info_%ld", (long)index];
		index++;
		[rows addObject:[TGTableRow valueRowWithIdentifier:identifier title:row[@"title"] detail:row[@"value"] copyable:NO]];
	}
	return rows;
}

- (BOOL)canShowInChat {
	return self.chatId != 0 && self.messageId != 0;
}

- (NSArray *)actionRows {
	__weak typeof(self) weakSelf = self;
	NSMutableArray *rows = [NSMutableArray array];
	[rows addObject:[TGTableRow linkRowWithIdentifier:@"action_copy" title:TGStr_Media_OpenACopy() tone:TGTableRowToneNormal action:^{
		TGFileDetailsViewController *strongSelf = weakSelf;
		if (strongSelf.fileId > 0 && !strongSelf.busy)
			[strongSelf exportCopy];
	}]];
	[rows addObject:[TGTableRow disclosureRowWithIdentifier:@"action_priority" title:TGStr_Media_DownloadPriority() detail:nil action:^{
		TGFileDetailsViewController *strongSelf = weakSelf;
		if (strongSelf.fileId > 0 && !strongSelf.busy)
			[strongSelf askPriority];
	}]];
	[rows addObject:[TGTableRow linkRowWithIdentifier:@"action_fetch" title:TGStr_Media_FetchAgain() tone:TGTableRowToneNormal action:^{
		TGFileDetailsViewController *strongSelf = weakSelf;
		if (strongSelf.fileId > 0 && !strongSelf.busy)
			[strongSelf fetchAgain];
	}]];
	if ([self canShowInChat]) {
		[rows addObject:[TGTableRow disclosureRowWithIdentifier:@"action_chat" title:TGStr_MediaPlayer_ContextMenu_ShowInChat() detail:nil action:^{
			TGFileDetailsViewController *strongSelf = weakSelf;
			if (!strongSelf.busy)
				[strongSelf showInChat];
		}]];
	}
	return rows;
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
									 completion:^(NSDictionary *file) {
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
	[TGFileDownloadService fileInfo:self.fileId completion:^(NSDictionary *file) {
		typeof(self) strongSelf = weakSelf;
		if (!strongSelf || !strongSelf.isViewLoaded)
			return;

		if (file && [file[@"canBeDownloaded"] boolValue]) {
			strongSelf.file = file;
			[strongSelf startDownloadOfFile:strongSelf.fileId];
			return;
		}

		NSString *remoteId = file[@"remoteId"];
		NSString *type = strongSelf.fileType.length ? strongSelf.fileType : [TGFileDownloadService fileTypeDocument];
		if (![remoteId isKindOfClass:NSString.class] || remoteId.length == 0) {
			strongSelf.busy = NO;
			[strongSelf showAlert:TGStr_Media_FileCannotBeDownloadedAgain()];
			return;
		}

		[TGFileDownloadService resolveRemoteFileId:remoteId type:type
										completion:^(NSDictionary *resolved) {
											typeof(self) innerSelf = weakSelf;
											if (!innerSelf || !innerSelf.isViewLoaded)
												return;
											if (!resolved) {
												innerSelf.busy = NO;
												[innerSelf showAlert:TGStr_Media_FileCannotBeDownloadedAgain()];
												return;
											}
											innerSelf.file = resolved;
											innerSelf.fileId = [resolved[@"id"] longLongValue];
											[innerSelf startDownloadOfFile:innerSelf.fileId];
										}];
	}];
}

- (void)startDownloadOfFile:(long long)fileId {
	__weak typeof(self) weakSelf = self;
	[TGFileDownloadService startDownloadingFile:fileId priority:16 completion:^(NSDictionary *file) {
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
	long long total = [self.file[@"size"] longLongValue];
	if (total <= 0)
		total = [self.file[@"expectedSize"] longLongValue];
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
	BOOL onDisk = [self.file[@"isDownloaded"] boolValue];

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
