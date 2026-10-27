#import "TGPrivacyContactPickerData.h"
#import "TGLocalization.h"
#import "TGStrings.h"

@implementation TGPrivacyContactPickerData

+ (instancetype)dataWithTitle:(NSString *)title chosen:(BOOL)chosen {
	TGPrivacyContactPickerData *data = [[self alloc] init];
	data->_title = [title copy];
	data->_chosen = chosen;
	return data;
}

+ (instancetype)dataFromUser:(NSDictionary *)user chosen:(NSArray *)chosen {
	id userId = user[@"id"];
	BOOL isChosen = userId && [chosen containsObject:userId];
	return [self dataWithTitle:[self nameOfUser:user] chosen:isChosen];
}

+ (NSString *)nameOfUser:(NSDictionary *)user {
	NSMutableString *name = [NSMutableString string];
	id first = user[@"first_name"];
	id last = user[@"last_name"];
	if ([first isKindOfClass:[NSString class]])
		[name appendString:first];
	if ([last isKindOfClass:[NSString class]] && [last length]) {
		if (name.length)
			[name appendString:@" "];
		[name appendString:last];
	}
	if (!name.length) {
		id username = user[@"username"];
		if ([username isKindOfClass:[NSString class]] && [username length])
			return username;
		return TGStr_Contacts_UnknownName();
	}
	return name;
}

@end
