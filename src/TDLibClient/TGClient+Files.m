#import "TGClient+UpdateHandling.h"
#import "TGClient+Private.h"
#import "TGClient+Files.h"
#import "TGFlattenFiles.h"
#import "TGClient+TypedAnswer.h"
#import "TDGetFile.h"
#import "TDGetRemoteFile.h"
#import "TDDownloadFile.h"
#import "TDCancelDownloadFile.h"
#import "TDGetSuggestedFileName.h"
#import "TDGetFileDownloadedPrefixSize.h"
#import "TDReadFilePart.h"
#import "TDGetFileExtension.h"
#import "TDListenToAudio.h"
#import "TDFile.h"
#import "TDFileType.h"
#import "TDFileDownloadedPrefixSize.h"
#import "TDLocalFile.h"
#import "TDData.h"
#import "TDText.h"
#import "TDSearchFileDownloads.h"
#import "TDFoundFileDownloads.h"
#import "TDDownloadedFileCounts.h"
#import "TDError.h"

NSString *const TGFileTypePhoto = @"fileTypePhoto";
NSString *const TGFileTypeVideo = @"fileTypeVideo";
NSString *const TGFileTypeDocument = @"fileTypeDocument";
NSString *const TGFileTypeAudio = @"fileTypeAudio";
NSString *const TGFileTypeAnimation = @"fileTypeAnimation";

NSString *const TGNetworkTypeOther = @"networkTypeOther";

static NSDictionary *TGFilesDict(id value) {
	return [value isKindOfClass:NSDictionary.class] ? value : nil;
}

static NSDictionary *TGFilesInfo(TDFile *file) {
	if (!file)
		return nil;
	return TGFileInfo(file.rawJSON);
}

static const NSTimeInterval kSynchronousDownloadDeadline = 21600.0;

static const int32_t TGFilesFailureCode = 500;

static TDError *TGFilesFailure(NSString *reason) {
	NSString *message = [@"files " stringByAppendingString:reason];
	return [[TDError alloc] initWithCode:TGFilesFailureCode message:message];
}

@implementation TGClient (Files)

#pragma mark - file state

- (void)fileInfo:(long long)fileId completion:(void (^)(NSDictionary *file))completion {
	if (fileId <= 0) {
		if (completion)
			completion(nil);
		return;
	}
	[self sendFunction:[[TDGetFile alloc] initWithFileId:(int32_t)fileId]
		typedCompletion:^(TDFile *file, TDError *error) {
			if (completion)
				completion(TGFilesInfo(file));
		}];
}

- (void)resolveRemoteFileId:(NSString *)remoteId
					   type:(NSString *)type
				 completion:(void (^)(NSDictionary *file))completion {
	if (!remoteId.length || !type.length) {
		if (completion)
			completion(nil);
		return;
	}
	TDFileType *fileType = [TDFileType objectWithJSON:@{@"@type" : type}];
	[self sendFunction:[[TDGetRemoteFile alloc] initWithRemoteFileId:remoteId fileType:fileType]
		typedCompletion:^(TDFile *file, TDError *error) {
			if (completion)
				completion(TGFilesInfo(file));
		}];
}

#pragma mark - downloading

- (void)startDownloadingFile:(long long)fileId
					priority:(NSInteger)priority
				  completion:(void (^)(NSDictionary *file))completion {
	if (fileId <= 0) {
		if (completion)
			completion(nil);
		return;
	}
	if (priority < 1)
		priority = 1;
	if (priority > 32)
		priority = 32;
	self.downloadPriorityHints[@(fileId)] = @(priority);
	[self sendFunction:[[TDDownloadFile alloc] initWithFileId:(int32_t)fileId
													 priority:(int32_t)priority
													   offset:0
														limit:0
												  synchronous:NO]
		typedCompletion:^(TDFile *file, TDError *error) {
			if (completion)
				completion(TGFilesInfo(file));
		}];
}

