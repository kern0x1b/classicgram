#import <Foundation/Foundation.h>
#import "TGStoryListBridge.h"

@class TGStoryListRowModel;

@protocol TGStoryListListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (void)selectModel:(TGStoryListRowModel *)model;
- (void)longPressModel:(TGStoryListRowModel *)model;
- (NSString *)pageTitle;
- (BOOL)isAlbumsList;
- (BOOL)canLoadMore;
- (void)createAlbumPressed;
- (void)loadMore;

@end

@interface TGStoryListListItem : NSObject <TGStoryListItem>

@property (nonatomic, copy) NSString *detail;
@property (nonatomic, assign) BOOL disclosureOnly;
@property (nonatomic, assign) BOOL disclosureWithLongPress;
@property (nonatomic, copy) NSString *identifier;
@property (nonatomic, assign) BOOL plainOnly;
@property (nonatomic, assign) BOOL plainWithLongPress;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) TGStoryListRowModel *model;

@end

@interface TGStoryListListBridge : NSObject <TGStoryListBridge>

@property (nonatomic, weak) id<TGStoryListListHandler> handler;
@property (nonatomic, copy) NSArray *models;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
