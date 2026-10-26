#import "TGTableScreenController.h"

@interface TGBotCommandsViewController : TGTableScreenController

- (instancetype)initWithCommands:(NSArray *)commands onPick:(void (^)(NSString *command))onPick;

@end
