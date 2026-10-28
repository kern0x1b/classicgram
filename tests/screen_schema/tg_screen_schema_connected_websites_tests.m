#import "tg_screen_schema_connected_websites_tests.h"
#import <Foundation/Foundation.h>
#import "TGConnectedWebsitesDataSource.h"
#import "TDLib.h"
#import "TGConnectedWebsitesScreen.h"
#import "TGStrings.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"

static NSArray *TGScreenSchemaConnectedWebsitesSites(void) {
	return @[ [[TDConnectedWebsite alloc] initWithJSON:@{@"id" : @7,
		@"domain_name" : @"shop.example",
		@"bot_user_id" : @5}] ];
}

static TGConnectedWebsitesDataSource *TGScreenSchemaConnectedWebsitesSource(NSArray *websites) {
	TGConnectedWebsitesDataSource *source = [[TGConnectedWebsitesDataSource alloc] init];
	source.websites = websites;
	source.loaded = YES;
	source.botNameForUserId = ^(int64_t userId) {
		return userId == 5 ? @"Shop" : nil;
	};
	return source;
}

static TGTableSection *TGScreenSchemaConnectedWebsitesFirstSection(TGTableScreen *screen) {
	return (TGTableSection *)screen.sections[0];
}

TGTestOutcome TGScreenSchemaConnectedWebsitesTestScreen(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableScreen *empty = TGConnectedWebsitesScreenBuild(TGScreenSchemaConnectedWebsitesSource(@[]));
	TGTestExpectTrue(&outcome, [empty.title isEqualToString:TGStr_AuthSessions_LoggedInWithTelegram()],
		"the connected websites screen is titled with the official connected websites title");
	TGTestExpectEqualInteger(&outcome, empty.sections.count, 1,
		"without a website the logout-all section is hidden");
	TGTestExpectTrue(&outcome, [TGScreenSchemaConnectedWebsitesFirstSection(empty).footer isEqualToString:TGStr_AuthSessions_NoConnectedWebsites()],
		"an empty list says no website is connected");

	TGTableScreen *listed = TGConnectedWebsitesScreenBuild(TGScreenSchemaConnectedWebsitesSource(TGScreenSchemaConnectedWebsitesSites()));
	TGTestExpectEqualInteger(&outcome, listed.sections.count, 2, "a connected website shows the logout-all section");
	TGTestExpectTrue(&outcome, [TGScreenSchemaConnectedWebsitesFirstSection(listed).header isEqualToString:TGStr_AuthSessions_LoggedInWithTelegram()],
		"a list of websites is headed by the connected websites title");
	TGTestExpectTrue(&outcome, [TGScreenSchemaConnectedWebsitesFirstSection(listed).footer isEqualToString:TGStr_AuthSessions_SwipeToDisconnectWebsite()],
		"a list of websites says how to disconnect one");

	TGConnectedWebsitesDataSource *loading = TGScreenSchemaConnectedWebsitesSource(@[]);
	loading.loaded = NO;
	TGTableScreen *pending = TGConnectedWebsitesScreenBuild(loading);
	TGTestExpectTrue(&outcome, [TGScreenSchemaConnectedWebsitesFirstSection(pending).footer isEqualToString:TGStr_Channel_NotificationLoading()],
		"a list still loading says so in its footer");

	TGConnectedWebsitesDataSource *failed = TGScreenSchemaConnectedWebsitesSource(@[]);
	failed.loadFailed = YES;
	TGTableScreen *broken = TGConnectedWebsitesScreenBuild(failed);
	TGTestExpectTrue(&outcome, [TGScreenSchemaConnectedWebsitesFirstSection(broken).footer isEqualToString:TGStr_AuthSessions_ConnectedWebsitesLoadFailed()],
		"a failed load says the list could not be loaded");

	return outcome;
}

TGTestOutcome TGScreenSchemaConnectedWebsitesTestRows(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGConnectedWebsitesDataSource *source = TGScreenSchemaConnectedWebsitesSource(TGScreenSchemaConnectedWebsitesSites());
	NSArray *rows = [source siteRows];
	TGTestExpectEqualInteger(&outcome, rows.count, 1, "each connected website is one row");
	TGTableRow *row = rows.firstObject;
	TGTestExpectTrue(&outcome, [row.identifier isEqualToString:@"site.7"],
		"a website row is identified by its site id, so an update animates by identity");
	TGTestExpectTrue(&outcome, [row.title isEqualToString:@"Shop"],
		"a website row is titled with the bot name");
	TGTestExpectTrue(&outcome, row.detailLines == 2,
		"a website row shows two detail lines, as the list did");
	TGTestExpectTrue(&outcome, [row.removeTitle isEqualToString:TGStr_AuthSessions_LogOut()],
		"a website swipes to disconnect with the official disconnect title");

	return outcome;
}

TGTestOutcome TGScreenSchemaConnectedWebsitesTestHooks(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	__block TDConnectedWebsite *removed = nil;
	__block BOOL disconnectedAll = NO;
	TGConnectedWebsitesDataSource *source = TGScreenSchemaConnectedWebsitesSource(TGScreenSchemaConnectedWebsitesSites());
	source.onRemove = ^(TDConnectedWebsite *site) {
		removed = site;
	};
	source.onDisconnectAll = ^(void (^completion)(BOOL success)) {
		disconnectedAll = YES;
		completion(YES);
	};
	TGTableRow *row = [source siteRows].firstObject;
	row.removeAction();
	TGTestExpectTrue(&outcome, removed.identifier == 7, "swiping a website removes that website");

	__block BOOL succeeded = NO;
	[source disconnectAllWithCompletion:^(BOOL success) {
		succeeded = success;
	}];
	TGTestExpectTrue(&outcome, disconnectedAll && succeeded, "the logout-all request runs and reports its result");

	return outcome;
}
