#import "TGLocalization.h"
#import "TGMirroredRect.h"
#import "TGPluralRules.h"
#import <string.h>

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

static int TGLocalizationCompareKey(const uint8_t *key, uint32_t keyLength, const char *query, size_t queryLength) {
	size_t shared = keyLength < queryLength ? keyLength : queryLength;
	int order = memcmp(key, query, shared);
	if (order != 0)
		return order;
	if (keyLength == queryLength)
		return 0;
	return keyLength < queryLength ? -1 : 1;
}

@interface TGLocalizationBundle : NSObject

- (instancetype)initWithDirectory:(NSString *)directory;
- (NSString *)stringForKey:(NSString *)key;
- (NSArray *)keys;

@end

@implementation TGLocalizationBundle {
	NSData *_index;
	NSUInteger _count;
	const uint32_t *_rows;
	const uint8_t *_bytes;
}

- (instancetype)initWithDirectory:(NSString *)directory {
	self = [super init];
	NSData *index = directory.length
		? [NSData dataWithContentsOfFile:[directory stringByAppendingPathComponent:@"Localizable.index"]
			options:NSDataReadingMappedIfSafe error:nil]
		: nil;
	if (![self adoptIndex:index])
		NSLog(@"TGLocalization: no valid index in %@", directory);
	return self;
}

- (BOOL)adoptIndex:(NSData *)index {
	const NSUInteger header = 12;
	if (index.length < header || memcmp(index.bytes, "TGL1", 4) != 0)
		return NO;
	const uint32_t *fields = index.bytes;
	NSUInteger count = fields[1];
	if (fields[2] != header + count * 16 || header + count * 16 > index.length)
		return NO;
	_index = index;
	_count = count;
	_bytes = index.bytes;
	_rows = (const uint32_t *)(_bytes + header);
	return YES;
}

- (NSString *)stringForKey:(NSString *)key {
	if (!key || !_index)
		return nil;
	const char *query = key.UTF8String;
	size_t queryLength = strlen(query);
	NSUInteger low = 0;
	NSUInteger high = _count;
	while (low < high) {
		NSUInteger middle = (low + high) / 2;
		const uint32_t *row = _rows + middle * 4;
		int order = TGLocalizationCompareKey(_bytes + row[0], row[1], query, queryLength);
		if (order == 0)
			return [[NSString alloc] initWithBytes:_bytes + row[2] length:row[3] encoding:NSUTF8StringEncoding];
		if (order < 0)
			low = middle + 1;
		else
			high = middle;
	}
	return nil;
}

- (NSArray *)keys {
	NSMutableArray *keys = [NSMutableArray arrayWithCapacity:_count];
	for (NSUInteger row = 0; row < _count; row++) {
		const uint32_t *fields = _rows + row * 4;
		[keys addObject:[[NSString alloc] initWithBytes:_bytes + fields[0] length:fields[1] encoding:NSUTF8StringEncoding]];
	}
	return keys;
}

@end

static NSString *TGLocalizationLanguageDirectory(NSString *language) {
	NSString *directory = [[[NSBundle mainBundle] resourcePath]
		stringByAppendingPathComponent:[language stringByAppendingPathExtension:@"lproj"]];
	return [[NSFileManager defaultManager] fileExistsAtPath:directory] ? directory : nil;
}

static TGLocalizationBundle *TGLocalizationBundleTable(NSString *packId) {
	NSString *code = [[packId componentsSeparatedByString:@"-"] firstObject];
	NSString *directory = packId.length ? TGLocalizationLanguageDirectory(packId) : nil;
	if (!directory && code.length)
		directory = TGLocalizationLanguageDirectory(code);
	if (!directory)
		directory = TGLocalizationLanguageDirectory(@"en");
	return [[TGLocalizationBundle alloc] initWithDirectory:directory];
}

static TGLocalizationBundle *TGLocalizationBundledTable(NSString *language) {
	static NSMutableDictionary *tables = nil;
	static dispatch_once_t onceToken;
	dispatch_once(&onceToken, ^{
		tables = [NSMutableDictionary dictionary];
	});
	@synchronized (tables) {
		TGLocalizationBundle *table = tables[language];
		if (!table) {
			table = TGLocalizationBundleTable(language);
			tables[language] = table;
		}
		return table;
	}
}

NSString *TGLocalizationBundledString(NSString *language, NSString *key) {
	return [TGLocalizationBundledTable(language) stringForKey:key];
}

NSArray *TGLocalizationBundledKeys(NSString *language) {
	return [TGLocalizationBundledTable(language) keys];
}

