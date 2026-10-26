#import "TGLocalization.h"
#import "TGMirroredRect.h"
#import "TGPluralRules.h"

NSString *const TGLocalizationDidChangeNotification = @"TGLocalizationDidChangeNotification";

static NSString *TGLocalizationPackFilePath(void) {
	NSArray *paths = NSSearchPathForDirectoriesInDomains(NSApplicationSupportDirectory, NSUserDomainMask, YES);
	NSString *base = paths.firstObject;
	if (!base.length)
		return nil;
	NSString *dir = [base stringByAppendingPathComponent:@"TGLocalization"];
	[[NSFileManager defaultManager] createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:nil];
	return [dir stringByAppendingPathComponent:@"CustomPack.plist"];
}

NSLocale *TGFormatterLocale(void) {
	static NSLocale *locale = nil;
	static dispatch_once_t onceToken;
	dispatch_once(&onceToken, ^{
		locale = [[NSLocale alloc] initWithLocaleIdentifier:@"en_US_POSIX"];
	});
	return locale;
}

static NSArray *TGLocalizationPluralCategories(void) {
	return @[@"zero", @"one", @"two", @"few", @"many", @"other"];
}

static NSDictionary *TGLocalizationBundleTable(NSString *packId) {
	NSBundle *bundle = [NSBundle mainBundle];
	NSString *code = [[packId componentsSeparatedByString:@"-"] firstObject];
	NSString *directory = packId.length ? [bundle pathForResource:packId ofType:@"lproj"] : nil;
	if (!directory.length && code.length)
		directory = [bundle pathForResource:code ofType:@"lproj"];
	if (!directory.length)
		directory = [bundle pathForResource:@"en" ofType:@"lproj"];
	return [NSDictionary dictionaryWithContentsOfFile:[directory stringByAppendingPathComponent:@"Localizable.strings"]];
}

static BOOL TGLocalizationFormsComplete(NSDictionary *forms, NSString *pluralCode) {
	for (NSInteger count = 0; count <= 1000; count++) {
		if (![forms[TGPluralFormName(count, pluralCode)] isKindOfClass:[NSString class]])
			return NO;
	}
	return YES;
}

static NSDictionary *TGLocalizationMergedTable(NSDictionary *bundle, NSDictionary *overlay, NSString *pluralCode) {
	NSMutableDictionary *table = [bundle mutableCopy];
	NSMutableDictionary *families = [NSMutableDictionary dictionary];
	for (NSString *key in bundle) {
		if (![key hasSuffix:@"_any"])
			continue;
		NSString *base = [key substringToIndex:key.length - 4];
		if (bundle[[base stringByAppendingString:@"_1"]])
			families[base] = @YES;
	}

	for (NSString *key in overlay) {
		id value = overlay[key];
		if ([value isKindOfClass:[NSString class]] && bundle[key])
			table[key] = value;
	}

	for (NSString *base in families) {
		NSString *one = table[[base stringByAppendingString:@"_1"]];
		NSString *other = table[[base stringByAppendingString:@"_any"]];
		NSMutableDictionary *forms = [NSMutableDictionary dictionary];
		for (NSString *category in TGLocalizationPluralCategories())
			forms[category] = [category isEqualToString:@"one"] ? one : other;
		table[base] = forms;
	}

	for (NSString *key in overlay) {
		id value = overlay[key];
		if (!families[key])
			continue;
		if ([value isKindOfClass:[NSString class]]) {
			NSMutableDictionary *forms = [NSMutableDictionary dictionary];
			for (NSString *category in TGLocalizationPluralCategories())
				forms[category] = value;
			table[key] = forms;
		} else if ([value isKindOfClass:[NSDictionary class]] && TGLocalizationFormsComplete(value, pluralCode)) {
			table[key] = value;
		}
	}
	return table;
}

@interface TGLocalization ()

@property (nonatomic, copy) NSString *packId;
@property (nonatomic, strong) NSDictionary *bundleTable;
@property (nonatomic, strong) NSDictionary *overlay;
@property (nonatomic, copy) NSString *pluralCode;
@property (nonatomic, assign) BOOL rtl;
@property (nonatomic, strong) NSDictionary *merged;

@end

@implementation TGLocalization

+ (instancetype)shared {
	static TGLocalization *instance = nil;
	static dispatch_once_t onceToken;
	dispatch_once(&onceToken, ^{
		instance = [[TGLocalization alloc] init];
		[instance loadInstalledPack];
	});
	return instance;
}

- (void)rebuildTableLocked {
	self.merged = TGLocalizationMergedTable(self.bundleTable, self.overlay, self.pluralCode);
}

- (void)loadInstalledPack {
	NSString *path = TGLocalizationPackFilePath();
	NSDictionary *stored = path.length ? [NSDictionary dictionaryWithContentsOfFile:path] : nil;
	NSString *packId = [stored[@"packId"] isKindOfClass:[NSString class]] ? stored[@"packId"] : nil;
	NSDictionary *strings = [stored[@"strings"] isKindOfClass:[NSDictionary class]] ? stored[@"strings"] : nil;
	NSString *pluralCode = [stored[@"pluralCode"] isKindOfClass:[NSString class]] ? stored[@"pluralCode"] : nil;
	BOOL rtl = [stored[@"rtl"] boolValue];
	BOOL usable = packId.length && ![packId isEqualToString:@"en"] && strings.count;
	NSString *language = usable ? packId : nil;
	@synchronized (self) {
		self.packId = language;
		self.bundleTable = TGLocalizationBundleTable(language);
		self.overlay = usable ? strings : nil;
		self.pluralCode = usable ? (pluralCode.length ? pluralCode : packId) : @"en";
		self.rtl = usable ? rtl : NO;
		[self rebuildTableLocked];
	}
}

