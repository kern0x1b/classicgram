#import "TGCountryPickerViewController.h"
#import "TGCountryPickerScreen.h"
#import "TGCountryPickerRowData.h"
#import "TGStringTruncation.h"
#import "TGClient+Account.h"
#import "TGTheme.h"
#import "TGTableRow.h"
#import "TGTableSection.h"

static NSString *TGFlagEmojiForCountryCode(NSString *code) {
	if (code.length != 2)
		return @"🏳️";
	unichar first = [code.uppercaseString characterAtIndex:0];
	unichar second = [code.uppercaseString characterAtIndex:1];
	if (first < 'A' || first > 'Z' || second < 'A' || second > 'Z')
		return @"🏳️";
	UTF32Char regionalFirst = 0x1F1E6 + (first - 'A');
	UTF32Char regionalSecond = 0x1F1E6 + (second - 'A');
	return [NSString stringWithFormat:@"%@%@",
		[[NSString alloc] initWithBytes:&regionalFirst length:4 encoding:NSUTF32LittleEndianStringEncoding],
		[[NSString alloc] initWithBytes:&regionalSecond length:4 encoding:NSUTF32LittleEndianStringEncoding]];
}

static NSComparisonResult TGCountryNameCompare(NSString *a, NSString *b) {
	return [a compare:b options:NSDiacriticInsensitiveSearch | NSWidthInsensitiveSearch | NSForcedOrderingSearch];
}

static NSString *TGCountrySearchFold(NSString *string) {
	NSMutableString *folded = [[NSMutableString alloc] initWithString:string];
	CFStringTransform((__bridge CFMutableStringRef)folded, NULL, kCFStringTransformToLatin, false);
	CFStringTransform((__bridge CFMutableStringRef)folded, NULL, kCFStringTransformStripCombiningMarks, false);
	return folded;
}

static NSArray *TGPhoneCountries(void) {
	static NSArray *list = nil;
	static dispatch_once_t onceToken;
	dispatch_once(&onceToken, ^{
		NSString *path = [[NSBundle mainBundle] pathForResource:@"PhoneCountries" ofType:@"txt"];
		NSString *text = path.length ? [NSString stringWithContentsOfFile:path encoding:NSUTF8StringEncoding error:NULL] : nil;
		NSArray *lines = [text componentsSeparatedByCharactersInSet:[NSCharacterSet newlineCharacterSet]];
		NSMutableArray *countries = [NSMutableArray arrayWithCapacity:lines.count];
		for (NSString *line in lines) {
			NSArray *parts = [line componentsSeparatedByString:@";"];
			if (parts.count < 3)
				continue;
			NSString *dial = parts[0];
			NSString *iso = [parts[1] uppercaseString];
			NSString *name = parts[2];
			if (!dial.length || !name.length)
				continue;
			[countries addObject:@[ name, TGFlagEmojiForCountryCode(iso), [@"+" stringByAppendingString:dial], iso, name ]];
		}
		list = countries;
	});
	return list;
}

@interface TGCountryPickerViewController () <TGCountryPickerScreenSource>
@property (nonatomic, strong) NSArray *countries;
@property (nonatomic, strong) NSArray *filtered;
@property (nonatomic, strong) NSArray *sections;
@property (nonatomic, strong) NSArray *sectionTitles;
@property (nonatomic, copy) NSString *query;
@end

@implementation TGCountryPickerViewController

- (instancetype)init {
	__block __weak TGCountryPickerViewController *source = nil;
	self = [super initWithBuilder:^{ return TGCountryPickerScreenBuild(source); } style:TGCountryPickerScreenStyle()];
	if (self) {
		source = self;
		_countries = TGPhoneCountries();
		[self rebuildSections];
	}
	return self;
}

- (BOOL)shouldAutorotateToInterfaceOrientation:(UIInterfaceOrientation)interfaceOrientation {
	return interfaceOrientation == UIInterfaceOrientationPortrait;
}

