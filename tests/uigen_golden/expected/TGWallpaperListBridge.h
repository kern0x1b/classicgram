#import <Foundation/Foundation.h>
#import "TGWallpaperBridge.h"

@class NSDictionary;

@protocol TGWallpaperListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSDictionary *modelsByList, NSError *error))completion;
- (void)selectAccountRowsModel:(NSDictionary *)model;
- (void)longPressAccountRowsModel:(NSDictionary *)model;
- (void)selectBuiltinRowsModel:(NSDictionary *)model;
- (void)selectChooserRowsModel:(NSDictionary *)model;
- (NSString *)accountFooter;
- (void)changeWallpaperBlurred:(BOOL)value;
- (void)confirmClearBackgroundList;

@end

@interface TGWallpaperListItem : NSObject <TGWallpaperItem>

@property (nonatomic, copy) NSString *detail;
@property (nonatomic, copy) NSString *identifier;
@property (nonatomic, strong) id image;
@property (nonatomic, assign) BOOL isBlur;
@property (nonatomic, assign) BOOL isColour;
@property (nonatomic, assign) BOOL isCustom;
@property (nonatomic, assign) BOOL isGradient;
@property (nonatomic, assign) BOOL isImage;
@property (nonatomic, assign) BOOL isRemove;
@property (nonatomic, assign) BOOL isStatus;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, assign) BOOL value;
@property (nonatomic, strong) id model;
@property (nonatomic, assign) NSUInteger listIndex;

@end

@interface TGWallpaperListBridge : NSObject <TGWallpaperBridge>

@property (nonatomic, weak) id<TGWallpaperListHandler> handler;
@property (nonatomic, copy) NSArray *accountRowsModels;
@property (nonatomic, copy) NSArray *builtinRowsModels;
@property (nonatomic, copy) NSArray *chooserRowsModels;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
