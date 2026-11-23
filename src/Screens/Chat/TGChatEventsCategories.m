#import "TGChatEventsCategories.h"
#import "TGLocalization.h"
#import "TGStrings.h"

static NSDictionary *TGEventsCategory(NSString *title, NSArray *filters) {
	return [NSDictionary dictionaryWithObjectsAndKeys:
			title, @"title", filters, @"filters", nil];
}

NSArray *TGEventsAllFilters(void) {
	static NSArray *filters = nil;
	if (!filters) {
		filters = [NSArray arrayWithObjects:
				@"messageEdits", @"messageDeletions", @"messagePins",
			@"memberJoins", @"memberLeaves", @"memberInvites",
			@"memberPromotions", @"memberRestrictions", @"memberTagChanges",
			@"infoChanges", @"settingChanges", @"inviteLinkChanges",
			@"videoChatChanges", @"forumChanges", @"subscriptionExtensions", nil];
	}
	return filters;
}

NSArray *TGEventsMainCategories(void) {
	static NSArray *categories = nil;
	if (!categories) {
		categories = [NSArray arrayWithObjects:
				TGEventsCategory(TGStr_Channel_AdminLogFilter_EventsRestrictions(),
								  @[ @"memberRestrictions" ]),
			TGEventsCategory(TGStr_Channel_AdminLogFilter_EventsAdmins(),
							  @[ @"memberPromotions" ]),
			TGEventsCategory(TGStr_Channel_AdminLogFilter_EventsNewMembers(),
							  @[ @"memberJoins", @"memberInvites" ]),
			TGEventsCategory(TGStr_Channel_AdminLogFilter_EventsLeaving(),
							  @[ @"memberLeaves" ]),
			TGEventsCategory(TGStr_Channel_AdminLogFilter_EventsInfo(),
							  @[ @"infoChanges", @"settingChanges" ]),
			TGEventsCategory(TGStr_Channel_AdminLogFilter_EventsDeletedMessages(),
							  @[ @"messageDeletions" ]),
			TGEventsCategory(TGStr_Channel_AdminLogFilter_EventsEditedMessages(),
							  @[ @"messageEdits" ]),
			TGEventsCategory(TGStr_Channel_AdminLogFilter_EventsPinned(),
							  @[ @"messagePins" ]),
			nil];
	}
	return categories;
}

NSArray *TGEventsOtherCategories(void) {
	static NSArray *categories = nil;
	if (!categories) {
		categories = [NSArray arrayWithObjects:
				TGEventsCategory(TGStr_Channel_AdminLogFilter_EventsInviteLinks(),
								  @[ @"inviteLinkChanges" ]),
			TGEventsCategory(TGStr_Channel_AdminLogFilter_EventsCalls(),
							  @[ @"videoChatChanges" ]),
			TGEventsCategory(TGStr_ChatEvents_CategoryTopics(),
							  @[ @"forumChanges" ]),
			TGEventsCategory(TGStr_ChatEvents_CategoryMemberTags(),
							  @[ @"memberTagChanges" ]),
			TGEventsCategory(TGStr_ChatEvents_CategorySubscriptions(),
							  @[ @"subscriptionExtensions" ]),
			nil];
	}
	return categories;
}

BOOL TGEventsCategorySelected(NSArray *selection, NSDictionary *category) {
	NSArray *filters = category[@"filters"];
	for (NSString *filter in filters) {
		if (![selection containsObject:filter])
			return NO;
	}
	return filters.count != 0;
}

void TGEventsSetCategorySelected(NSMutableArray *selection, NSDictionary *category, BOOL selected) {
	for (NSString *filter in category[@"filters"]) {
		if (selected) {
			if (![selection containsObject:filter])
				[selection addObject:filter];
		} else {
			[selection removeObject:filter];
		}
	}
}
