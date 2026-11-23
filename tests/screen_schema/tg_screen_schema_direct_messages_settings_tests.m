#import "tg_screen_schema_direct_messages_settings_tests.h"
#import <Foundation/Foundation.h>
#import "TGDirectMessagesSettingsDataSource.h"
#import "TGDirectMessagesSettingsContent.h"
#import "TGStrings.h"

static TGDirectMessagesSettingsDataSource *TGScreenSchemaDMSource(BOOL enabled, BOOL topics) {
	TGDirectMessagesSettingsDataSource *source = [[TGDirectMessagesSettingsDataSource alloc] init];
	source.messagesEnabled = enabled;
	source.topicsChatId = topics ? 42 : 0;
	source.chatTitle = @"Direct Messages";
	return source;
}

TGTestOutcome TGScreenSchemaDirectMessagesSettingsTestShape(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGDirectMessagesSettingsContent *content = [TGScreenSchemaDMSource(YES, YES) content];
	TGTestExpectTrue(&outcome, [content.screenTitle isEqualToString:@"Direct Messages"],
		"the direct messages content takes its title from the chat");
	TGTestExpectTrue(&outcome, content.isEnabled && content.hasDetailSection,
		"an enabled screen shows the accept switch on and the details section");
	TGTestExpectTrue(&outcome, content.hasTopicsChat, "a topics chat shows the open topics row");
	TGTestExpectTrue(&outcome, [content.priceFooterText isEqualToString:TGStr_ChannelMessages_PriceSectionFooterValue(@"85")],
		"the details footer is the commission text for the default 85 percent");
	TGTestExpectTrue(&outcome, [content.priceRowDetailText isEqualToString:TGStr_Chat_PostSuggestion_PriceFree()],
		"a price of zero stars shows the free price");
	TGTestExpectTrue(&outcome, [content.starCountText isEqualToString:@"0"], "a price of zero stars is zero in the prompt");

	return outcome;
}

TGTestOutcome TGScreenSchemaDirectMessagesSettingsTestDisabledAndNoTopics(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGDirectMessagesSettingsContent *disabled = [TGScreenSchemaDMSource(NO, YES) content];
	TGTestExpectTrue(&outcome, !disabled.isEnabled && !disabled.hasDetailSection,
		"a disabled screen hides the details section");

	TGDirectMessagesSettingsContent *noTopics = [TGScreenSchemaDMSource(YES, NO) content];
	TGTestExpectTrue(&outcome, !noTopics.hasTopicsChat, "the open topics row is hidden without a topics chat");

	return outcome;
}

TGTestOutcome TGScreenSchemaDirectMessagesSettingsTestPricePrompt(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGDirectMessagesSettingsDataSource *source = TGScreenSchemaDMSource(YES, NO);
	NSMutableArray *changes = [NSMutableArray array];
	__block NSInteger refreshes = 0;
	source.screenChanged = ^{
		refreshes++;
	};
	source.onChange = ^(BOOL enabled, NSInteger starCount, void (^completion)(BOOL ok)) {
		[changes addObject:[NSString stringWithFormat:@"%d:%ld", enabled, (long)starCount]];
		completion(YES);
	};
	__block BOOL finished = NO;
	[source setStarCount:@"55" completion:^(BOOL success) {
		finished = success;
	}];
	TGTestExpectEqualInteger(&outcome, source.starCount, 55, "saving the price sets the star count from the entered text");
	TGTestExpectTrue(&outcome, [[changes componentsJoinedByString:@","] isEqualToString:@"1:55"],
		"the price change goes to the controller with the enabled state and the new count");
	TGTestExpectTrue(&outcome, finished, "the price prompt finishes successfully");

	source.onChange = ^(BOOL enabled, NSInteger starCount, void (^completion)(BOOL ok)) {
		completion(NO);
	};
	[source setStarCount:@"9" completion:^(BOOL success) {
		finished = success;
	}];
	TGTestExpectEqualInteger(&outcome, source.starCount, 55, "a rejected price is put back to the saved count");
	TGTestExpectTrue(&outcome, !finished, "a rejected price prompt reports the failure");
	TGTestExpectEqualInteger(&outcome, refreshes, 3, "the screen is refreshed for each price change and for the rollback");

	return outcome;
}

TGTestOutcome TGScreenSchemaDirectMessagesSettingsTestRouting(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGDirectMessagesSettingsDataSource *source = TGScreenSchemaDMSource(YES, YES);
	NSMutableArray *calls = [NSMutableArray array];
	source.onChange = ^(BOOL enabled, NSInteger starCount, void (^completion)(BOOL ok)) {
		[calls addObject:[NSString stringWithFormat:@"change:%d:%ld", enabled, (long)starCount]];
		completion(YES);
	};
	source.onOpenTopics = ^{
		[calls addObject:@"topics"];
	};
	[source setEnabled:NO];
	[source setStarCount:@"55" completion:^(BOOL success) {
	}];
	[source openTopics];
	TGTestExpectTrue(&outcome, [[calls componentsJoinedByString:@","] isEqualToString:@"change:0:0,change:0:55,topics"],
		"the accept switch, the price and the topics row route to the controller in order");

	return outcome;
}
