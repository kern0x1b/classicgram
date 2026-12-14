#import <UIKit/UIKit.h>

@interface TGLottieAnimation : NSObject

@property (nonatomic, readonly) NSArray *reversedLayers;
@property (nonatomic, readonly) NSDictionary *layersByIndex;
@property (nonatomic, readonly) double inPoint;
@property (nonatomic, readonly) double outPoint;
@property (nonatomic, readonly) double frameRate;
@property (nonatomic, readonly) CGSize canvas;

+ (void)loadFileAtPath:(NSString *)path completion:(void (^)(TGLottieAnimation *animation))completion;

@end

NSArray *TGLottieValueAt(NSDictionary *prop, double frame, NSMapTable *cursors);
double TGLottieScalarAt(NSDictionary *prop, double frame, double defaultValue, NSMapTable *cursors);
void TGLottieGradientColourAt(NSArray *stops, NSInteger stopCount, CGFloat at, CGFloat *out);
CGFloat TGLottieGradientAlphaAt(NSArray *stops, NSInteger stopCount, NSInteger transparencyStops, CGFloat at);
