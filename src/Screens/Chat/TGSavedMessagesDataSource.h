#import <UIKit/UIKit.h>
#import "TGSavedMessagesListBridge.h"

@class TGSavedMessagesViewController;

@interface TGSavedMessagesDataSource : NSObject <TGSavedMessagesListHandler>

@property (nonatomic, weak) TGSavedMessagesViewController *controller;
@property (nonatomic, weak) TGSavedMessagesListBridge *list;

- (void)start;
- (void)willAppear;
- (void)didDisappear;
- (void)resetCaches;

@end
