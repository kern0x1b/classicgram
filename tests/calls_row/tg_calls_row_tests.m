#import "tg_calls_row_tests.h"
#import "../../src/Calls/TGCallHistoryGroup.h"
#import "../../src/Calls/TGCallHistoryItem.h"
#import "../../src/Screens/Calls/TGCallsRowText.h"
#import "../../src/Screens/Calls/TGCallListCell.h"
#import "../../src/Screens/Calls/Items/TGCallsItem.h"
#import "../../src/Screens/Calls/Items/TGCallsItemBuilder.h"

static TGCallHistoryItem *TGCallsRowTestCall(BOOL outgoing, BOOL video, BOOL missed, BOOL declined, NSInteger duration) {
	return [[TGCallHistoryItem alloc] initWithMessageId:1
												 chatId:77
												 userId:77
												   name:@"Ada"
												   date:1000000000
											   outgoing:outgoing
												  video:video
												 missed:missed
											   declined:declined
											   duration:duration];
}

static TGCallHistoryGroup *TGCallsRowTestGroup(NSString *name, NSArray<TGCallHistoryItem *> *calls) {
	TGCallHistoryGroup *group = [[TGCallHistoryGroup alloc] initWithFirstCall:calls.firstObject];
	group.name = name;
	for (NSUInteger index = 1; index < calls.count; index++)
		[group appendItem:calls[index]];
	return group;
}

TGTestOutcome TGCallsRowTestKindTextNamesEveryCombination(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
			[TGCallsKindText(TGCallsRowTestCall(NO, NO, NO, NO, 0)) isEqualToString:@"Incoming Call"],
			"a call with no flags at all is an incoming voice call");
	TGTestExpectTrue(&outcome,
			[TGCallsKindText(TGCallsRowTestCall(YES, NO, NO, NO, 0)) isEqualToString:@"Outgoing Call"],
			"an outgoing voice call says so");
	TGTestExpectTrue(&outcome,
			[TGCallsKindText(TGCallsRowTestCall(NO, YES, NO, NO, 0)) isEqualToString:@"Incoming Video Call"],
			"video changes the noun, not the direction");
	TGTestExpectTrue(&outcome,
			[TGCallsKindText(TGCallsRowTestCall(YES, YES, NO, NO, 0)) isEqualToString:@"Outgoing Video Call"],
			"an outgoing video call names both");
	TGTestExpectTrue(&outcome,
			[TGCallsKindText(TGCallsRowTestCall(NO, NO, YES, NO, 0)) isEqualToString:@"Missed Call"],
			"a call that rang here and was never answered is the one the list calls missed");
	TGTestExpectTrue(&outcome,
			[TGCallsKindText(TGCallsRowTestCall(YES, NO, YES, NO, 0)) isEqualToString:@"Outgoing Call"],
			"a call we placed and gave up on is still a call we made, never one we missed");
	TGTestExpectTrue(&outcome,
			[TGCallsKindText(TGCallsRowTestCall(NO, YES, YES, NO, 0)) isEqualToString:@"Missed Video Call"],
			"a missed video call keeps the noun");
	TGTestExpectTrue(&outcome,
			[TGCallsKindText(TGCallsRowTestCall(NO, NO, YES, YES, 0)) isEqualToString:@"Incoming Call"],
			"a call we turned down was not missed - we answered it by declining it");
	TGTestExpectTrue(&outcome,
			[TGCallsKindText(TGCallsRowTestCall(NO, YES, YES, YES, 0)) isEqualToString:@"Incoming Video Call"],
			"declining a video call reads the same way");
	TGTestExpectTrue(&outcome,
			[TGCallsKindText(TGCallsRowTestCall(YES, NO, YES, YES, 0)) isEqualToString:@"Outgoing Call"],
			"the other side declining our call leaves it an outgoing call");
	TGTestExpectTrue(&outcome,
			[TGCallsKindText(TGCallsRowTestCall(YES, YES, YES, NO, 0)) isEqualToString:@"Outgoing Video Call"],
			"all three flags together");

	for (NSUInteger bits = 0; bits < 16; bits++) {
		TGCallHistoryItem *call = TGCallsRowTestCall((bits & 1) != 0, (bits & 2) != 0, (bits & 4) != 0, (bits & 8) != 0, 0);
		BOOL saysMissed = [TGCallsKindText(call) rangeOfString:@"Missed"].location != NSNotFound;
		TGTestExpectTrue(&outcome, saysMissed == call.wasMissedByMe,
				"a row reads as missed exactly when it is drawn in the missed colour");
	}

	return outcome;
}

