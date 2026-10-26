#import "TGBotCommandsViewController.h"
#import "TGBotCommandsDataSource.h"
#import "TGBotCommandsScreen.h"

@interface TGBotCommandsViewController ()
@property (nonatomic, strong) TGBotCommandsDataSource *source;
@end

@implementation TGBotCommandsViewController

- (instancetype)initWithCommands:(NSArray *)commands onPick:(void (^)(NSString *command))onPick {
	TGBotCommandsDataSource *source = [[TGBotCommandsDataSource alloc] init];
	source.commands = commands;
	self = [super initWithBuilder:^{ return TGBotCommandsScreenBuild(source); } style:TGBotCommandsScreenStyle()];
	if (self) {
		self.source = source;
		__weak TGBotCommandsViewController *weakSelf = self;
		source.onPick = ^(NSString *command) {
			[weakSelf.navigationController popViewControllerAnimated:YES];
			onPick(command);
		};
	}
	return self;
}

@end
