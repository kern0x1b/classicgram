#import "tg_item_builders_tests.h"
#import "TDFixtures.h"
#import "../../src/Screens/Calls/Items/TGCallsItemBuilder.h"
#import "../../src/Calls/TGCallHistoryGroup.h"
#import "../../src/Calls/TGCallHistoryItem.h"
#import "../../src/Screens/Settings/Items/TGConnectedWebsitesItemBuilder.h"
#import "../../src/Screens/Settings/TGPrivacyContactFields.h"
#import "../../src/Screens/Profile/Items/TGProfileDetailItemBuilder.h"
#import "../../src/Screens/Search/Items/TGSearchResultItemBuilder.h"
#import "../../src/Screens/Search/Items/TGSearchResultItem.h"
#import "../../src/Screens/Profile/Items/TGProfileDetailItem.h"
#import "TDLib.h"

static TDConnectedWebsite *TGItemBuildersSite(NSDictionary *json) {
	return [[TDConnectedWebsite alloc] initWithJSON:json];
}

TGTestOutcome TGItemBuildersTestConnectedWebsitesTitleFallsBackToDomainThenWebsite(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGConnectedWebsitesItem *named = [TGConnectedWebsitesItemBuilder
		itemFromSite:TGItemBuildersSite(@{@"domain_name" : @"example.org"})
			 botName:@"ExampleBot"];
	TGTestExpectTrue(&outcome, [named.titleText isEqualToString:@"ExampleBot"],
			"the bot's name titles the row when there is one");

	TGConnectedWebsitesItem *domainOnly = [TGConnectedWebsitesItemBuilder
		itemFromSite:TGItemBuildersSite(@{@"domain_name" : @"example.org"})
			 botName:@""];
	TGTestExpectTrue(&outcome, [domainOnly.titleText isEqualToString:@"example.org"],
			"an empty bot name falls back to the domain");

	TGConnectedWebsitesItem *bare = [TGConnectedWebsitesItemBuilder itemFromSite:TGItemBuildersSite(@{}) botName:@""];
	TGTestExpectTrue(&outcome, [bare.titleText isEqualToString:@"Website"],
			"with neither name nor domain the row is titled generically");

	TGConnectedWebsitesItem *identified = [TGConnectedWebsitesItemBuilder
		itemFromSite:TGItemBuildersSite(@{@"id" : @7734,
			@"domain_name" : @"example.org"})
			 botName:@""];
	TGTestExpectTrue(&outcome, identified.siteId == 7734,
			"the site id is carried so the row can be revoked");

	return outcome;
}

TGTestOutcome TGItemBuildersTestConnectedWebsitesDetailJoinsOnlyThePartsThatApply(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGConnectedWebsitesItem *full = [TGConnectedWebsitesItemBuilder itemFromSite:TGItemBuildersSite(@{
		@"domain_name" : @"example.org",
		@"browser" : @"Safari",
		@"platform" : @"iOS",
		@"ip_address" : @"10.0.0.1",
		@"location" : @"Warsaw"
	})
																		 botName:@"ExampleBot"];
	TGTestExpectTrue(&outcome,
			[full.detailText isEqualToString:@"example.org, Safari, iOS\n10.0.0.1, Warsaw"],
			"where and what go on the first line, who and from where on the second");

	TGConnectedWebsitesItem *sparse = [TGConnectedWebsitesItemBuilder
		itemFromSite:TGItemBuildersSite(@{@"platform" : @"iOS"})
			 botName:@"ExampleBot"];
	TGTestExpectTrue(&outcome, [sparse.detailText isEqualToString:@"iOS"],
			"missing parts leave no separators behind");

	TGConnectedWebsitesItem *nothing = [TGConnectedWebsitesItemBuilder itemFromSite:TGItemBuildersSite(@{}) botName:@""];
	TGTestExpectTrue(&outcome, [nothing.detailText isEqualToString:@""],
			"a site with nothing to say has an empty detail rather than a stray newline");

	TGConnectedWebsitesItem *dated = [TGConnectedWebsitesItemBuilder
		itemFromSite:TGItemBuildersSite(@{@"ip_address" : @"10.0.0.1",
			@"log_in_date" : @1000000000,
			@"last_active_date" : @1200000000})
			 botName:@""];
	TGTestExpectTrue(&outcome, [dated.detailText rangeOfString:@"Logged in "].location != NSNotFound,
			"a login date is labelled");
	TGTestExpectTrue(&outcome, [dated.detailText rangeOfString:@"Last active "].location != NSNotFound,
			"a last-active date is labelled");
	TGTestExpectTrue(&outcome,
		[[TGConnectedWebsitesItemBuilder itemFromSite:TGItemBuildersSite(@{@"ip_address" : @"10.0.0.1",
			@"log_in_date" : @0})
											  botName:@""]
				.detailText
			isEqualToString:@"10.0.0.1"],
		"a zero timestamp is no timestamp, not the epoch");

	return outcome;
}