TGTestOutcome TGCallsRowTestMissedByMeExcludesDeclinedAndOutgoing(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGCallsRowTestCall(NO, NO, YES, NO, 0).wasMissedByMe,
			"a missed incoming call I did not decline was missed by me");
	TGTestExpectTrue(&outcome, !TGCallsRowTestCall(NO, NO, YES, YES, 0).wasMissedByMe,
			"a call I declined is not one I missed, so it is not drawn in red");
	TGTestExpectTrue(&outcome, !TGCallsRowTestCall(YES, NO, YES, NO, 0).wasMissedByMe,
			"a call the other side missed is not mine to have missed");
	TGTestExpectTrue(&outcome, !TGCallsRowTestCall(NO, NO, NO, NO, 0).wasMissedByMe,
			"a connected call was not missed");

	return outcome;
}

TGTestOutcome TGCallsRowTestDurationTextGrowsAnHourColumn(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, [TGCallsDurationText(0) isEqualToString:@""],
			"a call of no length has no duration to print");
	TGTestExpectTrue(&outcome, [TGCallsDurationText(-5) isEqualToString:@""],
			"a negative duration is no duration");
	TGTestExpectTrue(&outcome, [TGCallsDurationText(9) isEqualToString:@"0:09"],
			"seconds are two digits behind a zero minute");
	TGTestExpectTrue(&outcome, [TGCallsDurationText(59) isEqualToString:@"0:59"],
			"the last second before a minute");
	TGTestExpectTrue(&outcome, [TGCallsDurationText(60) isEqualToString:@"1:00"],
			"a whole minute");
	TGTestExpectTrue(&outcome, [TGCallsDurationText(3599) isEqualToString:@"59:59"],
			"the last second before an hour still has no hour column");
	TGTestExpectTrue(&outcome, [TGCallsDurationText(3600) isEqualToString:@"1:00:00"],
			"an hour adds a column rather than counting to 60 minutes");
	TGTestExpectTrue(&outcome, [TGCallsDurationText(3661) isEqualToString:@"1:01:01"],
			"hours, minutes and seconds are each padded");

	return outcome;
}

TGTestOutcome TGCallsRowTestSubtitleAppendsADurationOnlyWhenThereIsOne(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
			[TGCallsSubtitleText(TGCallsRowTestCall(NO, NO, NO, NO, 95)) isEqualToString:@"Incoming Call (1:35)"],
			"a connected call shows its length in brackets after the kind");
	TGTestExpectTrue(&outcome,
			[TGCallsSubtitleText(TGCallsRowTestCall(NO, NO, YES, NO, 0)) isEqualToString:@"Missed Call"],
			"a missed call has no length, so no empty brackets");
	TGTestExpectTrue(&outcome,
			[TGCallsSubtitleText(TGCallsRowTestCall(NO, NO, NO, NO, 0)) isEqualToString:@"Incoming Call"],
			"a zero duration is treated as absent");

	return outcome;
}

TGTestOutcome TGCallsRowTestInitialsTakeOneComposedCharacter(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, [TGCallsInitials(@"ada") isEqualToString:@"A"],
			"an initial is upper case");
	TGTestExpectTrue(&outcome, [TGCallsInitials(@"  ada") isEqualToString:@"A"],
			"leading space is not an initial");
	TGTestExpectTrue(&outcome, [TGCallsInitials(@"") isEqualToString:@"?"],
			"a nameless caller gets a question mark, not an empty plate");
	TGTestExpectTrue(&outcome, [TGCallsInitials(@"   ") isEqualToString:@"?"],
			"a name of only spaces is no name");
	TGTestExpectTrue(&outcome, [TGCallsInitials(nil) isEqualToString:@"?"],
			"a nil name must not crash the avatar");
	TGTestExpectTrue(&outcome, [TGCallsInitials(@"\U0001F600ada") isEqualToString:@"\U0001F600"],
			"an emoji is one composed character, never half a surrogate pair");

	return outcome;
}

TGTestOutcome TGCallsRowTestDisplayNameFallsBackToUnknown(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, [TGCallsDisplayName(@"Ada") isEqualToString:@"Ada"],
			"a resolved name is shown");
	TGTestExpectTrue(&outcome, [TGCallsDisplayName(@"") isEqualToString:@"Unknown"],
			"an empty name is not a name");
	TGTestExpectTrue(&outcome, [TGCallsDisplayName(nil) isEqualToString:@"Unknown"],
			"a caller with no name at all is unknown");

	return outcome;
}