- (void)installPackId:(NSString *)packId strings:(NSDictionary *)strings {
	[self installPackId:packId strings:strings pluralCode:nil rtl:NO];
}

- (void)installPackId:(NSString *)packId
			  strings:(NSDictionary *)strings
		   pluralCode:(NSString *)pluralCode
				  rtl:(BOOL)rtl {
	if (!packId.length || [packId isEqualToString:@"en"] || !strings.count) {
		[self clearInstalledPack];
		return;
	}

	NSMutableDictionary *flat = [NSMutableDictionary dictionaryWithCapacity:strings.count];
	[strings enumerateKeysAndObjectsUsingBlock:^(id key, id value, BOOL *stop) {
		(void)stop;
		if (![key isKindOfClass:[NSString class]])
			return;
		if ([value isKindOfClass:[NSString class]] || [value isKindOfClass:[NSDictionary class]])
			flat[key] = value;
	}];

	NSString *code = pluralCode.length ? pluralCode : packId;
	NSDictionary *bundle = TGLocalizationBundleTable(packId);
	@synchronized (self) {
		self.packId = packId;
		self.bundleTable = bundle;
		self.overlay = flat;
		self.pluralCode = code;
		self.rtl = rtl;
		[self rebuildTableLocked];
	}

	NSString *path = TGLocalizationPackFilePath();
	if (path.length) {
		NSDictionary *stored = @{
			@"packId" : packId,
			@"strings" : flat,
			@"pluralCode" : code,
			@"rtl" : @(rtl),
		};
		[stored writeToFile:path atomically:YES];
	}

	[[NSNotificationCenter defaultCenter] postNotificationName:TGLocalizationDidChangeNotification object:self];
}

- (void)clearInstalledPack {
	NSDictionary *bundle = TGLocalizationBundleTable(nil);
	@synchronized (self) {
		self.packId = nil;
		self.bundleTable = bundle;
		self.overlay = nil;
		self.pluralCode = @"en";
		self.rtl = NO;
		[self rebuildTableLocked];
	}
	NSString *path = TGLocalizationPackFilePath();
	if (path.length)
		[[NSFileManager defaultManager] removeItemAtPath:path error:nil];
	[[NSNotificationCenter defaultCenter] postNotificationName:TGLocalizationDidChangeNotification object:self];
}

- (NSString *)installedPackId {
	@synchronized (self) {
		return self.packId;
	}
}

static NSString *const TGLocalizationSystemPackAttemptKey = @"TGLocalizationSystemPackAttempted";

- (BOOL)wantsSystemLanguagePack {
	if ([self installedPackId].length)
		return NO;
	if ([[NSUserDefaults standardUserDefaults] boolForKey:TGLocalizationSystemPackAttemptKey])
		return NO;
	return [[self systemLanguagePackId] length] > 0;
}

- (NSString *)systemLanguagePackId {
	NSArray *preferred = [NSLocale preferredLanguages];
	NSString *first = [preferred.firstObject isKindOfClass:[NSString class]]
		? preferred.firstObject
		: nil;
	if (!first.length)
		return nil;
	NSString *code = [[first componentsSeparatedByString:@"-"] firstObject];
	if (!code.length || [code isEqualToString:@"en"])
		return nil;
	return code;
}

- (void)rememberSystemLanguagePackAttempt {
	[[NSUserDefaults standardUserDefaults] setBool:YES forKey:TGLocalizationSystemPackAttemptKey];
	[[NSUserDefaults standardUserDefaults] synchronize];
}

- (NSString *)installedPackPluralCode {
	@synchronized (self) {
		return self.pluralCode;
	}
}

- (BOOL)installedPackIsRTL {
	@synchronized (self) {
		return self.rtl;
	}
}

- (NSDictionary *)mergedTable {
	@synchronized (self) {
		return self.merged;
	}
}

@end

NSTextAlignment TGLocalizedLeadingTextAlignment(void) {
	return [[TGLocalization shared] installedPackIsRTL] ? NSTextAlignmentRight : NSTextAlignmentLeft;
}

BOOL TGLocalizedIsRTL(void) {
	return [[TGLocalization shared] installedPackIsRTL];
}

CGRect TGLocalizedMirroredRect(CGRect rect, CGFloat containerWidth) {
	return TGMirroredRectInContainer(rect, containerWidth, TGLocalizedIsRTL());
}

NSString *TGLocalizedString(NSString *key) {
	return [[TGLocalization shared] mergedTable][key];
}

NSString *TGLocalizedLiteralPercent(NSString *text) {
	return [text stringByReplacingOccurrencesOfString:@"%%" withString:@"%"];
}

NSString *TGLocalizedPlural(NSString *key, NSInteger count) {
	TGLocalization *shared = [TGLocalization shared];
	NSDictionary *forms = [shared mergedTable][key];
	NSString *pattern = forms[TGPluralFormName(count, [shared installedPackPluralCode])];
	return TGPluralSubstituteCount(pattern, count);
}
