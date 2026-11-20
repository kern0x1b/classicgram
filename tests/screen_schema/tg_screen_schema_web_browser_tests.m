#import "tg_screen_schema_web_browser_tests.h"
#import <Foundation/Foundation.h>
#import "TDFixtures.h"
#import "TGTableRow.h"
#import "TGWebBrowserExceptionRows.h"
#import "TGWebBrowserSettingsFields.h"
#import "TDLib.h"

static TDWebDomainException *TGWebBrowserTestException(NSString *domain, NSString *url) {
	NSMutableDictionary *json = [TDFixtureJSON(@"webDomainException", @{ @"title" : @""}) mutableCopy];
	if (domain)
		json[@"domain"] = domain;
	if (url)
		json[@"url"] = url;
	return [TDWebDomainException objectWithJSON:json];
}

TGTestOutcome TGScreenSchemaWebBrowserTestExceptionRowsAndRemoval(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDWebDomainException *withUrl = TGWebBrowserTestException(@"a.com", @"https://a.com/x");
	TDWebDomainException *domainOnly = TGWebBrowserTestException(@"b.org", nil);
	TGTestExpectTrue(&outcome, [TGWebBrowserExceptionRemovalURL(withUrl) isEqualToString:@"https://a.com/x"],
		"an exception with a URL is removed by its URL");
	TGTestExpectTrue(&outcome, [TGWebBrowserExceptionRemovalURL(domainOnly) isEqualToString:@"b.org"],
		"an exception without a URL is removed by its domain");
	TGTestExpectTrue(&outcome, [TGWebBrowserExceptionRemovalURL(TGWebBrowserTestException(@"c.net", @"")) isEqualToString:@"c.net"],
		"an empty URL falls back to the domain");
	TGTestExpectTrue(&outcome, TGWebBrowserExceptionDetail(withUrl) == nil,
		"an exception row carries no detail text");
	return outcome;
}

TGTestOutcome TGScreenSchemaWebBrowserTestRemovalURLAndRows(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray *exceptions = @[ TGWebBrowserTestException(@"a", nil), TGWebBrowserTestException(@"b", @"https://b/x") ];
	__block NSMutableArray *removed = [NSMutableArray array];
	NSArray *rows = TGWebBrowserExceptionRows(exceptions, @"exception.x", ^(NSString *url) {
		[removed addObject:url];
	});
	TGTestExpectEqualInteger(&outcome, rows.count, 2, "each entry becomes one row");
	((TGTableRow *)rows[1]).removeAction();
	TGTestExpectTrue(&outcome, [removed isEqualToArray:@[ @"https://b/x" ]],
		"a row removes only its own entry");
	return outcome;
}
