#import "TGFlattenContacts.h"
#import "TGDateUtils.h"
#import "TGLocalization.h"
#import "TGFlattenValues.h"

static NSDictionary *TGFCDict(id value) {
	return [value isKindOfClass:NSDictionary.class] ? value : nil;
}

static NSArray *TGFCArray(id value) {
	return [value isKindOfClass:NSArray.class] ? value : nil;
}

static NSString *TGFCString(id value) {
	return [value isKindOfClass:NSString.class] ? value : @"";
}

static NSNumber *TGFCFileId(NSDictionary *file) {
	NSDictionary *f = TGFCDict(file);
	NSNumber *fid = [TGFlattenDictOf(f)[@"id"] isKindOfClass:NSNumber.class] ? TGFlattenDictOf(f)[@"id"] : nil;
	return fid;
}

NSString *TGFirstUsername(NSDictionary *user) {
	NSDictionary *names = TGFCDict(TGFlattenDictOf(user)[@"usernames"]);
	NSArray *active = TGFCArray(TGFlattenDictOf(names)[@"active_usernames"]);
	if ([TGFlattenCollectionOf(active) count] && [active[0] isKindOfClass:NSString.class])
		return active[0];
	return TGFCString(TGFlattenDictOf(names)[@"editable_username"]);
}

NSDictionary *TGFlatUser(NSDictionary *u) {
	if (![u isKindOfClass:NSDictionary.class] ||
		![TGFlattenStringOf(TGFlattenDictOf(u)[@"@type"]) isEqualToString:@"user"])
		return nil;
	NSNumber *photo = TGFCFileId(TGFlattenDictOf(TGFCDict(TGFlattenDictOf(u)[@"profile_photo"]))[@"small"]);
	return @{
		@"id" : TGFlattenDictOf(u)[@"id"] ?: @(0),
		@"first_name" : TGFCString(TGFlattenDictOf(u)[@"first_name"]),
		@"last_name" : TGFCString(TGFlattenDictOf(u)[@"last_name"]),
		@"phone" : TGFCString(TGFlattenDictOf(u)[@"phone_number"]),
		@"username" : TGFirstUsername(u),
		@"photoFileId" : photo ?: (id)[NSNull null],
		@"isContact" : @(TGFlattenBool(TGFlattenDictOf(u)[@"is_contact"])),
		@"isMutualContact" : @(TGFlattenBool(TGFlattenDictOf(u)[@"is_mutual_contact"])),
		@"isCloseFriend" : @(TGFlattenBool(TGFlattenDictOf(u)[@"is_close_friend"])),
		@"isPremium" : @(TGFlattenBool(TGFlattenDictOf(u)[@"is_premium"])),
		@"restrictionReason" : TGFCString(TGFlattenDictOf(TGFCDict(TGFlattenDictOf(u)[@"restriction_info"]))[@"restriction_reason"]),
	};
}

NSString *TGProfileTabName(id tab) {
	NSString *type = TGFCString(TGFlattenDictOf(TGFCDict(tab))[@"@type"]);
	if (![type hasPrefix:@"profileTab"] || TGFlattenLength(type) <= 10)
		return nil;
	return [[type substringFromIndex:10] lowercaseString];
}

static NSCalendar *TGFCGregorianCalendar(void) {
	static NSCalendar *calendar;
	if (!calendar)
		calendar = [[NSCalendar alloc] initWithCalendarIdentifier:NSGregorianCalendar];
	return calendar;
}

NSDictionary *TGBirthdateInfo(id value) {
	NSDictionary *b = TGFCDict(value);
	NSInteger day = TGFlattenInteger(TGFlattenDictOf(b)[@"day"]);
	NSInteger month = TGFlattenInteger(TGFlattenDictOf(b)[@"month"]);
	if (day < 1 || month < 1 || month > 12)
		return nil;
	NSInteger year = TGFlattenInteger(TGFlattenDictOf(b)[@"year"]);

	NSDateComponents *components = [[NSDateComponents alloc] init];
	components.day = day;
	components.month = month;
	components.year = year > 0 ? year : 2000;
	NSDate *date = [TGFCGregorianCalendar() dateFromComponents:components];

	int stamp = (int)[date timeIntervalSince1970];
	NSString *text = year > 0 ? [TGDateUtils stringForFullDate:stamp]
							  : [TGDateUtils stringForDayAndMonth:stamp];

	return @{@"day" : @(day),
		@"month" : @(month),
		@"year" : @(year),
		@"text" : text};
}

BOOL TGBirthdateIsToday(NSDictionary *birthdate) {
	NSDictionary *b = TGFCDict(birthdate);
	NSInteger day = TGFlattenInteger(TGFlattenDictOf(b)[@"day"]);
	NSInteger month = TGFlattenInteger(TGFlattenDictOf(b)[@"month"]);
	if (day < 1 || month < 1)
		return NO;
	NSDateComponents *now = [TGFCGregorianCalendar()
		components:(NSDayCalendarUnit | NSMonthCalendarUnit)
		  fromDate:[NSDate date]];
	return now.day == day && now.month == month;
}
