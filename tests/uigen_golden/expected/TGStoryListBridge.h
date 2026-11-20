#import <Foundation/Foundation.h>
#import "TGStoryListContent.h"

@protocol TGStoryListItem <NSObject>

@property (nonatomic, readonly, copy) NSString *detail;
@property (nonatomic, readonly, assign) BOOL disclosureOnly;
@property (nonatomic, readonly, assign) BOOL disclosureWithLongPress;
@property (nonatomic, readonly, copy) NSString *identifier;
@property (nonatomic, readonly, assign) BOOL plainOnly;
@property (nonatomic, readonly, assign) BOOL plainWithLongPress;
@property (nonatomic, readonly, copy) NSString *title;

@end

@protocol TGStoryListBridge <NSObject>

- (TGStoryListContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (NSString *)pageTitle;
- (BOOL)isAlbumsList;
- (BOOL)canLoadMore;
- (void)createAlbumPressed;
- (void)loadMore;
- (void)selectItem:(id<TGStoryListItem>)item;
- (void)longPressItem:(id<TGStoryListItem>)item;

@end
