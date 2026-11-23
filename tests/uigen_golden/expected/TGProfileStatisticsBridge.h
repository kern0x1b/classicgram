#import <Foundation/Foundation.h>
#import "TGProfileStatisticsContent.h"

@protocol TGProfileStatisticsItem <NSObject>

@property (nonatomic, readonly, copy) NSString *count;
@property (nonatomic, readonly, copy) NSString *detail;
@property (nonatomic, readonly, assign) double fraction;
@property (nonatomic, readonly, copy) NSString *identifier;
@property (nonatomic, readonly, assign) BOOL isChart;
@property (nonatomic, readonly, assign) BOOL isError;
@property (nonatomic, readonly, assign) BOOL isPersonPlain;
@property (nonatomic, readonly, assign) BOOL isPersonTap;
@property (nonatomic, readonly, assign) BOOL isPosterPlain;
@property (nonatomic, readonly, assign) BOOL isPosterTap;
@property (nonatomic, readonly, assign) BOOL isRecent;
@property (nonatomic, readonly, assign) BOOL isValue;
@property (nonatomic, readonly, copy) NSString *leftDate;
@property (nonatomic, readonly, copy) NSString *name;
@property (nonatomic, readonly, strong) id points;
@property (nonatomic, readonly, copy) NSString *rightDate;
@property (nonatomic, readonly, copy) NSString *sectionTitle;
@property (nonatomic, readonly, copy) NSString *subtitle;
@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, assign) long long userId;

@end

@protocol TGProfileStatisticsBridge <NSObject>

- (TGProfileStatisticsContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (NSString *)loadError;
- (BOOL)loading;
- (BOOL)didFail;
- (NSInteger)modeIndex;
- (NSArray *)modeTitles;
- (BOOL)showEmpty;
- (void)selectMode:(NSInteger)value;
- (void)selectItem:(id<TGProfileStatisticsItem>)item;

@end
