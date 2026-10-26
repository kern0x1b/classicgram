#import "tg_screen_schema_profile_permissions_tests.h"
#import <Foundation/Foundation.h>
#import "TGProfilePermissionsScreen.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"

@interface TGScreenSchemaStubPermissionsSource : NSObject <TGProfilePermissionsScreenSource>
@property (nonatomic, strong) NSMutableDictionary *permissions;
@end

@implementation TGScreenSchemaStubPermissionsSource

- (NSArray *)permissionRows {
	NSMutableArray *rows = [NSMutableArray array];
	__weak typeof(self) weakSelf = self;
	for (NSString *key in @[@"sendMessages", @"pinMessages"]) {
		[rows addObject:[TGTableRow switchRowWithIdentifier:key title:key on:[self.permissions[key] boolValue]
													changed:^(BOOL on) {
														weakSelf.permissions[key] = @(on);
													}]];
	}
	return rows;
}

@end

static TGScreenSchemaStubPermissionsSource *TGScreenSchemaPermissionsSource(void) {
	TGScreenSchemaStubPermissionsSource *source = [[TGScreenSchemaStubPermissionsSource alloc] init];
	source.permissions = [NSMutableDictionary dictionaryWithObject:@YES forKey:@"sendMessages"];
	return source;
}

TGTestOutcome TGScreenSchemaProfilePermissionsTestShape(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableScreen *screen = TGProfilePermissionsScreenBuild(TGScreenSchemaPermissionsSource());
	TGTestExpectTrue(&outcome, [screen.title isEqualToString:@"Permissions"], "the permissions screen is titled Permissions");
	TGTestExpectEqualInteger(&outcome, screen.sections.count, 1, "the permissions screen has one section");

	TGTableSection *section = screen.sections[0];
	TGTestExpectTrue(&outcome, [section.header isEqualToString:@"WHAT CAN MEMBERS OF THIS GROUP DO?"] && section.footer == nil,
		"the permissions section is captioned and has no footer");
	TGTestExpectEqualInteger(&outcome, section.rows.count, 2, "each permission is a row");

	TGTableRow *granted = section.rows[0];
	TGTestExpectTrue(&outcome, granted.kind == TGTableRowKindSwitch && [granted.identifier isEqualToString:@"sendMessages"] && granted.on,
		"a granted permission is a switch that is on");
	TGTableRow *denied = section.rows[1];
	TGTestExpectTrue(&outcome, denied.kind == TGTableRowKindSwitch && [denied.identifier isEqualToString:@"pinMessages"] && !denied.on,
		"a permission not granted is a switch that is off");

	return outcome;
}

TGTestOutcome TGScreenSchemaProfilePermissionsTestToggleRouting(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGScreenSchemaStubPermissionsSource *source = TGScreenSchemaPermissionsSource();
	TGTableScreen *screen = TGProfilePermissionsScreenBuild(source);
	TGTableRow *denied = ((TGTableSection *)screen.sections[0]).rows[1];
	denied.switchChanged(YES);
	TGTestExpectTrue(&outcome, [source.permissions[@"pinMessages"] boolValue], "switching a permission on records it on the data source");

	TGTableRow *granted = ((TGTableSection *)screen.sections[0]).rows[0];
	granted.switchChanged(NO);
	TGTestExpectTrue(&outcome, ![source.permissions[@"sendMessages"] boolValue], "switching a permission off records it on the data source");

	return outcome;
}
