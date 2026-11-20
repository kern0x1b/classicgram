#import "tg_screen_schema_connected_websites_tests.h"
#import <Foundation/Foundation.h>
#import "TGConnectedWebsitesItem.h"
#import "TGConnectedWebsitesItemBuilder.h"
#import "TGConnectedWebsiteFields.h"
#import "TDLib.h"
#import "TGStrings.h"

static NSArray *TGScreenSchemaConnectedWebsitesSites(void) {
	return @[ [[TDConnectedWebsite alloc] initWithJSON:@{@"id" : @7,
		@"domain_name" : @"shop.example",
		@"bot_user_id" : @5}] ];
}

TGTestOutcome TGScreenSchemaConnectedWebsitesTestScreen(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGConnectedWebsiteHeaderText(0) == nil,
		"an empty list has no header");
	TGTestExpectTrue(&outcome, [TGConnectedWebsiteHeaderText(1) isEqualToString:TGStr_AuthSessions_LoggedInWithTelegram()],
		"a list of websites is headed by the connected websites title");
	TGTestExpectTrue(&outcome, [TGConnectedWebsiteFooterText(YES, NO, 0) isEqualToString:TGStr_AuthSessions_NoConnectedWebsites()],
		"an empty list says no website is connected");
	TGTestExpectTrue(&outcome, [TGConnectedWebsiteFooterText(NO, NO, 0) isEqualToString:TGStr_Channel_NotificationLoading()],
		"a list still loading says so in its footer");
	TGTestExpectTrue(&outcome, [TGConnectedWebsiteFooterText(NO, YES, 0) isEqualToString:TGStr_AuthSessions_ConnectedWebsitesLoadFailed()],
		"a failed load says the list could not be loaded");
	TGTestExpectTrue(&outcome, [TGConnectedWebsiteFooterText(YES, NO, 1) isEqualToString:TGStr_AuthSessions_SwipeToDisconnectWebsite()],
		"a list of websites says how to disconnect one");

	return outcome;
}

TGTestOutcome TGScreenSchemaConnectedWebsitesTestRows(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGConnectedWebsitesItem *site = [TGConnectedWebsitesItemBuilder itemFromSite:TGScreenSchemaConnectedWebsitesSites().firstObject botName:@"Shop"];
	TGTestExpectEqualInteger(&outcome, site.siteId, 7,
		"a website row is identified by its site id");
	TGTestExpectTrue(&outcome, [site.titleText isEqualToString:@"Shop"],
		"a website row is titled with the bot name");
	TGTestExpectTrue(&outcome, site.detailText.length > 0,
		"a website row carries the domain, browser and platform as detail text");

	return outcome;
}
