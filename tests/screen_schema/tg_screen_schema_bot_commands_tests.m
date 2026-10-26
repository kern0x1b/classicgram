#import "tg_screen_schema_bot_commands_tests.h"
#import <Foundation/Foundation.h>
#import "TGBotCommandsDataSource.h"
#import "TGBotCommandsScreen.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"

static NSArray *TGScreenSchemaBotCommandList(void) {
	return @[
		@{@"command": @"start", @"description": @"Start the bot"},
		@{@"command": @"help", @"description": @""},
	];
}

static TGBotCommandsDataSource *TGScreenSchemaBotCommandsSource(NSArray *commands, void (^onPick)(NSString *command)) {
	TGBotCommandsDataSource *source = [[TGBotCommandsDataSource alloc] init];
	source.commands = commands;
	source.onPick = onPick;
	return source;
}

TGTestOutcome TGScreenSchemaBotCommandsTestShape(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableScreen *screen = TGBotCommandsScreenBuild(TGScreenSchemaBotCommandsSource(TGScreenSchemaBotCommandList(), nil));
	TGTestExpectTrue(&outcome, [screen.title isEqualToString:@"Commands"], "the bot commands screen is titled Commands");
	TGTestExpectEqualInteger(&outcome, screen.sections.count, 1, "the bot commands screen has one section");

	TGTableSection *commands = screen.sections[0];
	TGTestExpectEqualInteger(&outcome, commands.rows.count, 2, "each command is one row");
	TGTableRow *start = commands.rows[0];
	TGTestExpectTrue(&outcome, start.kind == TGTableRowKindSubtitle && [start.title isEqualToString:@"/start"]
		&& [start.detail isEqualToString:@"Start the bot"], "a command row is a subtitle row titled with its slash command");
	TGTableRow *help = commands.rows[1];
	TGTestExpectTrue(&outcome, help.detail == nil, "a command without a description has no subtitle");
	return outcome;
}

TGTestOutcome TGScreenSchemaBotCommandsTestPick(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSMutableArray *picked = [NSMutableArray array];
	TGTableScreen *screen = TGBotCommandsScreenBuild(TGScreenSchemaBotCommandsSource(TGScreenSchemaBotCommandList(), ^(NSString *command) {
		[picked addObject:command];
	}));
	TGTableRow *start = ((TGTableSection *)screen.sections[0]).rows[0];
	start.action();
	start.action();
	TGTestExpectTrue(&outcome, [[picked componentsJoinedByString:@","] isEqualToString:@"start"],
		"tapping a command picks it once");

	TGTableScreen *unnamed = TGBotCommandsScreenBuild(TGScreenSchemaBotCommandsSource(@[@{@"command": @"", @"description": @"x"}], nil));
	TGTableRow *blank = ((TGTableSection *)unnamed.sections[0]).rows[0];
	TGTestExpectTrue(&outcome, blank.action == nil, "a command without a name has no action");
	return outcome;
}
