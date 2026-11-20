#import "TGSessionDetailController.h"

@class TDSession;
@class TGSessionDetailViewController;

@protocol TGSessionDetailDelegate <NSObject>
- (void)sessionDetailDidChangeSessions:(TGSessionDetailViewController *)controller;
- (void)sessionDetail:(TGSessionDetailViewController *)controller didTerminateSession:(TDSession *)session;
@end

@interface TGSessionDetailViewController : TGSessionDetailController

@property (nonatomic, weak) id<TGSessionDetailDelegate> detailDelegate;

- (instancetype)initWithSession:(TDSession *)session;

@end