- (BOOL)shouldAutorotate {
	return NO;
}

- (UIInterfaceOrientationMask)supportedInterfaceOrientations {
	return UIInterfaceOrientationMaskPortrait;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	[[TGTheme shared] styleNavigationBar:self.navigationController.navigationBar];

	__weak typeof(self) weakSelf = self;
	[[TGClient shared] countriesWithCompletion:^(NSArray *known) {
		NSMutableArray *countries = [NSMutableArray array];
		for (NSDictionary *c in known) {
			if (![c isKindOfClass:NSDictionary.class])
				continue;
			NSString *iso = [c[@"code"] isKindOfClass:NSString.class] ? c[@"code"] : @"";
			if ([iso isEqualToString:@"FT"])
				continue;
			NSString *name = c[@"name"];
			if (![name isKindOfClass:NSString.class] || !name.length) {
				name = iso.length ? [[NSLocale currentLocale] displayNameForKey:NSLocaleCountryCode value:iso] : nil;
				if (!name.length)
					continue;
			}
			NSString *flag = c[@"flag"];
			if (![flag isKindOfClass:NSString.class] || !flag.length)
				flag = TGFlagEmojiForCountryCode(iso);
			NSString *englishName = c[@"englishName"];
			if (![englishName isKindOfClass:NSString.class] || !englishName.length)
				englishName = name;
			NSArray *codes = c[@"callingCodes"];
			if (![codes isKindOfClass:NSArray.class] || !codes.count)
				continue;
			for (id code in codes) {
				if (![code isKindOfClass:NSString.class] || ![(NSString *)code length])
					continue;
				[countries addObject:@[ name, flag, [@"+" stringByAppendingString:code], iso, englishName ]];
			}
		}
		if (countries.count < TGPhoneCountries().count)
			return;
		TGCountryPickerViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.countries = countries;
		[strongSelf rebuildSections];
		[strongSelf applyQuery:strongSelf.query];
	}];
}

- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	[[TGTheme shared] styleNavigationBar:self.navigationController.navigationBar];
}

- (void)cancelPressed {
	[self.view endEditing:YES];
	if (self.navigationController && self.navigationController.viewControllers.count > 1)
		[self.navigationController popViewControllerAnimated:YES];
	else
		[self dismissViewControllerAnimated:YES completion:nil];
}

- (void)rebuildSections {
	NSMutableArray *titles = [NSMutableArray array];
	NSMutableArray *sections = [NSMutableArray array];
	NSMutableDictionary *index = [NSMutableDictionary dictionary];
	for (NSArray *c in self.countries) {
		NSString *name = c[0];
		if (!name.length)
			continue;
		NSString *title = [TGSafeFirstCharacter(name) uppercaseString];
		NSNumber *slot = index[title];
		if (!slot) {
			slot = @(titles.count);
			index[title] = slot;
			[titles addObject:title];
			[sections addObject:[NSMutableArray array]];
		}
		[sections[slot.unsignedIntegerValue] addObject:c];
	}

	NSArray *order = [titles sortedArrayUsingComparator:^NSComparisonResult(NSString *a, NSString *b) {
		return TGCountryNameCompare(a, b);
	}];
	NSMutableArray *sortedSections = [NSMutableArray arrayWithCapacity:order.count];
	for (NSString *title in order) {
		NSMutableArray *items = sections [[index[title] unsignedIntegerValue]];
		[items sortUsingComparator:^NSComparisonResult(NSArray *a, NSArray *b) {
			NSComparisonResult byName = TGCountryNameCompare(a[0], b[0]);
			return byName != NSOrderedSame ? byName : [a[2] compare:b[2]];
		}];
		[sortedSections addObject:items];
	}

	self.sectionTitles = order;
	self.sections = sortedSections;
}

