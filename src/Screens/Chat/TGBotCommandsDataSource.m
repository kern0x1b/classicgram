#import "TGBotCommandsDataSource.h"
#import "TGTableRow.h"

@interface TGBotCommandsDataSource ()
@property (nonatomic, assign) BOOL picked;
@end

@implementation TGBotCommandsDataSource

- (NSArray *)commandRows {
	NSMutableArray *rows = [NSMutableArray array];
	NSUInteger index = 0;
	for (NSDictionary *entry in self.commands) {
		NSString *command = entry[@"command"];
		NSString *description = entry[@"description"];
		dispatch_block_t action = command.length ? ^{ [self pickCommand:command]; } : nil;
		[rows addObject:[TGTableRow subtitleRowWithIdentifier:[NSString stringWithFormat:@"command.%lu", (unsigned long)index]
														title:[NSString stringWithFormat:@"/%@", command ?: @""]
													 subtitle:description.length ? description : nil
													   action:action]];
		index++;
	}
	return rows;
}

- (void)pickCommand:(NSString *)command {
	if (self.picked || !self.onPick)
		return;
	self.picked = YES;
	self.onPick(command);
}

@end
