#import <Foundation/Foundation.h>
#import "TGWallpaperContent.h"

@protocol TGWallpaperItem <NSObject>

@property (nonatomic, readonly, copy) NSString *detail;
@property (nonatomic, readonly, copy) NSString *identifier;
@property (nonatomic, readonly, strong) id image;
@property (nonatomic, readonly, assign) BOOL isBlur;
@property (nonatomic, readonly, assign) BOOL isColour;
@property (nonatomic, readonly, assign) BOOL isCustom;
@property (nonatomic, readonly, assign) BOOL isGradient;
@property (nonatomic, readonly, assign) BOOL isImage;
@property (nonatomic, readonly, assign) BOOL isRemove;
@property (nonatomic, readonly, assign) BOOL isStatus;
@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, assign) BOOL value;

@end

@protocol TGWallpaperBridge <NSObject>

- (TGWallpaperContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (NSString *)accountFooter;
- (void)changeWallpaperBlurred:(BOOL)value;
- (void)confirmClearBackgroundList;
- (void)selectItem:(id<TGWallpaperItem>)item;
- (void)longPressItem:(id<TGWallpaperItem>)item;

@end
