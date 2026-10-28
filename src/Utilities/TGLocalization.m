#import "TGLocalization.h"
#import "TGMirroredRect.h"
#import "TGPluralRules.h"

NSString *const TGLocalizationDidChangeNotification = @"TGLocalizationDidChangeNotification";

static double gTGLocalizationTableMs = 0;
static double gTGLocalizationPackReadMs = 0;
static double gTGLocalizationPackBundleMs = 0;
static double gTGLocalizationPackMergeMs = 0;

void TGLocalizationLaunchTimes(double *tableMs, double *packReadMs, double *packBundleMs, double *packMergeMs) {
	*tableMs = gTGLocalizationTableMs;
	*packReadMs = gTGLocalizationPackReadMs;
	*packBundleMs = gTGLocalizationPackBundleMs;
	*packMergeMs = gTGLocalizationPackMergeMs;
}

static BOOL TGLocalizationPackIsBinary(NSString *path) {
	NSFileHandle *handle = [NSFileHandle fileHandleForReadingAtPath:path];
	NSData *head = [handle readDataOfLength:6];
	[handle closeFile];
	return [head isEqualToData:[@"bplist" dataUsingEncoding:NSASCIIStringEncoding]];
}

static void TGLocalizationStorePackBinary(NSString *path, NSDictionary *stored) {
	NSData *data = [NSPropertyListSerialization dataWithPropertyList:stored
		format:NSPropertyListBinaryFormat_v1_0 options:0 error:nil];
	if (data)
		[data writeToFile:path atomically:YES];
}

static dispatch_queue_t TGLocalizationPackQueue(void) {
	static dispatch_queue_t queue = NULL;
	static dispatch_once_t onceToken;
	dispatch_once(&onceToken, ^{
		queue = dispatch_queue_create("TGLocalizationPack", DISPATCH_QUEUE_SERIAL);
	});
	return queue;
}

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

static NSRegularExpression *TGLocalizationSpecifierExpression(void) {
	static NSRegularExpression *expression = nil;
	static dispatch_once_t onceToken;
	dispatch_once(&onceToken, ^{
		expression = [NSRegularExpression regularExpressionWithPattern:@"%%|%(?:([0-9]+)\\$)?([-+ #0]*)([0-9]*)(\\.[0-9]*)?(hh|ll|[hlqLzjt])?(.)" options:0 error:nil];
	});
	return expression;
}

static NSRegularExpression *TGLocalizationCountExpression(void) {
	static NSRegularExpression *expression = nil;
	static dispatch_once_t onceToken;
	dispatch_once(&onceToken, ^{
		expression = [NSRegularExpression regularExpressionWithPattern:@"^(@|(h|hh|l|ll|q)?[diu])$" options:0 error:nil];
	});
	return expression;
}

static NSString *const TGLocalizationConversions = @"@diuoxXfeEgG";

static NSArray *TGLocalizationSignature(NSString *text, BOOL countsOnly) {
	NSArray *matches = [TGLocalizationSpecifierExpression() matchesInString:text options:0 range:NSMakeRange(0, text.length)];
	NSMutableArray *signature = [NSMutableArray array];
	NSUInteger covered = 0;
	NSUInteger sequential = 0;
	BOOL numbered = NO;
	BOOL plain = NO;
	for (NSTextCheckingResult *match in matches) {
		if ([[text substringWithRange:match.range] isEqualToString:@"%%"]) {
			covered += 2;
			continue;
		}
		covered += 1;
		NSString *conversion = [text substringWithRange:[match rangeAtIndex:6]];
		if ([TGLocalizationConversions rangeOfString:conversion options:NSLiteralSearch].location == NSNotFound)
			return nil;
		NSMutableString *shape = [NSMutableString string];
		for (NSUInteger group = 2; group <= 6; group++) {
			NSRange range = [match rangeAtIndex:group];
			if (range.location != NSNotFound)
				[shape appendString:[text substringWithRange:range]];
		}
		NSRange positionRange = [match rangeAtIndex:1];
		NSInteger position;
		if (positionRange.location == NSNotFound) {
			position = ++sequential;
			plain = YES;
		} else {
			position = [[text substringWithRange:positionRange] integerValue];
			numbered = YES;
			if (position < 1 || countsOnly)
				return nil;
		}
		if (countsOnly && ![TGLocalizationCountExpression() numberOfMatchesInString:shape options:0 range:NSMakeRange(0, shape.length)])
			return nil;
		[signature addObject:[NSString stringWithFormat:@"%ld %@", (long)position, shape]];
	}
	if (numbered && plain)
		return nil;
	if (covered != [[text componentsSeparatedByString:@"%"] count] - 1)
		return nil;
	return [signature sortedArrayUsingSelector:@selector(compare:)];
}

