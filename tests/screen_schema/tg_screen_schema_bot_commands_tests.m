#import "tg_screen_schema_bot_commands_tests.h"
#import <Foundation/Foundation.h>
#import "TGBotCommandFields.h"

TGTestOutcome TGScreenSchemaBotCommandsTestShape(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, [TGBotCommandTitle(@"start") isEqualToString:@"/start"], "a command row is titled with its slash command");
	TGTestExpectTrue(&outcome, [TGBotCommandDescription(@"Start the bot") isEqualToString:@"Start the bot"], "a command keeps its description as the subtitle");
	TGTestExpectTrue(&outcome, TGBotCommandDescription(@"") == nil, "a command without a description has no subtitle");
	TGTestExpectTrue(&outcome, TGBotCommandDescription(nil) == nil, "a command with a missing description has no subtitle");
	return outcome;
}

TGTestOutcome TGScreenSchemaBotCommandsTestPick(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, [TGBotCommandName(@"start") isEqualToString:@"start"], "a command's name is read as it is");
	TGTestExpectTrue(&outcome, [TGBotCommandName(nil) isEqualToString:@""], "a command with no name has an empty name");
	return outcome;
}
