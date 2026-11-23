#import "tg_media_items_tests.h"
#import "TDFixtures.h"
#import "TDLib.h"
#import "../../src/Wire/Message/TGMessageModel.h"
#import "../../src/Wire/TD/TDObject+Decode.h"
#import "../../src/Screens/Media/TGMediaViewControllerInternal.h"

static NSDictionary *TGMediaItemsRawPhotoMessage(void) {
	NSDictionary *file = TDFixtureJSON(@"file", @{
		@"id" : @321,
		@"remote" : TDFixtureJSON(@"remoteFile", @{ @"unique_id" : @"photo-321" }),
	});
	NSDictionary *size = TDFixtureJSON(@"photoSize", @{
		@"photo" : file,
		@"width" : @320,
		@"height" : @240,
	});
	NSDictionary *photo = TDFixtureJSON(@"photo", @{
		@"sizes" : @[ size ],
		@"minithumbnail" : TDFixtureJSON(@"minithumbnail", @{ @"data" : @"AQID" }),
	});
	return TDFixtureJSON(@"message", @{
		@"id" : @77,
		@"chat_id" : @(-100),
		@"content" : TDFixtureJSON(@"messagePhoto", @{ @"photo" : photo }),
	});
}

static void TGMediaItemsExpectTypedItem(TGTestOutcome *outcome, NSDictionary *item, const char *reason) {
	TGTestExpectTrue(outcome, item != nil, reason);
	TGTestExpectTrue(outcome, [item[@"message"] isKindOfClass:TDMessage.class],
		"the media item must carry a TDMessage, not the raw JSON");
	TGTestExpectTrue(outcome, [((TDMessage *)item[@"message"]).content isKindOfClass:TDMessagePhoto.class],
		"the carried message must hold typed photo content");
	(void)TGMediaMinithumbForItem(item);
}

TGTestOutcome TGMediaItemsTestRawMessageBuildsTypedItem(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	TGMediaItemsExpectTypedItem(&outcome, TGMediaItemFromMessage(TGMediaItemsRawPhotoMessage()),
		"a raw TDLib photo message must build a media item");
	return outcome;
}

TGTestOutcome TGMediaItemsTestTypedCarrierBuildsTypedItem(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	NSDictionary *raw = TGMediaItemsRawPhotoMessage();
	TDMessage *typed = [TDMessage decodeJSON:raw source:TGDecodeSourceAnswer];
	TGTestExpectTrue(&outcome, typed != nil, "the fixture must decode as a TDMessage");
	TGMediaItemsExpectTypedItem(&outcome, TGMediaItemFromMessage(@{ TGMessageModelKey : typed }),
		"a flat carrier of a TDMessage must build the same media item");
	return outcome;
}

TGTestOutcome TGMediaItemsTestRawCarrierIsConverted(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	TGMediaItemsExpectTypedItem(&outcome, TGMediaItemFromMessage(@{ TGMessageModelKey : TGMediaItemsRawPhotoMessage() }),
		"a raw dictionary left in typedMessage must be converted before the item is built");
	return outcome;
}
