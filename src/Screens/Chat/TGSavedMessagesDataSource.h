#import <UIKit/UIKit.h>
#import "TGSavedMessagesScreen.h"

@class TGSavedMessagesViewController;

@interface TGSavedMessagesDataSource : NSObject <TGSavedMessagesScreenSource>

@property (nonatomic, weak) TGSavedMessagesViewController *controller;

- (void)start;
- (void)willAppear;
- (void)didDisappear;
- (void)resetCaches;

@end