TGTestOutcome TGCallsRowTestItemCarriesTheGroupsFields(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGCallsItem *item = [TGCallsItemBuilder itemFromGroup:TGCallsRowTestGroup(@"Ada", @[ TGCallsRowTestCall(NO, NO, NO, NO, 95) ])
													photo:nil];

	TGTestExpectTrue(&outcome, item.slotCellClass == [TGCallListCell class],
			"a call group is drawn by the call cell");
	TGTestExpectTrue(&outcome, [item.nameText isEqualToString:@"Ada"], "the caller's name is the title");
	TGTestExpectTrue(&outcome, [item.subtitleText isEqualToString:@"Incoming Call (1:35)"],
			"a single call reads as its kind and length");
	TGTestExpectTrue(&outcome, item.countText == nil,
			"one call carries no repeat count");
	TGTestExpectTrue(&outcome, item.dateText.length > 0, "every row is dated");
	TGTestExpectTrue(&outcome, item.avatarImage != nil,
			"there is always something to draw before the photo arrives");
	TGTestExpectTrue(&outcome, item.arrowImage != nil, "and an arrow for the direction");

	TGHostSetNamedImageSize(@"TGHostCallPhoto", CGSizeMake(kCallAvatarSide, kCallAvatarSide));
	UIImage *photo = [UIImage imageNamed:@"TGHostCallPhoto"];
	TGCallsItem *withPhoto = [TGCallsItemBuilder itemFromGroup:TGCallsRowTestGroup(@"Ada", @[ TGCallsRowTestCall(NO, NO, NO, NO, 0) ])
														 photo:photo];
	TGTestExpectTrue(&outcome, withPhoto.avatarImage == photo,
			"a loaded photo is the avatar the row draws");

	TGCallsItem *nameless = [TGCallsItemBuilder itemFromGroup:TGCallsRowTestGroup(nil, @[ TGCallsRowTestCall(NO, NO, NO, NO, 0) ])
														photo:nil];
	TGTestExpectTrue(&outcome, [nameless.nameText isEqualToString:@"Unknown"],
			"a group whose caller has no name still builds a row");

	return outcome;
}

TGTestOutcome TGCallsRowTestItemColoursOnlyACallMissedByMe(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGCallsItem *missed = [TGCallsItemBuilder itemFromGroup:TGCallsRowTestGroup(@"Ada", @[ TGCallsRowTestCall(NO, NO, YES, NO, 0) ])
													  photo:nil];
	TGTestExpectTrue(&outcome, missed.nameColour == TGCallsMissedColour(),
			"a call I missed is drawn in the missed colour");

	TGCallsItem *declined = [TGCallsItemBuilder itemFromGroup:TGCallsRowTestGroup(@"Ada", @[ TGCallsRowTestCall(NO, NO, YES, YES, 0) ])
														photo:nil];
	TGTestExpectTrue(&outcome, declined.nameColour != TGCallsMissedColour(),
			"a call I declined is not red");

	TGCallsItem *outgoing = [TGCallsItemBuilder itemFromGroup:TGCallsRowTestGroup(@"Ada", @[ TGCallsRowTestCall(YES, NO, YES, NO, 0) ])
														photo:nil];
	TGTestExpectTrue(&outcome, outgoing.nameColour != TGCallsMissedColour(),
			"a call the other side missed is not red on my side");

	return outcome;
}

TGTestOutcome TGCallsRowTestItemCountsRepeatedCallsAndDropsTheDuration(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGCallsItem *repeated = [TGCallsItemBuilder itemFromGroup:TGCallsRowTestGroup(@"Ada", @[
		TGCallsRowTestCall(NO, NO, NO, NO, 95),
		TGCallsRowTestCall(NO, NO, NO, NO, 10),
		TGCallsRowTestCall(NO, NO, NO, NO, 3),
	]) photo:nil];
	TGTestExpectTrue(&outcome, [repeated.countText isEqualToString:@"(3)"],
			"three calls in a row are counted beside the name");
	TGTestExpectTrue(&outcome, [repeated.subtitleText isEqualToString:@"Incoming Call"],
			"a group of calls has no single length to show, so the subtitle is the kind alone");

	TGCallsItem *newest = [TGCallsItemBuilder itemFromGroup:TGCallsRowTestGroup(@"Ada", @[
		TGCallsRowTestCall(NO, NO, YES, NO, 0),
		TGCallsRowTestCall(NO, NO, NO, NO, 95),
	]) photo:nil];
	TGTestExpectTrue(&outcome, [newest.subtitleText isEqualToString:@"Missed Call"],
			"the subtitle describes the newest call in the group, which is the first");

	return outcome;
}

