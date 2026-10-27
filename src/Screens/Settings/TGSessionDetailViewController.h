#import "TGTableScreenController.h"

@class TGSessionDetailViewController;

@protocol TGSessionDetailDelegate <NSObject>
- (void)sessionDetailDidChangeSessions:(TGSessionDetailViewController *)controller;
- (void)sessionDetail:(TGSessionDetailViewController *)controller didTerminateSession:(NSDictionary *)session;
@end

@interface TGSessionDetailViewController : TGTableScreenController

@property (nonatomic, weak) id<TGSessionDetailDelegate> detailDelegate;

- (instancetype)initWithSession:(NSDictionary *)session;

@end
