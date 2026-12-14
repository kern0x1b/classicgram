#import "tg_stories_tests.h"
#import "TDFixtures.h"
#import "TDStory.h"
#import "TDStoryPrivacySettings.h"
#import "TDStoryPrivacySettingsSelectedUsers.h"
#import "TDStoryPrivacySettingsContacts.h"
#import "TDInputStoryContent.h"
#import "TDInputStoryContentVideo.h"
#import "TDInputStoryContentPhoto.h"
#import "TDInputFileId.h"
#import "TGChannelsDerivation.h"
#import "TGStoryGraph.h"
#import "TDInputStoryArea.h"
#import "TDInputStoryAreaType.h"
#import "TDAreaPosition.h"
#import "TDStatisticalGraph.h"
#import "TDMessageSender.h"
#import "TDMessageSenderUser.h"
#import "TDStoryList.h"
#import "../../src/TDLibClient/TGStoryDerivation.h"
#import "../../src/TDLibClient/TGStatisticsGraph.h"
#import "../../src/TDLibClient/TGChannelsDerivation.h"

TGTestOutcome TGStoriesTestPrivacySettingsKinds(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDStoryPrivacySettings *closeFriends = TGStoryPrivacySettingsFor(TGStoryPrivacyCloseFriends, nil);
	TGTestExpectTrue(&outcome, closeFriends.kind == TDStoryPrivacySettingsKindStoryPrivacySettingsCloseFriends,
			"the close friends choice builds the close friends settings");

	TDStoryPrivacySettings *selected = TGStoryPrivacySettingsFor(TGStoryPrivacySelected, @[@1001, @1002]);
	TGTestExpectTrue(&outcome, selected.kind == TDStoryPrivacySettingsKindStoryPrivacySettingsSelectedUsers,
			"the selected choice builds the selected users settings");
	TGTestExpectEqualInteger(&outcome, ((TDStoryPrivacySettingsSelectedUsers *)selected).userIds.count, 2,
			"the selected choice carries the given user ids");

	TDStoryPrivacySettings *contacts = TGStoryPrivacySettingsFor(TGStoryPrivacyContacts, @[@1003]);
	TGTestExpectTrue(&outcome, contacts.kind == TDStoryPrivacySettingsKindStoryPrivacySettingsContacts,
			"the contacts choice builds the contacts settings");
	TGTestExpectEqualInteger(&outcome, ((TDStoryPrivacySettingsContacts *)contacts).exceptUserIds.count, 1,
			"the contacts choice carries the given user ids as exceptions");

	TDStoryPrivacySettings *everyone = TGStoryPrivacySettingsFor(TGStoryPrivacyEveryone, nil);
	TGTestExpectTrue(&outcome, everyone.kind == TDStoryPrivacySettingsKindStoryPrivacySettingsEveryone,
			"the everyone choice builds the everyone settings");

	TDStoryPrivacySettings *unrecognised = TGStoryPrivacySettingsFor(@"something-unrecognised", nil);
	TGTestExpectTrue(&outcome, unrecognised.kind == TDStoryPrivacySettingsKindStoryPrivacySettingsEveryone,
			"an unrecognised privacy string builds the everyone settings");

	return outcome;
}

static TDStory *TGStoriesTestStory(NSDictionary *content) {
	return [TDStory objectWithJSON:TDFixtureJSON(@"story", @{@"content" : content})];
}

TGTestOutcome TGStoriesTestRepostContentKinds(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDInputStoryContent *video = TGStoryRepostInputContent(TGStoriesTestStory(TDFixtureJSON(@"storyContentVideo", @{@"video" : TDFixtureJSON(@"storyVideo", @{@"duration" : @12.5, @"video" : TDFixtureJSON(@"file", @{@"id" : @42})})})));
	TGTestExpectTrue(&outcome, video.kind == TDInputStoryContentKindInputStoryContentVideo,
			"a video story reposts as a video content");
	TGTestExpectEqualInteger(&outcome, ((TDInputFileId *)((TDInputStoryContentVideo *)video).video).identifier, 42,
			"a video repost keeps the video file identifier");
	TGTestExpectTrue(&outcome, ((TDInputStoryContentVideo *)video).duration == 12.5,
			"a video repost keeps the duration");

	TDInputStoryContent *photo = TGStoryRepostInputContent(TGStoriesTestStory(TDFixtureJSON(@"storyContentPhoto", @{@"photo" : TDFixtureJSON(@"photo", @{@"sizes" : @[TDFixtureJSON(@"photoSize", @{@"photo" : TDFixtureJSON(@"file", @{@"id" : @7})})]})})));
	TGTestExpectTrue(&outcome, photo.kind == TDInputStoryContentKindInputStoryContentPhoto,
			"a photo story reposts as a photo content");
	TGTestExpectEqualInteger(&outcome, ((TDInputFileId *)((TDInputStoryContentPhoto *)photo).photo).identifier, 7,
			"a photo repost keeps the photo file identifier");

	TGTestExpectTrue(&outcome, TGStoryRepostInputContent(TGStoriesTestStory(TDFixtureJSON(@"storyContentVideo", @{}))) == nil,
			"a video story without its file cannot be reposted");
	TGTestExpectTrue(&outcome, TGStoryRepostInputContent(TGStoriesTestStory(TDFixtureJSON(@"storyContentUnsupported", @{}))) == nil,
			"a story of another kind cannot be reposted");
	TGTestExpectTrue(&outcome, TGStoryRepostInputContent(nil) == nil,
			"a missing source story cannot be reposted");

	return outcome;
}

