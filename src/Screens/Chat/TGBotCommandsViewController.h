#import "TGBotCommandsController.h"

@interface TGBotCommandsViewController : TGBotCommandsController

- (instancetype)initWithCommands:(NSArray *)commands onPick:(void (^)(NSString *command))onPick;

@end
