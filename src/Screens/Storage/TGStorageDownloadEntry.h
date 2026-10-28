#import <Foundation/Foundation.h>

@class TDFile;
@class TDFileDownload;
@class TDMessage;

@interface TGStorageDownloadEntry : NSObject

@property (nonatomic, readonly, assign) int32_t fileId;
@property (nonatomic, readonly, copy, nullable) NSString *name;
@property (nonatomic, readonly, strong, nullable) NSNumber *size;
@property (nonatomic, readonly, strong, nullable) NSNumber *downloaded;
@property (nonatomic, readonly, copy, nullable) NSString *kindLabel;
@property (nonatomic, readonly, assign) BOOL isPaused;
@property (nonatomic, readonly, assign) BOOL isComplete;

+ (instancetype)entryWithDownload:(TDFileDownload *)download;

@end

TDFile *TGStorageDownloadFileInMessage(TDMessage *message, int32_t fileId);
NSString *TGStorageDownloadNameInMessage(TDMessage *message);
BOOL TGStorageDownloadsListShowsFileId(NSArray *entries, int32_t fileId);
