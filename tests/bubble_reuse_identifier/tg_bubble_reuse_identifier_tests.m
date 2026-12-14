#import "tg_bubble_reuse_identifier_tests.h"
#import "TDLib.h"
#import "../../src/Screens/Chat/TGBubbleReuseIdentifier.h"

static NSString *TGReuseForKind(TDMessageContentKind kind, BOOL isAlbum, BOOL isService, BOOL isAnimatedSticker,
		BOOL rendersAsSticker, BOOL burnsOnOpening) {
	return TGBubbleReuseIdentifierForCellKind(TGBubbleCellKindForMessage(kind, isAlbum, isService,
			isAnimatedSticker, rendersAsSticker, burnsOnOpening));
}

static NSString *TGReuseFor(TDMessageContentKind kind) {
	return TGReuseForKind(kind, NO, NO, NO, NO, NO);
}

TGTestOutcome TGBubbleReuseIdentifierTestEveryKindLandsOnItsOwnCell(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, [TGReuseFor(TDMessageContentKindMessageText) isEqualToString:@"TGBubbleCell.Text"],
			"text is a text bubble");
	TGTestExpectTrue(&outcome, [TGReuseFor(TDMessageContentKindMessagePhoto) isEqualToString:@"TGBubbleCell.Photo"],
			"a photo is a picture bubble");
	TGTestExpectTrue(&outcome, [TGReuseFor(TDMessageContentKindMessageVideo) isEqualToString:@"TGBubbleCell.Photo"],
			"and so is a video");
	TGTestExpectTrue(&outcome,
			[TGReuseFor(TDMessageContentKindMessageVideoNote) isEqualToString:@"TGBubbleCell.VideoNote"],
			"a round note gets the round cell whether or not its size has arrived");
	TGTestExpectTrue(&outcome,
			[TGReuseFor(TDMessageContentKindMessageVoiceNote) isEqualToString:@"TGBubbleCell.Voice"],
			"a voice note gets the voice cell");
	TGTestExpectTrue(&outcome, [TGReuseFor(TDMessageContentKindMessageCall) isEqualToString:@"TGBubbleCell.Call"],
			"a call gets the call cell");
	TGTestExpectTrue(&outcome,
			[TGReuseFor(TDMessageContentKindMessageGroupCall) isEqualToString:@"TGBubbleCell.Call"],
			"and so does a group call");
	TGTestExpectTrue(&outcome,
			[TGReuseFor(TDMessageContentKindMessageContact) isEqualToString:@"TGBubbleCell.File"],
			"a contact is drawn by the file cell, as a document and an audio file are");
	TGTestExpectTrue(&outcome, [TGReuseFor(TDMessageContentKindMessagePoll) isEqualToString:@"TGBubbleCell.Poll"],
			"a poll gets the poll cell");
	TGTestExpectTrue(&outcome,
			[TGReuseFor(TDMessageContentKindMessageChecklist) isEqualToString:@"TGBubbleCell.Checklist"],
			"a checklist gets the checklist cell");
	TGTestExpectTrue(&outcome,
			[TGReuseFor(TDMessageContentKindMessageVenue) isEqualToString:@"TGBubbleCell.Location"],
			"a venue is a map card, as a location and a live location are");
	TGTestExpectTrue(&outcome,
			[TGReuseFor(TDMessageContentKindUnknown)
					isEqualToString:@"TGBubbleCell.Text"],
			"a kind this build has never heard of still gets a cell rather than nothing");

	TGTestExpectTrue(&outcome,
			[TGReuseForKind(TDMessageContentKindMessagePhoto, YES, NO, NO, NO, NO)
					isEqualToString:@"TGBubbleCell.Album"],
			"a photo that belongs to a mosaic is drawn by the album cell");
	TGTestExpectTrue(&outcome,
			[TGReuseForKind(TDMessageContentKindMessageChatChangeTitle, NO, YES, NO, NO, NO)
					isEqualToString:@"TGBubbleCell.Service"],
			"a service line is drawn by the service cell whatever its kind");
	TGTestExpectTrue(&outcome,
			[TGReuseForKind(TDMessageContentKindMessageSticker, NO, NO, YES, NO, NO)
					isEqualToString:@"TGBubbleCell.AnimatedSticker"],
			"a sticker with a lottie file on disk animates");
	TGTestExpectTrue(&outcome,
			[TGReuseForKind(TDMessageContentKindMessageDice, NO, NO, NO, YES, NO)
					isEqualToString:@"TGBubbleCell.Sticker"],
			"a dice that resolved to a sticker is drawn as one");
	TGTestExpectTrue(&outcome,
			[TGReuseForKind(TDMessageContentKindMessageDice, NO, NO, NO, NO, NO)
					isEqualToString:@"TGBubbleCell.BareEmoji"],
			"and one that did not is drawn as a bare emoji");

	return outcome;
}

TGTestOutcome TGBubbleReuseIdentifierTestBurningMediaKeepsItsLabel(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
			[TGReuseForKind(TDMessageContentKindMessagePhoto, NO, NO, NO, NO, YES)
					isEqualToString:@"TGBubbleCell.Text"],
			"a view-once photo has no picture to draw yet, so it is the row that carries the "
			"tap-to-open line");
	TGTestExpectTrue(&outcome,
			[TGReuseForKind(TDMessageContentKindMessageVideoNote, NO, NO, NO, NO, YES)
					isEqualToString:@"TGBubbleCell.Text"],
			"a view-once round note carries the same line rather than an empty circle");
	TGTestExpectTrue(&outcome,
			[TGReuseForKind(TDMessageContentKindMessageVideoNote, NO, NO, NO, NO, NO)
					isEqualToString:@"TGBubbleCell.VideoNote"],
			"an ordinary round note is still a circle");
	TGTestExpectTrue(&outcome,
			[TGReuseForKind(TDMessageContentKindMessageVoiceNote, NO, NO, NO, NO, YES)
					isEqualToString:@"TGBubbleCell.Voice"],
			"a view-once voice note keeps the voice cell, which already draws its own state");

	return outcome;
}
