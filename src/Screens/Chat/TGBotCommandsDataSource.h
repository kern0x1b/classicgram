#import <Foundation/Foundation.h>
#import "TGBotCommandsScreen.h"

@interface TGBotCommandsDataSource : NSObject <TGBotCommandsScreenSource>

@property (nonatomic, copy) NSArray *commands;
@property (nonatomic, copy) void (^onPick)(NSString *command);

@end