static TDUser *TGItemBuildersTestUser(NSDictionary *fields) {
	NSMutableDictionary *json = [TDFixtureJSON(@"user", @{
		@"id" : @1}) mutableCopy];
	[json addEntriesFromDictionary:fields];
	return [TDUser objectWithJSON:json];
}

TGTestOutcome TGItemBuildersTestPrivacyContactPickerComposesAName(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
		[TGPrivacyContactName(TGItemBuildersTestUser(@{@"first_name" : @"Ada", @"last_name" : @"Lovelace"}))
			isEqualToString:@"Ada Lovelace"],
		"both names are joined by one space");
	TGTestExpectTrue(&outcome,
		[TGPrivacyContactName(TGItemBuildersTestUser(@{@"first_name" : @"Ada"})) isEqualToString:@"Ada"],
		"a first name alone carries no trailing space");
	TGTestExpectTrue(&outcome,
		[TGPrivacyContactName(TGItemBuildersTestUser(@{@"last_name" : @"Lovelace"})) isEqualToString:@"Lovelace"],
		"a last name alone carries no leading space");
	TGTestExpectTrue(&outcome,
		[TGPrivacyContactName(TGItemBuildersTestUser(@{@"usernames" : TDFixtureJSON(@"usernames", @{ @"active_usernames" : @[ @"ada" ]})}))
			isEqualToString:@"ada"],
		"a nameless contact falls back to its username");
	TGTestExpectTrue(&outcome,
		[TGPrivacyContactName(TGItemBuildersTestUser(@{})) isEqualToString:@"Unknown"],
		"a contact with nothing to show reads as unknown");

	return outcome;
}

TGTestOutcome TGItemBuildersTestPrivacyContactPickerMarksOnlyTheChosenIds(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray *chosen = @[ @11, @13 ];
	TGTestExpectTrue(&outcome,
		TGPrivacyContactChosen(TGItemBuildersTestUser(@{@"id" : @11}), chosen),
		"a listed id is chosen");
	TGTestExpectTrue(&outcome,
		!TGPrivacyContactChosen(TGItemBuildersTestUser(@{@"id" : @12}), chosen),
		"an unlisted id is not chosen");
	TGTestExpectTrue(&outcome,
		!TGPrivacyContactChosen(TGItemBuildersTestUser(@{@"id" : @0}), chosen),
		"a user with no id is never chosen, however long the list");

	return outcome;
}

@interface TGItemBuildersTestCallsIcons : NSObject <TGCallsItemIcons>
@end

@implementation TGItemBuildersTestCallsIcons

- (UIColor *)missedColour {
	return [UIColor redColor];
}

- (UIImage *)arrowImageForOutgoing:(BOOL)outgoing missed:(BOOL)missed {
	return nil;
}

- (UIImage *)avatarWithInitials:(NSString *)initials size:(CGFloat)size colourId:(int64_t)colourId {
	return [UIImage tgHostUndecodableImage];
}

@end

static id<TGCallsItemIcons> TGItemBuildersCallsIcons(void) {
	static TGItemBuildersTestCallsIcons *icons = nil;
	if (!icons)
		icons = [[TGItemBuildersTestCallsIcons alloc] init];
	return icons;
}

static TGCallHistoryItem *TGItemBuildersTestCall(BOOL outgoing, BOOL missed, BOOL declined, NSInteger duration) {
	return [[TGCallHistoryItem alloc] initWithMessageId:1
												 chatId:7
												 userId:7
												   name:nil
												   date:1700000000
											   outgoing:outgoing
												  video:NO
												 missed:missed
											   declined:declined
											   duration:duration];
}

