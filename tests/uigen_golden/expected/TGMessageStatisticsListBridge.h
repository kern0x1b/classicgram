#import <Foundation/Foundation.h>
#import "TGMessageStatisticsBridge.h"

@class TGStatisticsGraphRowModel;

@protocol TGMessageStatisticsListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (NSString *)loadError;
- (BOOL)loading;
- (BOOL)didFail;

@end

@interface TGMessageStatisticsListItem : NSObject <TGMessageStatisticsItem>

@property (nonatomic, copy) NSString *identifier;
@property (nonatomic, assign) BOOL isChart;
@property (nonatomic, assign) BOOL isError;
@property (nonatomic, assign) BOOL isTitle;
@property (nonatomic, copy) NSString *leftDate;
@property (nonatomic, strong) id points;
@property (nonatomic, copy) NSString *rightDate;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) TGStatisticsGraphRowModel *model;

@end

@interface TGMessageStatisticsListBridge : NSObject <TGMessageStatisticsBridge>

@property (nonatomic, weak) id<TGMessageStatisticsListHandler> handler;
@property (nonatomic, copy) NSArray *models;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