TGTestOutcome TGStoriesTestInputAreaKinds(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDInputStoryArea *location = TGStoryInputArea(@"location", 10.0, 20.0, 30.0, 40.0, 1.5, 2.5, nil, 0, 0, nil);
	TGTestExpectTrue(&outcome, location.type.kind == TDInputStoryAreaTypeKindInputStoryAreaTypeLocation,
			"a location area builds a location type");
	TGTestExpectTrue(&outcome, location.position.xPercentage == 10.0 && location.position.heightPercentage == 40.0,
			"an area keeps the position it was placed at");

	TDInputStoryArea *link = TGStoryInputArea(@"link", 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, @"https://example.com", 0, 0, nil);
	TGTestExpectTrue(&outcome, link.type.kind == TDInputStoryAreaTypeKindInputStoryAreaTypeLink,
			"a link area builds a link type");

	TDInputStoryArea *message = TGStoryInputArea(@"message", 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, nil, 1001, 77, nil);
	TGTestExpectTrue(&outcome, message.type.kind == TDInputStoryAreaTypeKindInputStoryAreaTypeMessage,
			"a message area builds a message type");

	TDInputStoryArea *reaction = TGStoryInputArea(@"reaction", 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, nil, 0, 0, @"🔥");
	TGTestExpectTrue(&outcome, reaction.type.kind == TDInputStoryAreaTypeKindInputStoryAreaTypeSuggestedReaction,
			"a reaction area builds a suggested reaction type");

	TGTestExpectTrue(&outcome, TGStoryInputArea(@"sticker", 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, nil, 0, 0, nil) == nil,
			"an area of an unknown kind is not built");
	TGTestExpectTrue(&outcome, TGStoryInputArea(nil, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, nil, 0, 0, nil) == nil,
			"an area without a kind is not built");

	return outcome;
}

TGTestOutcome TGStoriesTestGraphEntries(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDStatisticalGraph *data = [TDStatisticalGraph objectWithJSON:TDFixtureJSON(@"statisticalGraphData", @{
		@"json_data" : @"{\"x\":1}",
	})];
	TGStatisticsGraph *fromData = TGStoryGraphEntry(@"story_interaction_graph", @"Views", data);
	TGTestExpectTrue(&outcome, fromData.graph == data,
			"a data graph keeps its graph");
	TGTestExpectTrue(&outcome, [fromData.key isEqualToString:@"story_interaction_graph"],
			"a data graph keeps its key");
	TGTestExpectTrue(&outcome, [fromData.title isEqualToString:@"Views"],
			"a data graph keeps its title");

	TDStatisticalGraph *async = [TDStatisticalGraph objectWithJSON:TDFixtureJSON(@"statisticalGraphAsync", @{
		@"token" : @"abc",
	})];
	TGStatisticsGraph *fromAsync = TGStoryGraphEntry(@"story_reaction_graph", @"Reactions", async);
	TGTestExpectTrue(&outcome, [TGChannelsGraphToken(fromAsync.graph) isEqualToString:@"abc"],
			"an async graph keeps its token");

	TDStatisticalGraph *failed = [TDStatisticalGraph objectWithJSON:TDFixtureJSON(@"statisticalGraphError", @{
		@"error_message" : @"not available",
	})];
	TGTestExpectTrue(&outcome, [TGStoryGraph graphWithKey:@"story_reaction_graph" title:@"Reactions" graph:failed] == nil,
			"a graph that failed to load has no entry");
	TGTestExpectTrue(&outcome, [TGStoryGraph graphWithKey:@"story_reaction_graph" title:@"Reactions" graph:nil] == nil,
			"a missing graph has no entry");

	return outcome;
}

TGTestOutcome TGStoriesTestSenderAndListSelection(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDMessageSender *user = TGStorySenderFor(NO, 1001);
	TGTestExpectTrue(&outcome, user.kind == TDMessageSenderKindMessageSenderUser,
			"a sender that is not a chat is a user sender");
	TGTestExpectEqualLongLong(&outcome, ((TDMessageSenderUser *)user).userId, 1001,
			"a user sender keeps the user identifier");

	TDMessageSender *chat = TGStorySenderFor(YES, -100123);
	TGTestExpectTrue(&outcome, chat.kind == TDMessageSenderKindMessageSenderChat,
			"a chat sender is a chat sender");

	TGTestExpectTrue(&outcome, TGStoryListFor(NO).kind == TDStoryListKindStoryListMain,
			"the main list is selected when stories are not archived");
	TGTestExpectTrue(&outcome, TGStoryListFor(YES).kind == TDStoryListKindStoryListArchive,
			"the archive list is selected when stories are archived");

	return outcome;
}
