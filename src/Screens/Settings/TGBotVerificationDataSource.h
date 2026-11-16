#import <Foundation/Foundation.h>

@class TGBotVerificationContent;
@class TGTableScreenController;

@interface TGBotVerificationDataSource : NSObject

@property (nonatomic, weak) TGTableScreenController *controller;

- (TGBotVerificationContent *)content;
- (void)askForBotUsername;
- (void)askForGrantTarget;
- (void)askForRevokeTarget;

@end
