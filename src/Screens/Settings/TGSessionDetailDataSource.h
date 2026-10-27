#import <UIKit/UIKit.h>
#import "TGSessionDetailScreen.h"

@class TGSessionDetailViewController;

@interface TGSessionDetailDataSource : NSObject <TGSessionDetailScreenSource>

@property (nonatomic, weak) TGSessionDetailViewController *controller;

- (instancetype)initWithSession:(NSDictionary *)session;
- (void)reload;
- (void)dismissSheet;

@end
