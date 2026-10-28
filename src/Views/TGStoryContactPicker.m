#import "TDError.h"
#import "TGStoryContactPicker.h"
#import "TGStoryContactPickerScreen.h"
#import "TGTableRow.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGContactsService.h"
#import "TGStoryHelpers.h"

@interface TGStoryContactPicker () <TGStoryContactPickerScreenSource>
@property (nonatomic, strong) NSMutableSet *selected;
@property (nonatomic, copy) NSArray *contacts;
@end

@implementation TGStoryContactPicker

+ (void)presentFrom:(UIViewController *)host
			  title:(NSString *)title
		preselected:(NSArray *)preselected
			 picked:(void (^)(NSArray *userIds))picked {
	if (host == nil)
		return;
	TGStoryContactPicker *picker = [[TGStoryContactPicker alloc] init];
	picker.title = title.length > 0 ? title : TGStr_Story_Privacy_CategorySelectedContacts();
	picker.preselected = preselected;
	picker.onPicked = picked;
	UINavigationController *navigation =
		[[UINavigationController alloc] initWithRootViewController:picker];
	[host presentViewController:navigation animated:YES completion:nil];
}

- (instancetype)init {
	__block __weak TGStoryContactPicker *source = nil;
	self = [super initWithBuilder:^{ return TGStoryContactPickerScreenBuild(source); } style:TGStoryContactPickerScreenStyle()];
	if (self) {
		source = self;
		_selected = [[NSMutableSet alloc] init];
	}
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];

	for (id value in self.preselected) {
		if ([value respondsToSelector:@selector(longLongValue)])
			[self.selected addObject:[NSNumber numberWithLongLong:[value longLongValue]]];
	}

	__weak TGStoryContactPicker *weakSelf = self;
	[TGContactsService contactsWithCompletion:^(NSArray *users, TDError *error) {
		TGStoryContactPicker *strongSelf = weakSelf;
		if (strongSelf == nil)
			return;
		strongSelf.contacts = [users isKindOfClass:[NSArray class]] ? [users copy] : nil;
		[strongSelf refreshScreen];
	}];
}

- (NSString *)pickerTitle {
	return self.title;
}

- (void)cancelPicker {
	void (^picked)(NSArray *) = self.onPicked;
	self.onPicked = nil;
	[self dismissViewControllerAnimated:YES completion:^{
		if (picked != nil)
			picked(nil);
	}];
}

- (void)donePicker {
	void (^picked)(NSArray *) = self.onPicked;
	self.onPicked = nil;
	NSArray *ids = [self.selected allObjects];
	[self dismissViewControllerAnimated:YES completion:^{
		if (picked != nil)
			picked(ids);
	}];
}

- (NSString *)nameForContact:(NSDictionary *)contact {
	NSString *first = TGStoryString(contact, @"first_name");
	NSString *last = TGStoryString(contact, @"last_name");
	if (first.length > 0 && last.length > 0)
		return [NSString stringWithFormat:@"%@ %@", first, last];
	if (first.length > 0)
		return first;
	if (last.length > 0)
		return last;
	NSString *username = TGStoryString(contact, @"username");
	return username.length > 0 ? username : TGStr_Attachment_Contact();
}

- (void)toggleContactId:(NSNumber *)identifier {
	if ([self.selected containsObject:identifier])
		[self.selected removeObject:identifier];
	else
		[self.selected addObject:identifier];
	[self refreshScreen];
}

- (NSArray *)contactRows {
	NSMutableArray *rows = [NSMutableArray array];
	__weak TGStoryContactPicker *weakSelf = self;
	for (NSDictionary *contact in self.contacts) {
		NSNumber *identifier = [NSNumber numberWithLongLong:TGStoryChatId(contact, @"id")];
		TGTableRow *row = [TGTableRow valueRowWithIdentifier:[NSString stringWithFormat:@"contact_%@", identifier]
			title:[self nameForContact:contact]
			detail:nil
			copyable:NO];
		row.action = ^{
			[weakSelf toggleContactId:identifier];
		};
		[rows addObject:[row checkedWhen:[self.selected containsObject:identifier]]];
	}
	return rows;
}

@end
