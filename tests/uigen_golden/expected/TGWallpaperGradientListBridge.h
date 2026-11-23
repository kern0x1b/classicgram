#import <Foundation/Foundation.h>
#import "TGWallpaperGradientBridge.h"

@class NSDictionary;

@protocol TGWallpaperGradientListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (void)selectModel:(NSDictionary *)model;
- (BOOL)isSelectedModel:(NSDictionary *)model;
- (NSInteger)topColor;
- (NSInteger)bottomColor;
- (NSInteger)rotation;

@end

@interface TGWallpaperGradientListItem : NSObject <TGWallpaperGradientItem>

@property (nonatomic, assign) BOOL selected;
@property (nonatomic, assign) NSInteger bottomColor;
@property (nonatomic, copy) NSString *identifier;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, assign) NSInteger topColor;
@property (nonatomic, strong) NSDictionary *model;

@end

@interface TGWallpaperGradientListBridge : NSObject <TGWallpaperGradientBridge>

@property (nonatomic, weak) id<TGWallpaperGradientListHandler> handler;
@property (nonatomic, copy) NSArray *models;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