TGTestOutcome TGCallsRowTestCellShowsTheItemAndPrefersALoadedAvatar(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGCallHistoryGroup *group = TGCallsRowTestGroup(@"Ada", @[
		TGCallsRowTestCall(NO, NO, NO, NO, 95),
		TGCallsRowTestCall(NO, NO, NO, NO, 10),
	]);
	TGCallsItem *item = [TGCallsItemBuilder itemFromGroup:group photo:nil];
	TGCallListCell *cell = [[TGCallListCell alloc] initWithStyle:UITableViewCellStyleDefault
												reuseIdentifier:@"TGCallListCell"];

	[cell configureWithSlotData:item];
	TGTestExpectTrue(&outcome, [cell.nameLabel.text isEqualToString:@"Ada"],
			"the cell shows the item's name");
	TGTestExpectTrue(&outcome, [cell.countLabel.text isEqualToString:@"(2)"],
			"and its repeat count");
	TGTestExpectTrue(&outcome, [cell.subtitleLabel.text isEqualToString:item.subtitleText],
			"and its subtitle");
	TGTestExpectTrue(&outcome, cell.nameLabel.textColor == item.nameColour &&
					cell.countLabel.textColor == item.nameColour,
			"the name and the count are coloured together, so a missed call reddens both");
	TGTestExpectTrue(&outcome, cell.avatarView.image == item.avatarImage,
			"with no photo loaded the placeholder is drawn");

	TGHostSetNamedImageSize(@"TGHostCallPhoto", CGSizeMake(kCallAvatarSide, kCallAvatarSide));
	UIImage *photo = [UIImage imageNamed:@"TGHostCallPhoto"];
	TGCallsItem *withPhoto = [TGCallsItemBuilder itemFromGroup:group photo:photo];
	[cell configureWithSlotData:withPhoto];
	TGTestExpectTrue(&outcome, cell.avatarView.image == photo,
			"a loaded photo replaces the placeholder");

	TGCallsItem *plain = [TGCallsItemBuilder itemFromGroup:TGCallsRowTestGroup(@"Bob", @[ TGCallsRowTestCall(NO, NO, NO, NO, 0) ])
													 photo:nil];
	[cell configureWithSlotData:plain];
	TGTestExpectTrue(&outcome, cell.countLabel.text == nil,
			"a reused cell must not keep the previous row's repeat count");

	return outcome;
}

TGTestOutcome TGCallsRowTestGroupContinuesOnlyForTheSameRun(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGCallHistoryGroup *group = TGCallsRowTestGroup(@"Ada", @[ TGCallsRowTestCall(NO, NO, NO, NO, 95) ]);
	TGCallHistoryItem *otherCaller = [[TGCallHistoryItem alloc] initWithMessageId:2
																		   chatId:88
																		   userId:88
																			 name:@"Bob"
																			 date:1000000000
																		 outgoing:NO
																			video:NO
																		   missed:NO
																		 declined:NO
																		 duration:0];

	TGTestExpectTrue(&outcome, [group continuesWithItem:TGCallsRowTestCall(NO, YES, NO, NO, 0)],
			"the same caller, direction and outcome continue the run, whatever the video flag or duration");
	TGTestExpectTrue(&outcome, ![group continuesWithItem:TGCallsRowTestCall(YES, NO, NO, NO, 0)],
			"an outgoing call starts a new run");
	TGTestExpectTrue(&outcome, ![group continuesWithItem:TGCallsRowTestCall(NO, NO, YES, NO, 0)],
			"a missed call starts a new run");
	TGTestExpectTrue(&outcome, ![group continuesWithItem:otherCaller],
			"another caller starts a new run");
	TGTestExpectEqualInteger(&outcome, group.calls.count, 1,
			"asking whether a call continues the run must not add it to the run");

	[group appendItem:TGCallsRowTestCall(NO, NO, NO, NO, 10)];
	TGTestExpectEqualInteger(&outcome, group.calls.count, 2,
			"appending a continuing call adds it to the run, newest first");
	TGTestExpectTrue(&outcome, group.newest.duration == 95,
			"the newest call stays the first one the group was started with");

	return outcome;
}
