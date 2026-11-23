#import <Foundation/Foundation.h>
#import "TGWebPDecode.h"

@class UIImage;

typedef void (^TGWebPCoverPathLoader)(long long fileId, void (^completion)(NSString *path));
typedef void (^TGWebPCoverCompletion)(UIImage *image);

@interface TGWebPCoverLoader : NSObject
- (instancetype)initWithInFlight:(NSMutableSet *)inFlight
                      pathLoader:(TGWebPCoverPathLoader)pathLoader
                           scale:(CGFloat)scale
                          render:(TGWebPImageRender)render;
- (void)loadFileId:(long long)fileId side:(CGFloat)side key:(NSString *)key completion:(TGWebPCoverCompletion)completion;
- (void)invalidate;
@end