- (void)applyQuery:(NSString *)text {
	self.query = text;
	NSString *string = [text lowercaseString];
	if (!string.length) {
		self.filtered = nil;
		[self refreshScreen];
		return;
	}

	NSString *transliterated = TGCountrySearchFold(string);

	NSMutableArray *matches = [NSMutableArray array];
	for (NSArray *section in self.sections) {
		for (NSArray *item in section) {
			NSString *name = TGCountrySearchFold([item[0] lowercaseString]);
			NSString *englishName = item.count > 4 ? TGCountrySearchFold([item[4] lowercaseString]) : nil;
			if ([name hasPrefix:string] || [name hasPrefix:transliterated] ||
					(englishName.length && ([englishName hasPrefix:string] || [englishName hasPrefix:transliterated]))) {
				[matches addObject:item];
				continue;
			}
			BOOL matched = NO;
			for (NSString *word in [name componentsSeparatedByString:@" "]) {
				if ([word hasPrefix:string] || [word hasPrefix:transliterated]) {
					[matches addObject:item];
					matched = YES;
					break;
				}
			}
			if (matched || !englishName.length)
				continue;
			for (NSString *word in [englishName componentsSeparatedByString:@" "]) {
				if ([word hasPrefix:string] || [word hasPrefix:transliterated]) {
					[matches addObject:item];
					break;
				}
			}
		}
	}

	if (!matches.count) {
		for (NSArray *section in self.sections) {
			for (NSArray *item in section) {
				NSString *iso = item.count > 3 ? [item[3] lowercaseString] : @"";
				NSString *dial = item.count > 2 ? item[2] : @"";
				if (dial.length > 1)
					dial = [dial substringFromIndex:1];
				if ((iso.length && [iso hasPrefix:string]) || (dial.length && [dial hasPrefix:string]))
					[matches addObject:item];
			}
		}
	}

	self.filtered = matches;
	[self refreshScreen];
}

- (NSArray *)countryRowsFor:(NSArray *)items reservesIndex:(BOOL)reservesIndex {
	NSMutableArray *rows = [NSMutableArray arrayWithCapacity:items.count];
	__weak typeof(self) weakSelf = self;
	for (NSArray *item in items) {
		NSString *identifier = [NSString stringWithFormat:@"country_%@_%@", item[3], item[2]];
		TGCountryPickerRowData *data = [TGCountryPickerRowData dataWithTitle:item[0] code:item[2] reservesIndex:reservesIndex];
		TGTableRow *row = [TGTableRow componentRowWithIdentifier:identifier height:44 data:data];
		row = [row tappedWith:^{
			[weakSelf pickCountry:item];
		}];
		[rows addObject:row];
	}
	return rows;
}

- (NSArray *)countrySections {
	if (self.filtered) {
		TGTableSection *matches = [TGTableSection sectionWithIdentifier:@"matches" header:nil footer:nil];
		[matches addRows:[self countryRowsFor:self.filtered reservesIndex:NO]];
		return @[ matches ];
	}
	NSMutableArray *sections = [NSMutableArray arrayWithCapacity:self.sectionTitles.count];
	for (NSUInteger index = 0; index < self.sectionTitles.count; index++) {
		TGTableSection *section = [TGTableSection sectionWithIdentifier:[NSString stringWithFormat:@"letter_%lu", (unsigned long)index]
																 header:self.sectionTitles[index]
																 footer:nil];
		[section addRows:[self countryRowsFor:self.sections[index] reservesIndex:YES]];
		[sections addObject:section];
	}
	return sections;
}

- (NSArray *)countryIndexTitles {
	if (self.filtered)
		return nil;
	NSMutableArray *titles = [NSMutableArray arrayWithObject:UITableViewIndexSearch];
	[titles addObjectsFromArray:self.sectionTitles];
	return titles;
}

- (void)pickCountry:(NSArray *)item {
	[self.view endEditing:YES];
	if (self.onPick)
		self.onPick(item[0], item[1], item[2]);
	if (self.navigationController)
		[self.navigationController popViewControllerAnimated:YES];
	else
		[self dismissViewControllerAnimated:YES completion:nil];
}

@end
