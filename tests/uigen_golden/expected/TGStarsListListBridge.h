#import <Foundation/Foundation.h>
#import "TGStarsListBridge.h"

@class NSDictionary;

@protocol TGStarsListListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (void)selectModel:(NSDictionary *)model;
- (NSString *)screenTitle;
- (NSArray *)tabTitles;
- (NSInteger)selectedTab;
- (NSString *)commentText;
- (NSString *)emptyText;
- (BOOL)isLoading;
- (BOOL)hasMoreRows;
- (void)loadMoreRows;
- (void)selectTab:(NSInteger)value;

@end

@interface TGStarsListListItem : NSObject <TGStarsListItem>

@property (nonatomic, copy) NSString *badge;
@property (nonatomic, assign) BOOL destructive;
@property (nonatomic, assign) BOOL isBadge;
@property (nonatomic, assign) BOOL isDisclosure;
@property (nonatomic, assign) BOOL isSubtitle;
@property (nonatomic, assign) BOOL isValueAction;
@property (nonatomic, assign) BOOL isValuePlain;
@property (nonatomic, assign) long long position;
@property (nonatomic, copy) NSString *subtitle;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *value;
@property (nonatomic, strong) NSDictionary *model;

@end

@interface TGStarsListListBridge : NSObject <TGStarsListBridge>

@property (nonatomic, weak) id<TGStarsListListHandler> handler;
@property (nonatomic, copy) NSArray *models;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
