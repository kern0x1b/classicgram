#import "TGBotCommandsViewController.h"
#import "TGBotCommandsListBridge.h"
#import "TGBotCommandsModels.h"
#import "TGBotCommandFields.h"

@interface TGBotCommandsViewController () <TGBotCommandsListHandler>
@property (nonatomic, strong) TGBotCommandsListBridge *list;
@property (nonatomic, copy) NSArray *commands;
@property (nonatomic, copy) void (^onPick)(NSString *command);
@property (nonatomic, assign) BOOL picked;
@end

@implementation TGBotCommandsViewController

- (instancetype)initWithCommands:(NSArray *)commands onPick:(void (^)(NSString *command))onPick {
	TGBotCommandsListBridge *list = [[TGBotCommandsListBridge alloc] init];
	self = [super initWithBridge:list];
	if (self) {
		self.list = list;
		list.handler = self;
		self.commands = commands;
		self.onPick = onPick;
	}
	return self;
}

- (void)loadModelsWithCompletion:(void (^)(TGBotCommandsModels *container, NSError *error))completion {
	TGBotCommandsModels *container = [[TGBotCommandsModels alloc] init];
	container.models = self.commands;
	completion(container, nil);
}

- (void)selectModel:(NSDictionary *)model {
	NSString *command = TGBotCommandName(model[@"command"]);
	if (!command.length || self.picked)
		return;
	self.picked = YES;
	[self.navigationController popViewControllerAnimated:YES];
	self.onPick(command);
}

@end
