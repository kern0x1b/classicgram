#import <Foundation/Foundation.h>
#import "TGWallpaperGradientContent.h"

@protocol TGWallpaperGradientItem <NSObject>

@property (nonatomic, readonly, assign) NSInteger bottomColor;
@property (nonatomic, readonly, copy) NSString *identifier;
@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, assign) NSInteger topColor;
@property (nonatomic, readonly, assign) BOOL selected;

@end

@protocol TGWallpaperGradientBridge <NSObject>

- (TGWallpaperGradientContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (NSInteger)topColor;
- (NSInteger)bottomColor;
- (NSInteger)rotation;
- (void)selectItem:(id<TGWallpaperGradientItem>)item;

@end
