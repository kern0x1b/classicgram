#import <Foundation/Foundation.h>

@interface TGPollVoteStatisticsContent : NSObject

@property (nonatomic, copy) NSArray *chartPoints;
@property (nonatomic, assign) BOOL hasChart;
@property (nonatomic, assign) BOOL isLoading;
@property (nonatomic, copy) NSString *leftDateText;
@property (nonatomic, copy) NSString *rightDateText;

@end
