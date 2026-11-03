#import "TGTimeZonePickerScreenBridge.h"
#import "TGTimeZonePickerContent.h"

@interface TGTimeZonePickerRow : NSObject <TGTimeZonePickerItem>

@property (nonatomic, copy) NSString *zoneId;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *detail;
@property (nonatomic, assign) BOOL selected;

@end

@implementation TGTimeZonePickerRow

@end

static NSString *TGTimeZoneOffsetText(NSTimeZone *zone) {
	NSInteger seconds = zone.secondsFromGMT;
	NSInteger hours = seconds / 3600;
	NSInteger minutes = labs(seconds % 3600) / 60;
	return minutes == 0
		? [NSString stringWithFormat:@"UTC%+ld", (long)hours]
		: [NSString stringWithFormat:@"UTC%+ld:%02ld", (long)hours, (long)minutes];
}

@implementation TGTimeZonePickerScreenBridge {
	NSString *_selectedTimeZoneId;
	NSArray *_zoneIds;
}

- (instancetype)initWithSelectedTimeZoneId:(NSString *)timeZoneId {
	self = [super init];
	if (!self)
		return nil;
	_selectedTimeZoneId = [timeZoneId copy];
	_zoneIds = [[NSTimeZone knownTimeZoneNames] sortedArrayUsingSelector:@selector(compare:)];
	return self;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	completion(nil);
}

- (TGTimeZonePickerContent *)content {
	NSMutableArray *zones = [NSMutableArray arrayWithCapacity:_zoneIds.count];
	for (NSString *identifier in _zoneIds) {
		NSTimeZone *zone = [NSTimeZone timeZoneWithName:identifier];
		TGTimeZonePickerRow *row = [[TGTimeZonePickerRow alloc] init];
		row.zoneId = identifier;
		row.title = identifier;
		row.detail = zone ? TGTimeZoneOffsetText(zone) : @"";
		row.selected = [identifier isEqualToString:_selectedTimeZoneId];
		[zones addObject:row];
	}
	TGTimeZonePickerContent *content = [[TGTimeZonePickerContent alloc] init];
	content.zones = zones;
	return content;
}

@end
