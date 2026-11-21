#import <Foundation/Foundation.h>
#import "TGProfileStatisticsBridge.h"

@class TGStatisticsRowModel;

@protocol TGProfileStatisticsListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (void)selectModel:(TGStatisticsRowModel *)model;
- (NSString *)loadError;
- (BOOL)loading;
- (BOOL)didFail;
- (NSInteger)modeIndex;
- (NSArray *)modeTitles;
- (BOOL)showEmpty;
- (void)selectMode:(NSInteger)value;

@end

@interface TGProfileStatisticsListItem : NSObject <TGProfileStatisticsItem>

@property (nonatomic, copy) NSString *count;
@property (nonatomic, copy) NSString *detail;
@property (nonatomic, assign) double fraction;
@property (nonatomic, copy) NSString *identifier;
@property (nonatomic, assign) BOOL isChart;
@property (nonatomic, assign) BOOL isError;
@property (nonatomic, assign) BOOL isPersonPlain;
@property (nonatomic, assign) BOOL isPersonTap;
@property (nonatomic, assign) BOOL isPosterPlain;
@property (nonatomic, assign) BOOL isPosterTap;
@property (nonatomic, assign) BOOL isRecent;
@property (nonatomic, assign) BOOL isValue;
@property (nonatomic, copy) NSString *leftDate;
@property (nonatomic, copy) NSString *name;
@property (nonatomic, strong) id points;
@property (nonatomic, copy) NSString *rightDate;
@property (nonatomic, copy) NSString *sectionTitle;
@property (nonatomic, copy) NSString *subtitle;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, assign) long long userId;
@property (nonatomic, strong) TGStatisticsRowModel *model;

@end

@interface TGProfileStatisticsListBridge : NSObject <TGProfileStatisticsBridge>

@property (nonatomic, weak) id<TGProfileStatisticsListHandler> handler;
@property (nonatomic, copy) NSArray *models;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