static NSString *TGLocalizationMissingMarker(NSString *key) {
	return [NSString stringWithFormat:@"<missing: %@>", key];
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

@interface TGLocalization ()

@property (nonatomic, copy) NSString *packId;
@property (nonatomic, strong) TGLocalizationBundle *bundle;
@property (nonatomic, strong) NSDictionary *overlay;
@property (nonatomic, copy) NSString *pluralCode;
@property (nonatomic, assign) BOOL rtl;
@property (nonatomic, strong) NSMutableDictionary *resolved;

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

- (void)resetResolvedLocked {
	self.resolved = [NSMutableDictionary dictionary];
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
		self.bundle = TGLocalizationBundleTable(language);
		CFAbsoluteTime bundledAt = CFAbsoluteTimeGetCurrent();
		self.overlay = usable ? strings : nil;
		self.pluralCode = usable ? (pluralCode.length ? pluralCode : packId) : @"en";
		self.rtl = usable ? rtl : NO;
		[self resetResolvedLocked];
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
	TGLocalizationBundle *bundle = TGLocalizationBundleTable(packId);
	@synchronized (self) {
		self.packId = packId;
		self.bundle = bundle;
		self.overlay = flat;
		self.pluralCode = code;
		self.rtl = rtl;
		[self resetResolvedLocked];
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
	TGLocalizationBundle *bundle = TGLocalizationBundleTable(nil);
	@synchronized (self) {
		self.packId = nil;
		self.bundle = bundle;
		self.overlay = nil;
		self.pluralCode = @"en";
		self.rtl = NO;
		[self resetResolvedLocked];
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

- (id)localizedValueForKey:(NSString *)key {
	if (!key)
		return nil;
	@synchronized (self) {
		id value = self.resolved[key];
		if (!value) {
			value = [self resolveLocked:key];
			if (!value) {
				NSLog(@"TGLocalization: missing key %@", key);
				value = TGLocalizationMissingMarker(key);
			}
			self.resolved[key] = value;
		}
		return value;
	}
}

- (id)resolveLocked:(NSString *)key {
	if (![self familyBaseLocked:key])
		return [self textLocked:key member:[self familyMemberLocked:key]];
	id value = self.overlay[key];
	if ([value isKindOfClass:[NSDictionary class]] && TGLocalizationFormsAcceptable(value, self.pluralCode))
		return value;
	NSString *all = [value isKindOfClass:[NSString class]] && TGLocalizationSignature(value, YES) ? value : nil;
	NSString *one = [self textLocked:[key stringByAppendingString:@"_1"] member:YES];
	NSString *other = [self textLocked:[key stringByAppendingString:@"_any"] member:YES];
	NSMutableDictionary *forms = [NSMutableDictionary dictionary];
	for (NSString *category in TGLocalizationPluralCategories())
		forms[category] = all ?: ([category isEqualToString:@"one"] ? one : other);
	return forms;
}

- (NSString *)textLocked:(NSString *)key member:(BOOL)member {
	NSString *bundleText = [self.bundle stringForKey:key];
	if (!bundleText)
		return nil;
	id value = self.overlay[key];
	if ([value isKindOfClass:[NSString class]]) {
		BOOL accepted = member
			? TGLocalizationSignature(value, YES) != nil
			: TGLocalizationOverlayMatches(bundleText, value);
		if (accepted)
			return value;
	}
	return bundleText;
}

- (BOOL)familyBaseLocked:(NSString *)base {
	return [self.bundle stringForKey:[base stringByAppendingString:@"_any"]]
		&& [self.bundle stringForKey:[base stringByAppendingString:@"_1"]];
}

- (BOOL)familyMemberLocked:(NSString *)key {
	NSString *base = nil;
	if ([key hasSuffix:@"_any"])
		base = [key substringToIndex:key.length - 4];
	else if ([key hasSuffix:@"_1"])
		base = [key substringToIndex:key.length - 2];
	return base.length > 0 && [self familyBaseLocked:base];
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
	return [[TGLocalization shared] localizedValueForKey:key];
}

NSString *TGLocalizedLiteralPercent(NSString *text) {
	return [text stringByReplacingOccurrencesOfString:@"%%" withString:@"%"];
}

NSString *TGLocalizedPlural(NSString *key, NSInteger count) {
	TGLocalization *shared = [TGLocalization shared];
	id value = [shared localizedValueForKey:key];
	if (![value isKindOfClass:[NSDictionary class]])
		return value;
	NSString *pattern = value[TGPluralFormName(count, [shared installedPackPluralCode])];
	return TGPluralSubstituteCount(pattern, count);
}
