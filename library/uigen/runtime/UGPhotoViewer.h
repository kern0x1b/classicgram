#import <UIKit/UIKit.h>

@protocol UGTablePhotoSource <NSObject>

- (UIView *)photoSourceView;

@end

@interface UGPhotoItem : NSObject

+ (instancetype)photoWithImage:(UIImage *)image needsDownload:(BOOL)needsDownload;

@property (nonatomic, strong) UIImage *image;
@property (nonatomic, assign) BOOL needsDownload;

@end

@interface UGPhotoViewerData : NSObject

@property (nonatomic, copy) NSArray *photos;
@property (nonatomic, assign) NSInteger index;
@property (nonatomic, assign) BOOL hidden;
@property (nonatomic, copy) void (^pageChanged)(NSInteger index);
@property (nonatomic, copy) void (^longPressed)(NSInteger index, CGPoint point);
@property (nonatomic, copy) void (^photoRequested)(NSInteger index);

@end

@interface UGPhotoViewer : NSObject <UIScrollViewDelegate>

+ (instancetype)viewerWithData:(UGPhotoViewerData *)data;

@property (nonatomic, assign, readonly, getter=isPresented) BOOL presented;

- (void)updateWithData:(UGPhotoViewerData *)data;
- (void)presentFromView:(UIView *)sourceView inView:(UIView *)host;
- (void)dismiss;

@end