TGTestOutcome TGItemBuildersTestCallsGroupReadsCountKindAndDirection(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGCallHistoryGroup *single = [[TGCallHistoryGroup alloc] initWithFirstCall:TGItemBuildersTestCall(YES, NO, NO, 21)];
	TGCallsItem *singleItem = [TGCallsItemBuilder itemFromGroup:single photo:nil icons:TGItemBuildersCallsIcons()];

	TGTestExpectTrue(&outcome, singleItem.countText == nil,
			"a group holding one call shows no count in brackets");
	TGTestExpectTrue(&outcome, singleItem.dateText.length > 0,
			"the row carries a list date");
	TGTestExpectTrue(&outcome, singleItem.avatarImage != nil,
			"an initials placeholder is always built, so a row never draws empty");

	TGCallHistoryGroup *grouped = [[TGCallHistoryGroup alloc] initWithFirstCall:TGItemBuildersTestCall(YES, NO, NO, 21)];
	[grouped appendItem:TGItemBuildersTestCall(YES, NO, NO, 0)];
	[grouped appendItem:TGItemBuildersTestCall(YES, NO, NO, 0)];
	TGCallsItem *groupedItem = [TGCallsItemBuilder itemFromGroup:grouped photo:nil icons:TGItemBuildersCallsIcons()];
	TGTestExpectTrue(&outcome, [groupedItem.countText isEqualToString:@"(3)"],
			"three calls to the same person collapse into one row counted as (3)");

	TGCallHistoryGroup *missed = [[TGCallHistoryGroup alloc] initWithFirstCall:TGItemBuildersTestCall(NO, YES, NO, 0)];
	TGCallsItem *missedItem = [TGCallsItemBuilder itemFromGroup:missed photo:nil icons:TGItemBuildersCallsIcons()];
	TGTestExpectTrue(&outcome, missedItem.nameColour != nil,
			"a missed call still resolves a name colour rather than leaving it nil");

	return outcome;
}

TGTestOutcome TGItemBuildersTestProfileDetailMarksWhatARowCanDo(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGProfileDetailItem *username = [TGProfileDetailItemBuilder
		 itemFromPair:@[ @"username", @"@natali" ]
		isSongPlaying:NO];
	TGTestExpectTrue(&outcome, username.showsDisclosure && username.selectable,
		"a username opens a screen, so it shows a chevron and can be tapped");
	TGTestExpectTrue(&outcome, [username.labelText isEqualToString:@"username"],
		"the label column carries the translated kind, not the raw key");

	TGProfileDetailItem *contact = [TGProfileDetailItemBuilder
		 itemFromPair:@[ @"contact", @"Mutual contact" ]
		isSongPlaying:NO];
	TGTestExpectTrue(&outcome, !contact.showsDisclosure && !contact.selectable,
		"a row that opens nothing is neither tappable nor chevroned");

	TGProfileDetailItem *phone = [TGProfileDetailItemBuilder
		 itemFromPair:@[ @"mobile", @"+48 123 456 789" ]
		isSongPlaying:NO];
	TGTestExpectTrue(&outcome, phone.selectable && phone.interactionEnabled,
		"a visible phone number can be tapped to call it");

	TGProfileDetailItem *hidden = [TGProfileDetailItemBuilder
		 itemFromPair:@[ @"mobile", @"+48 123 456 789", @YES ]
		isSongPlaying:NO];
	TGTestExpectTrue(&outcome, !hidden.selectable && !hidden.interactionEnabled,
		"a phone number hidden by privacy must not be tappable");
	TGTestExpectTrue(&outcome, ![hidden.valueTextColor isEqual:phone.valueTextColor],
		"a hidden number is greyed out rather than shown in the link colour");

	TGTestExpectTrue(&outcome, [TGProfileDetailItemBuilder itemFromPair:@[ @"gift" ] isSongPlaying:NO] == nil,
		"a pair without a value builds no item, so the caller can fall back");

	return outcome;
}

TGTestOutcome TGItemBuildersTestProfileDetailSongCarriesItsPlaybackGlyph(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGProfileDetailItem *paused = [TGProfileDetailItemBuilder
		 itemFromPair:@[ @"song", @"Wolves" ]
		isSongPlaying:NO];
	TGProfileDetailItem *playing = [TGProfileDetailItemBuilder
		 itemFromPair:@[ @"song", @"Wolves" ]
		isSongPlaying:YES];

	TGTestExpectTrue(&outcome, [paused.valueText hasPrefix:@"\u25b6"],
		"a song that is not playing offers the play glyph");
	TGTestExpectTrue(&outcome, [playing.valueText hasPrefix:@"\u23f8"],
		"a song that is playing offers the pause glyph");
	TGTestExpectTrue(&outcome,
		[paused.valueText rangeOfString:@"Wolves"].location != NSNotFound &&
			[playing.valueText rangeOfString:@"Wolves"].location != NSNotFound,
		"either way the song's own title is still there");
	TGTestExpectTrue(&outcome, paused.selectable,
		"a song row is tappable, since tapping it starts or stops playback");

	return outcome;
}

