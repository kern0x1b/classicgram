#import "TGNotificationToneScreenBridge.h"
#import "TGNotificationToneContent.h"
#import "TGNotificationManager.h"
#import "TGNotificationTone.h"
#import "TGStrings.h"

@interface TGNotificationToneRow : NSObject <TGNotificationToneItem>

@property (nonatomic, copy) NSString *toneId;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, assign) BOOL selected;

@end

@implementation TGNotificationToneRow

@end

@implementation TGNotificationToneScreenBridge

- (TGNotificationToneContent *)content {
	NSArray *ids = [TGNotificationTone builtInToneIds];
	NSArray *names = [TGNotificationTone builtInToneNames];
	long long selected = [TGNotificationTone selectedToneId];
	NSMutableArray *items = [NSMutableArray array];

	TGNotificationToneRow *defaultRow = [[TGNotificationToneRow alloc] init];
	defaultRow.toneId = @"";
	defaultRow.title = TGStr_UserInfo_NotificationsDefault();
	defaultRow.selected = ![ids containsObject:@(selected)];
	[items addObject:defaultRow];

	for (NSUInteger index = 0; index < ids.count && index < names.count; index++) {
		long long toneId = [ids[index] longLongValue];
		TGNotificationToneRow *row = [[TGNotificationToneRow alloc] init];
		row.toneId = [NSString stringWithFormat:@"%lld", toneId];
		row.title = names[index];
		row.selected = toneId == selected;
		[items addObject:row];
	}
	TGNotificationToneContent *content = [[TGNotificationToneContent alloc] init];
	content.tones = items;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	completion(nil);
}

- (void)selectItem:(id<TGNotificationToneItem>)item {
	if (!item.toneId.length) {
		[TGNotificationTone setSelectedToneId:TGNotificationToneSystem];
		return;
	}
	long long toneId = [item.toneId longLongValue];
	[TGNotificationTone setSelectedToneId:toneId];
	[TGNotificationManager previewToneId:toneId];
}

@end
