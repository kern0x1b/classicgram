#import <Foundation/Foundation.h>
#import "TGOwnedSetsBridge.h"

@class TGTableStickerSetRowData;

@protocol TGOwnedSetsListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (void)selectModel:(TGTableStickerSetRowData *)model;
- (NSString *)setsFooter;
- (BOOL)isLoading;
- (BOOL)canLoadMore;
- (void)createTapped;
- (void)loadMoreSets;

@end

@interface TGOwnedSetsListItem : NSObject <TGOwnedSetsItem>

@property (nonatomic, copy) NSString *countText;
@property (nonatomic, strong) id cover;
@property (nonatomic, assign) long long setId;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) TGTableStickerSetRowData *model;

@end

@interface TGOwnedSetsListBridge : NSObject <TGOwnedSetsBridge>

@property (nonatomic, weak) id<TGOwnedSetsListHandler> handler;
@property (nonatomic, copy) NSArray *models;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