@interface TGItemBuildersTestSearchStyle : NSObject <TGSearchResultStyle>
@end

@implementation TGItemBuildersTestSearchStyle

- (NSString *)reuseIdentifierForKind:(TGSearchRowKind)kind {
	return kind == TGSearchRowKindMessage ? @"TGSearchRow.Message" : @"TGSearchRow.Generic";
}

- (Class)cellClassForKind:(TGSearchRowKind)kind {
	return [NSObject class];
}

- (UIImage *)avatarWithInitials:(NSString *)initials size:(CGFloat)size colourId:(int64_t)colourId {
	return [UIImage tgHostUndecodableImage];
}

@end

static id<TGSearchResultStyle> TGItemBuildersSearchStyle(void) {
	static TGItemBuildersTestSearchStyle *style = nil;
	if (!style)
		style = [[TGItemBuildersTestSearchStyle alloc] init];
	return style;
}

TGTestOutcome TGItemBuildersTestSearchResultSplitsAContactName(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGSearchResultItem *both = [TGSearchResultItemBuilder
		itemFromRow:@{@"title" : @"Nikolai Orlov",
			@"firstName" : @"Nikolai",
			@"lastName" : @"Orlov",
			@"userId" : @1001}
		  isMessage:NO style:TGItemBuildersSearchStyle()];
	TGTestExpectTrue(&outcome, [both.titleFirst isEqualToString:@"Nikolai"] && [both.titleSecond isEqualToString:@"Orlov"],
		"a contact's two names are carried apart, so the cell can weight them differently");

	TGSearchResultItem *lastOnly = [TGSearchResultItemBuilder
		itemFromRow:@{@"title" : @"Orlov", @"lastName" : @"Orlov"}
		  isMessage:NO style:TGItemBuildersSearchStyle()];
	TGTestExpectTrue(&outcome, [lastOnly.titleFirst isEqualToString:@"Orlov"] && lastOnly.titleSecond == nil,
		"a surname on its own becomes the first half rather than an empty first half");

	TGSearchResultItem *chat = [TGSearchResultItemBuilder
		itemFromRow:@{@"title" : @"Україна 24/7",
			@"chatId" : @(-1001)}
		  isMessage:NO style:TGItemBuildersSearchStyle()];
	TGTestExpectTrue(&outcome, [chat.titleFirst isEqualToString:@"Україна 24/7"] && chat.titleSecond == nil,
		"a chat has one title, not a split name");
	TGTestExpectEqualLongLong(&outcome, chat.avatarColourId, -1001,
		"the avatar colour follows the chat id");

	return outcome;
}

TGTestOutcome TGItemBuildersTestSearchResultMessageAndHashtagRows(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGSearchResultItem *message = [TGSearchResultItemBuilder
		itemFromRow:@{@"title" : @"Україна 24/7",
			@"author" : @"Nikolai Orlov",
			@"subtitle" : @"При это такая шутка",
			@"date" : @"4 Sep",
			@"chatId" : @(-1001)}
		  isMessage:YES style:TGItemBuildersSearchStyle()];
	TGTestExpectTrue(&outcome, message.kind == TGSearchRowKindMessage,
		"a message hit is its own row kind, since it is drawn by a taller cell");
	TGTestExpectTrue(&outcome, [message.authorText isEqualToString:@"Nikolai Orlov"],
		"a message hit carries the author line the chat hit has no room for");
	TGTestExpectTrue(&outcome, [message.dateText isEqualToString:@"4 Sep"],
		"the date is carried as the text the client already formatted");
	TGTestExpectTrue(&outcome, !message.avatarIsPrecomputed,
		"a message hit asks its owner for the avatar rather than carrying one");

	TGSearchResultItem *hashtag = [TGSearchResultItemBuilder
		itemFromRow:@{@"title" : @"#kyiv", @"hashtag" : @"#kyiv"}
		  isMessage:NO style:TGItemBuildersSearchStyle()];
	TGTestExpectTrue(&outcome, hashtag.avatarIsPrecomputed && hashtag.avatarPrecomputed != nil,
		"a hashtag row draws its own initial, so it carries the image with it");
	TGTestExpectEqualLongLong(&outcome, hashtag.avatarColourId, 0,
		"a hashtag row has no chat to take a colour from");

	return outcome;
}
