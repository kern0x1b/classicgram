#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@class TDFile;
@class TDMessage;

@interface TGMessageMediaSize : NSObject

@property (nonatomic, readonly) int64_t fileId;
@property (nonatomic, readonly) NSInteger width;
@property (nonatomic, readonly) NSInteger height;

@end

@interface TGMessageMedia : NSObject

@property (nonatomic, readonly, nullable) NSNumber *fileId;
@property (nonatomic, readonly, nullable, copy) NSString *uniqueId;
@property (nonatomic, readonly, nullable) NSNumber *thumbnailFileId;
@property (nonatomic, readonly, nullable) NSNumber *width;
@property (nonatomic, readonly, nullable) NSNumber *height;
@property (nonatomic, readonly, copy) NSArray<TGMessageMediaSize *> *sizes;
@property (nonatomic, readonly, copy) NSString *fileName;
@property (nonatomic, readonly, copy) NSString *mimeType;
@property (nonatomic, readonly, copy) NSString *fileExtension;
@property (nonatomic, readonly, nullable) TDFile *mainFile;
@property (nonatomic, readonly) NSInteger duration;
@property (nonatomic, readonly, copy) NSData *waveform;
@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, copy) NSString *performer;
@property (nonatomic, readonly) int64_t stickerSetId;
@property (nonatomic, readonly) BOOL isAnimatedSticker;
@property (nonatomic, readonly) long long fileSize;
@property (nonatomic, readonly) long long downloadedSize;
@property (nonatomic, readonly) BOOL isDownloaded;
@property (nonatomic, readonly) BOOL isDownloading;
@property (nonatomic, readonly, copy) NSString *localPath;

+ (instancetype)mediaOf:(nullable TDMessage *)message;

@end

NS_ASSUME_NONNULL_END
