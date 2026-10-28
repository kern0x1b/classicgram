#import <UIKit/UIKit.h>
#import "TGSessionDetailScreen.h"

@class TDSession;
@class TGSessionDetailViewController;

@interface TGSessionDetailDataSource : NSObject <TGSessionDetailScreenSource>

@property (nonatomic, weak) TGSessionDetailViewController *controller;

- (instancetype)initWithSession:(TDSession *)session;
- (void)reload;
- (void)dismissSheet;

@end
