#import <Foundation/Foundation.h>
#import "TGReactionListContent.h"

@protocol TGReactionListItem <NSObject>

@property (nonatomic, readonly, copy) NSString *emoji;
@property (nonatomic, readonly, copy) NSString *name;
@property (nonatomic, readonly, strong) id photo;
@property (nonatomic, readonly, assign) NSInteger position;
@property (nonatomic, readonly, assign) long long senderId;

@end

@protocol TGReactionListBridge <NSObject>

- (TGReactionListContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (NSString *)reactorsTitle;
- (NSArray *)filterTitles;
- (NSInteger)selectedFilterIndex;
- (BOOL)isLoading;
- (BOOL)hasMoreRows;
- (void)close;
- (void)loadMoreRows;
- (void)selectFilter:(NSInteger)value;
- (void)selectItem:(id<TGReactionListItem>)item;
- (void)longPressItem:(id<TGReactionListItem>)item;

@end
