#import <Foundation/Foundation.h>
#import "TGStarsListContent.h"

@protocol TGStarsListItem <NSObject>

@property (nonatomic, readonly, copy) NSString *badge;
@property (nonatomic, readonly, assign) BOOL destructive;
@property (nonatomic, readonly, assign) BOOL isBadge;
@property (nonatomic, readonly, assign) BOOL isDisclosure;
@property (nonatomic, readonly, assign) BOOL isSubtitle;
@property (nonatomic, readonly, assign) BOOL isValueAction;
@property (nonatomic, readonly, assign) BOOL isValuePlain;
@property (nonatomic, readonly, assign) long long position;
@property (nonatomic, readonly, copy) NSString *subtitle;
@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, copy) NSString *value;

@end

@protocol TGStarsListBridge <NSObject>

- (TGStarsListContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (NSString *)screenTitle;
- (NSArray *)tabTitles;
- (NSInteger)selectedTab;
- (NSString *)commentText;
- (NSString *)emptyText;
- (BOOL)isLoading;
- (BOOL)hasMoreRows;
- (void)loadMoreRows;
- (void)selectTab:(NSInteger)value;
- (void)selectItem:(id<TGStarsListItem>)item;

@end
