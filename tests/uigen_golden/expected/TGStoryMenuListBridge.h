#import <Foundation/Foundation.h>
#import "TGStoryMenuBridge.h"

@class TGStoryMenuRowModel;

@protocol TGStoryMenuListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSDictionary *modelsByList, NSError *error))completion;
- (void)selectLibraryModel:(TGStoryMenuRowModel *)model;
- (void)selectSettingsModel:(TGStoryMenuRowModel *)model;
- (NSString *)screenTitle;

@end

@interface TGStoryMenuListItem : NSObject <TGStoryMenuItem>

@property (nonatomic, copy) NSString *detail;
@property (nonatomic, copy) NSString *identifier;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) id model;
@property (nonatomic, assign) NSUInteger listIndex;

@end

@interface TGStoryMenuListBridge : NSObject <TGStoryMenuBridge>

@property (nonatomic, weak) id<TGStoryMenuListHandler> handler;
@property (nonatomic, copy) NSArray *libraryModels;
@property (nonatomic, copy) NSArray *settingsModels;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
