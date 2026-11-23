#import <Foundation/Foundation.h>
#import "TGReactionListBridge.h"

@class TGReactionRowData;

@protocol TGReactionListListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (void)selectModel:(TGReactionRowData *)model;
- (void)longPressModel:(TGReactionRowData *)model;
- (NSString *)reactorsTitle;
- (NSArray *)filterTitles;
- (NSInteger)selectedFilterIndex;
- (BOOL)isLoading;
- (BOOL)hasMoreRows;
- (void)close;
- (void)loadMoreRows;
- (void)selectFilter:(NSInteger)value;

@end

@interface TGReactionListListItem : NSObject <TGReactionListItem>

@property (nonatomic, copy) NSString *emoji;
@property (nonatomic, copy) NSString *name;
@property (nonatomic, strong) id photo;
@property (nonatomic, assign) NSInteger position;
@property (nonatomic, assign) long long senderId;
@property (nonatomic, strong) TGReactionRowData *model;

@end

@interface TGReactionListListBridge : NSObject <TGReactionListBridge>

@property (nonatomic, weak) id<TGReactionListListHandler> handler;
@property (nonatomic, copy) NSArray *models;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
