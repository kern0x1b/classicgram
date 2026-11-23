#import <Foundation/Foundation.h>
#import "TGMediaBridge.h"

@class TGMediaRowModel;

@protocol TGMediaListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (void)selectModel:(TGMediaRowModel *)model;
- (void)longPressModel:(TGMediaRowModel *)model;
- (NSString *)screenTitle;
- (NSArray *)scopeTitles;
- (NSInteger)scope;
- (BOOL)searchVisible;
- (NSString *)emptyTitle;
- (id)emptyImage;
- (BOOL)hasMore;
- (BOOL)bannerVisible;
- (id)bannerView;
- (void)loadMore;
- (void)queryChanged:(NSString *)value;
- (void)runQuery;
- (void)selectScope:(NSInteger)value;

@end

@interface TGMediaListItem : NSObject <TGMediaItem>

@property (nonatomic, copy) NSString *detail;
@property (nonatomic, assign) BOOL hasDetails;
@property (nonatomic, assign) BOOL isGrid;
@property (nonatomic, assign) BOOL isList;
@property (nonatomic, assign) long long messageId;
@property (nonatomic, assign) BOOL noDetails;
@property (nonatomic, strong) id rowData;
@property (nonatomic, copy) NSString *sectionTitle;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) TGMediaRowModel *model;

@end

@interface TGMediaListBridge : NSObject <TGMediaBridge>

@property (nonatomic, weak) id<TGMediaListHandler> handler;
@property (nonatomic, copy) NSArray *models;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
