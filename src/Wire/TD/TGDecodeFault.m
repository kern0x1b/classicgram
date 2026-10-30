#import "TGDecodeFault.h"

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

@implementation TGDecodeFaultRecord

- (instancetype)initWithTypeName:(NSString *)typeName source:(TGDecodeSource)source reason:(NSString *)reason date:(NSDate *)date {
	self = [super init];
	if (self) {
		_typeName = [typeName copy];
		_source = source;
		_reason = [reason copy];
		_date = [date copy];
	}
	return self;
}

@end

@implementation TGDecodeFault

+ (void)reportTypeName:(NSString *)typeName source:(TGDecodeSource)source reason:(NSString *)reason {
	TGDecodeFaultRecord *record = [[TGDecodeFaultRecord alloc] initWithTypeName:typeName source:source reason:reason date:[NSDate date]];
	void (^handler)(TGDecodeFaultRecord *) = nil;
	@synchronized (self) {
		NSMutableArray<TGDecodeFaultRecord *> *ring = TGDecodeFaultRingStorage();
		[ring addObject:record];
		if (ring.count > TGDecodeFaultCapacity)
			[ring removeObjectAtIndex:0];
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
		[text appendFormat:@"%.3f %@ %@: %@\n", record.date.timeIntervalSince1970, TGDecodeSourceName(record.source), record.typeName, record.reason];
	return text;
}

@end