static BOOL TGLocalizationOverlayMatches(NSString *bundleText, NSString *overlayText) {
	NSArray *expected = TGLocalizationSignature(bundleText, NO);
	return expected && [expected isEqualToArray:TGLocalizationSignature(overlayText, NO)];
}

static BOOL TGLocalizationFormsComplete(NSDictionary *forms, NSString *pluralCode) {
	for (NSInteger count = 0; count <= 1000; count++) {
		if (![forms[TGPluralFormName(count, pluralCode)] isKindOfClass:[NSString class]])
			return NO;
	}
	return YES;
}

static BOOL TGLocalizationFormsAcceptable(NSDictionary *forms, NSString *pluralCode) {
	for (id form in forms.allValues) {
		if (![form isKindOfClass:[NSString class]] || !TGLocalizationSignature(form, YES))
			return NO;
	}
	return TGLocalizationFormsComplete(forms, pluralCode);
}

static NSDictionary *TGLocalizationMergedTable(NSDictionary *bundle, NSDictionary *overlay, NSString *pluralCode) {
	NSMutableDictionary *table = [bundle mutableCopy];
	NSMutableDictionary *families = [NSMutableDictionary dictionary];
	NSMutableSet *members = [NSMutableSet set];
	for (NSString *key in bundle) {
		if (![key hasSuffix:@"_any"])
			continue;
		NSString *base = [key substringToIndex:key.length - 4];
		if (!bundle[[base stringByAppendingString:@"_1"]])
			continue;
		families[base] = @YES;
		[members addObject:key];
		[members addObject:[base stringByAppendingString:@"_1"]];
	}

	for (NSString *key in overlay) {
		id value = overlay[key];
		NSString *bundleText = bundle[key];
		if (![value isKindOfClass:[NSString class]] || ![bundleText isKindOfClass:[NSString class]])
			continue;
		BOOL accepted = [members containsObject:key]
			? TGLocalizationSignature(value, YES) != nil
			: TGLocalizationOverlayMatches(bundleText, value);
		if (accepted)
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
			if (!TGLocalizationSignature(value, YES))
				continue;
			NSMutableDictionary *forms = [NSMutableDictionary dictionary];
			for (NSString *category in TGLocalizationPluralCategories())
				forms[category] = value;
			table[key] = forms;
		} else if ([value isKindOfClass:[NSDictionary class]] && TGLocalizationFormsAcceptable(value, pluralCode)) {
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
		CFAbsoluteTime started = CFAbsoluteTimeGetCurrent();
		instance = [[TGLocalization alloc] init];
		gTGLocalizationTableMs = (CFAbsoluteTimeGetCurrent() - started) * 1000.0;
		[instance loadInstalledPack];
	});
	return instance;
}

- (void)rebuildTableLocked {
	self.merged = TGLocalizationMergedTable(self.bundleTable, self.overlay, self.pluralCode);
}

- (void)loadInstalledPack {
	CFAbsoluteTime started = CFAbsoluteTimeGetCurrent();
	NSString *path = TGLocalizationPackFilePath();
	NSDictionary *stored = path.length ? [NSDictionary dictionaryWithContentsOfFile:path] : nil;
	CFAbsoluteTime readAt = CFAbsoluteTimeGetCurrent();
	NSString *packId = [stored[@"packId"] isKindOfClass:[NSString class]] ? stored[@"packId"] : nil;
	NSDictionary *strings = [stored[@"strings"] isKindOfClass:[NSDictionary class]] ? stored[@"strings"] : nil;
	NSString *pluralCode = [stored[@"pluralCode"] isKindOfClass:[NSString class]] ? stored[@"pluralCode"] : nil;
	BOOL rtl = [stored[@"rtl"] boolValue];
	BOOL usable = packId.length && ![packId isEqualToString:@"en"] && strings.count;
	NSString *language = usable ? packId : nil;
	@synchronized (self) {
		self.packId = language;
		self.bundleTable = TGLocalizationBundleTable(language);
		CFAbsoluteTime bundledAt = CFAbsoluteTimeGetCurrent();
		self.overlay = usable ? strings : nil;
		self.pluralCode = usable ? (pluralCode.length ? pluralCode : packId) : @"en";
		self.rtl = usable ? rtl : NO;
		[self rebuildTableLocked];
		CFAbsoluteTime mergedAt = CFAbsoluteTimeGetCurrent();
		gTGLocalizationPackReadMs = (readAt - started) * 1000.0;
		gTGLocalizationPackBundleMs = (bundledAt - readAt) * 1000.0;
		gTGLocalizationPackMergeMs = (mergedAt - bundledAt) * 1000.0;
	}
	if (stored && !TGLocalizationPackIsBinary(path)) {
		dispatch_async(TGLocalizationPackQueue(), ^{
			TGLocalizationStorePackBinary(path, stored);
		});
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
		TGLocalizationStorePackBinary(path, stored);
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
