#import <Foundation/Foundation.h>
#import "TGMediaContent.h"

@protocol TGMediaItem <NSObject>

@property (nonatomic, readonly, copy) NSString *detail;
@property (nonatomic, readonly, assign) BOOL hasDetails;
@property (nonatomic, readonly, assign) BOOL isGrid;
@property (nonatomic, readonly, assign) BOOL isList;
@property (nonatomic, readonly, assign) long long messageId;
@property (nonatomic, readonly, assign) BOOL noDetails;
@property (nonatomic, readonly, strong) id rowData;
@property (nonatomic, readonly, copy) NSString *sectionTitle;
@property (nonatomic, readonly, copy) NSString *title;

@end

@protocol TGMediaBridge <NSObject>

- (TGMediaContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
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
- (void)selectItem:(id<TGMediaItem>)item;
- (void)longPressItem:(id<TGMediaItem>)item;

@end