- (void)cancelDownloadOfFile:(long long)fileId onlyIfPending:(BOOL)onlyIfPending {
	if (fileId <= 0)
		return;
	[self sendFunction:[[TDCancelDownloadFile alloc] initWithFileId:(int32_t)fileId onlyIfPending:onlyIfPending]
		typedCompletion:nil];
}

- (void)suggestedFileNameForFile:(long long)fileId
					  completion:(void (^)(NSString *name))completion {
	if (fileId <= 0) {
		if (completion)
			completion(nil);
		return;
	}
	[self sendFunction:[[TDGetSuggestedFileName alloc] initWithFileId:(int32_t)fileId directory:@""]
		typedCompletion:^(TDText *text, TDError *error) {
			if (!completion)
				return;
			if (error || !text.text.length) {
				completion(nil);
				return;
			}
			completion(text.text);
		}];
}

#pragma mark - downloads list

- (void)searchDownloadsWithQuery:(NSString *)query
					  onlyActive:(BOOL)onlyActive
				   onlyCompleted:(BOOL)onlyCompleted
						  offset:(NSString *)offset
						   limit:(int32_t)limit
					  completion:(void (^ _Nullable)(TDDownloadedFileCounts * _Nullable counts, TDError * _Nullable error))completion {
	[self sendFunction:[[TDSearchFileDownloads alloc] initWithQuery:query
														 onlyActive:onlyActive
													  onlyCompleted:onlyCompleted
															 offset:offset
															  limit:limit]
		typedCompletion:^(TDFoundFileDownloads *found, TDError *error) {
			if (completion)
				completion(found.totalCounts, error);
		}];
}

#pragma mark - streaming and partial reads

- (void)downloadedPrefixSizeForFile:(long long)fileId
							 offset:(long long)offset
						 completion:(void (^)(long long size, TDError *error))completion {
	if (fileId <= 0) {
		if (completion)
			completion(0, TGFilesFailure(@"the file id is not valid"));
		return;
	}
	[self sendFunction:[[TDGetFileDownloadedPrefixSize alloc] initWithFileId:(int32_t)fileId offset:offset]
		typedCompletion:^(TDFileDownloadedPrefixSize *prefix, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(0, error);
				return;
			}
			completion(prefix.size, nil);
		}];
}

- (void)downloadFile:(long long)fileId
			  offset:(long long)offset
			   limit:(long long)limit
		  completion:(void (^)(NSDictionary *file))completion {
	if (fileId <= 0) {
		if (completion)
			completion(nil);
		return;
	}
	if (offset < 0)
		offset = 0;
	if (limit < 0)
		limit = 0;
	[self sendFunction:[[TDDownloadFile alloc] initWithFileId:(int32_t)fileId
													 priority:32
													   offset:offset
														limit:limit
												  synchronous:YES]
			  deadline:kSynchronousDownloadDeadline
		typedCompletion:^(TDFile *file, TDError *error) {
			if (completion)
				completion(TGFilesInfo(file));
		}];
}

- (void)readFile:(long long)fileId
		  offset:(long long)offset
		   count:(long long)count
	  completion:(void (^)(NSData *))completion {
	if (fileId <= 0 || count <= 0) {
		if (completion)
			completion(nil);
		return;
	}
	if (offset < 0)
		offset = 0;
	[self sendFunction:[[TDReadFilePart alloc] initWithFileId:(int32_t)fileId offset:offset count:count]
		typedCompletion:^(TDData *part, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil);
				return;
			}
			completion(part.data);
		}];
}

