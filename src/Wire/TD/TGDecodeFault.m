#import "TGDecodeFault.h"
#import "TGDecodeFaultLog.h"

static const NSUInteger TGDecodeFaultCapacity = 64;

static NSMutableArray<TGDecodeFaultRecord *> *TGDecodeFaultRingStorage(void) {
	static NSMutableArray<TGDecodeFaultRecord *> *ring = nil;
	static dispatch_once_t once;
	dispatch_once(&once, ^{
		ring = [NSMutableArray arrayWithCapacity:TGDecodeFaultCapacity];
	});
	return ring;
}

static void (^TGDecodeFaultHandler)(TGDecodeFaultRecord *) = nil;

static NSString *TGDecodeSourceName(TGDecodeSource source) {
	switch (source) {
		case TGDecodeSourceUpdate:
			return @"update";
		case TGDecodeSourceAnswer:
			return @"answer";
		case TGDecodeSourcePersisted:
			return @"persisted";
		case TGDecodeSourceLocal:
			return @"local";
	}
	return @"unknown";
}

static TGDecodeFaultLog *TGDecodeFaultPersisted = nil;

static NSString *TGDecodeFaultLine(TGDecodeFaultRecord *record) {
	NSString *reason = [record.reason stringByReplacingOccurrencesOfString:@"\n" withString:@" "];
	return [NSString stringWithFormat:@"%.3f %@ %@: %@ (x%lu)", record.date.timeIntervalSince1970,
		TGDecodeSourceName(record.source), record.typeName, reason, (unsigned long)record.count];
}

static BOOL TGDecodeFaultCountIsPersisted(NSUInteger count) {
	return (count & (count - 1)) == 0;
}

@interface TGDecodeFaultRecord ()

- (void)noteAgainAt:(NSDate *)date;

@end

@interface TGDecodeFaultRecord ()
- (instancetype)initWithTypeName:(NSString *)typeName source:(TGDecodeSource)source reason:(NSString *)reason date:(NSDate *)date;
@end

@implementation TGDecodeFaultRecord

- (instancetype)initWithTypeName:(NSString *)typeName source:(TGDecodeSource)source reason:(NSString *)reason date:(NSDate *)date {
	self = [super init];
	if (self) {
		_typeName = [typeName copy];
		_source = source;
		_reason = [reason copy];
		_date = [date copy];
		_count = 1;
	}
	return self;
}

- (void)noteAgainAt:(NSDate *)date {
	_count++;
	_date = [date copy];
}

@end

@implementation TGDecodeFault

+ (void)reportTypeName:(NSString *)typeName source:(TGDecodeSource)source reason:(NSString *)reason {
	NSDate *now = [NSDate date];
	TGDecodeFaultRecord *record = nil;
	void (^handler)(TGDecodeFaultRecord *) = nil;
	@synchronized (self) {
		NSMutableArray<TGDecodeFaultRecord *> *ring = TGDecodeFaultRingStorage();
		for (TGDecodeFaultRecord *existing in ring) {
			if ([existing.typeName isEqualToString:typeName] && [existing.reason isEqualToString:reason]) {
				record = existing;
				break;
			}
		}
		if (record) {
			[record noteAgainAt:now];
		} else {
			record = [[TGDecodeFaultRecord alloc] initWithTypeName:typeName source:source reason:reason date:now];
			[ring addObject:record];
			if (ring.count > TGDecodeFaultCapacity)
				[ring removeObjectAtIndex:0];
		}
		if (TGDecodeFaultPersisted && TGDecodeFaultCountIsPersisted(record.count))
			[TGDecodeFaultPersisted appendLine:TGDecodeFaultLine(record)];
		handler = TGDecodeFaultHandler;
	}
	if (handler)
		handler(record);
	else
		NSLog(@"TGDecodeFault: %@ %@: %@", TGDecodeSourceName(source), typeName, reason);
}

+ (NSArray<TGDecodeFaultRecord *> *)recentFaults {
	@synchronized (self) {
		return [TGDecodeFaultRingStorage() copy];
	}
}

+ (void)setHandler:(void (^_Nullable)(TGDecodeFaultRecord *record))handler {
	@synchronized (self) {
		TGDecodeFaultHandler = [handler copy];
	}
}

+ (void)clear {
	@synchronized (self) {
		[TGDecodeFaultRingStorage() removeAllObjects];
	}
}

+ (NSString *)textDump {
	NSArray<TGDecodeFaultRecord *> *records = [self recentFaults];
	NSMutableString *text = [NSMutableString stringWithFormat:@"records %lu capacity %lu\n",
		(unsigned long)records.count, (unsigned long)TGDecodeFaultCapacity];
	for (TGDecodeFaultRecord *record in records)
		[text appendFormat:@"%@\n", TGDecodeFaultLine(record)];
	return text;
}

+ (void)persistToPath:(NSString *)path {
	@synchronized (self) {
		TGDecodeFaultPersisted = path ? [[TGDecodeFaultLog alloc] initWithPath:path] : nil;
	}
}

+ (void)persistInCachesDirectory {
	NSString *directory = [NSSearchPathForDirectoriesInDomains(NSCachesDirectory, NSUserDomainMask, YES) objectAtIndex:0];
	[self persistToPath:[directory stringByAppendingPathComponent:@"faults.log"]];
}

+ (NSString *)persistedText {
	@synchronized (self) {
		return TGDecodeFaultPersisted ? [TGDecodeFaultPersisted contents] : @"";
	}
}

@end
