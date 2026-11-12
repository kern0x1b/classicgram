#import <Foundation/Foundation.h>

@class TDLinkPreview;

NS_ASSUME_NONNULL_BEGIN

@interface TGLinkPreviewPresentation : NSObject

@property (nonatomic, readonly, nullable, copy) NSString *url;
@property (nonatomic, readonly, nullable, copy) NSString *displayUrl;
@property (nonatomic, readonly, nullable, copy) NSString *siteName;
@property (nonatomic, readonly, nullable, copy) NSString *title;
@property (nonatomic, readonly, nullable, copy) NSString *bodyText;
@property (nonatomic, readonly, nullable, strong) NSNumber *photoFileId;
@property (nonatomic, readonly) BOOL hasInstantView;
@property (nonatomic, readonly) BOOL hasLargeMedia;
@property (nonatomic, readonly) BOOL showLargeMedia;
@property (nonatomic, readonly) BOOL showMediaAboveDescription;
@property (nonatomic, readonly) BOOL showAboveText;

+ (nullable instancetype)presentationWithLinkPreview:(nullable TDLinkPreview *)preview;

- (instancetype)initWithURL:(nullable NSString *)url
				 displayUrl:(nullable NSString *)displayUrl
				   siteName:(nullable NSString *)siteName
					  title:(nullable NSString *)title
				   bodyText:(nullable NSString *)bodyText
				photoFileId:(nullable NSNumber *)photoFileId
			 hasInstantView:(BOOL)hasInstantView
			  hasLargeMedia:(BOOL)hasLargeMedia
			 showLargeMedia:(BOOL)showLargeMedia
  showMediaAboveDescription:(BOOL)showMediaAboveDescription
			 showAboveText:(BOOL)showAboveText NS_DESIGNATED_INITIALIZER;

- (instancetype)init NS_UNAVAILABLE;

@end

NS_ASSUME_NONNULL_END