- (void)streamFile:(long long)fileId
			offset:(long long)offset
			 count:(long long)count
		completion:(void (^)(NSData *))completion {
	if (fileId <= 0 || count <= 0) {
		if (completion)
			completion(nil);
		return;
	}
	if (offset < 0)
		offset = 0;

	__weak typeof(self) weakSelf = self;
	[self downloadedPrefixSizeForFile:fileId offset:offset
						   completion:^(long long ready, TDError *error) {
							   TGClient *strongSelf = weakSelf;
							   if (!strongSelf) {
								   if (completion)
									   completion(nil);
								   return;
							   }
							   if (error) {
								   if (completion)
									   completion(nil);
								   return;
							   }
							   if (ready >= count) {
								   [strongSelf readFile:fileId offset:offset count:count completion:completion];
								   return;
							   }
							   [strongSelf downloadFile:fileId offset:offset limit:count
									 completion:^(NSDictionary *file) {
										 TGClient *innerSelf = weakSelf;
										 if (!file || !innerSelf) {
											 if (completion)
												 completion(nil);
											 return;
										 }
										 long long available = [file[@"prefixSize"] longLongValue];
										 long long wanted = available < count ? available : count;
										 if (wanted <= 0) {
											 if (completion)
												 completion(nil);
											 return;
										 }
										 [innerSelf readFile:fileId offset:offset count:wanted completion:completion];
									 }];
						   }];
}

#pragma mark - thumbnails

- (void)downloadPhotoSizes:(NSArray *)sizes
				  forWidth:(CGFloat)width
					 scale:(CGFloat)scale
				completion:(void (^)(NSString *, NSDictionary *))completion {
	NSDictionary *size = TGBestPhotoSizeInSizesForWidthScale(sizes, width, scale);
	if (!size) {
		if (completion)
			completion(nil, nil);
		return;
	}
	NSString *ready = size[@"path"];
	if ([size[@"isDownloaded"] boolValue] && [ready isKindOfClass:NSString.class] &&
		ready.length) {
		if (completion)
			completion(ready, size);
		return;
	}
	[self downloadFile:[size[@"fileId"] longLongValue] completion:^(NSString *path) {
		if (completion)
			completion(path, size);
	}];
}

- (NSData *)minithumbnailData:(NSDictionary *)minithumbnail {
	NSDictionary *thumb = TGFilesDict(minithumbnail);
	if (!thumb)
		return nil;
	return TGFilesDataFromBase64(thumb[@"data"]);
}

#pragma mark - uploading

#pragma mark - statistics

#pragma mark - small helpers

- (void)fileExtensionForMimeType:(NSString *)mimeType
					  completion:(void (^)(NSString *extension))completion {
	if (!mimeType.length) {
		if (completion)
			completion(nil);
		return;
	}
	[self sendFunction:[[TDGetFileExtension alloc] initWithMimeType:mimeType]
		typedCompletion:^(TDText *text, TDError *error) {
			if (!completion)
				return;
			if (error || !text.text.length) {
				completion(nil);
				return;
			}
			completion(text.text);
		}];
}

- (void)downloadFile:(long long)fileId completion:(void (^)(NSString *path))completion {
	if (fileId <= 0) {
		if (completion)
			completion(nil);
		return;
	}

	NSNumber *hint = self.downloadPriorityHints[@(fileId)];
	NSInteger priority = 1;
	if (hint)
		priority = hint.integerValue;

	__weak typeof(self) weakSelf = self;
	[self sendFunction:[[TDDownloadFile alloc] initWithFileId:(int32_t)fileId
													 priority:(int32_t)priority
													   offset:0
														limit:0
												  synchronous:YES]
			  deadline:kSynchronousDownloadDeadline
		typedCompletion:^(TDFile *file, TDError *error) {
			TGClient *strongSelf = weakSelf;
			if (error) {
				if (completion)
					completion(nil);
				return;
			}
			if (strongSelf)
				[strongSelf rememberStateOfFileObject:file.rawJSON notify:YES];
			NSString *path = file.local.path;
			BOOL done = file.local.isDownloadingCompleted;
			if (strongSelf && done)
				[strongSelf.downloadPriorityHints removeObjectForKey:@(fileId)];
			if (!completion)
				return;
			if (done && path.length) {
				completion(path);
				return;
			}
			completion(nil);
		}];
}

- (void)reportAudioListened:(long long)fileId durationSeconds:(NSInteger)seconds {
	if (fileId <= 0 || seconds <= 0)
		return;

	[self sendFunction:[[TDListenToAudio alloc] initWithAudioFileId:(int32_t)fileId duration:(int32_t)seconds]
		typedCompletion:nil];
}

@end
