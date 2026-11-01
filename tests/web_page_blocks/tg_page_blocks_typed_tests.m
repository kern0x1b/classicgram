#import "tg_page_blocks_typed_tests.h"
#import "TDFixtures.h"
#import "../../src/Wire/Message/TGPageBlocks.h"
#import "TDLib.h"
#import <Foundation/Foundation.h>

TGTestOutcome TGPageBlocksTypedTestRichTextEntitiesFollowNesting(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDRichText *node = [TDRichText objectWithJSON:TDFixtureJSON(@"richTexts", @{
		@"texts" : @[
			TDFixtureJSON(@"richTextPlain", @{ @"text" : @"see "}),
			TDFixtureJSON(@"richTextBold", @{
				@"text" : TDFixtureJSON(@"richTextUrl", @{
					@"url" : @"https://example.com",
					@"text" : TDFixtureJSON(@"richTextPlain", @{ @"text" : @"link"}),
				}),
			}),
		],
	})];
	NSArray<TDTextEntity *> *entities = nil;
	NSString *text = TGPageRichText(node, &entities);

	TGTestExpectTrue(&outcome, [text isEqualToString:@"see link"],
			"rich text must concatenate its children in order");
	TGTestExpectEqualInteger(&outcome, entities.count, 2,
			"a bold node around a link must produce one bold and one link entity");
	TGTestExpectTrue(&outcome, [entities[0].type.typeName isEqualToString:@"textEntityTypeTextUrl"],
			"the inner link must be appended before its enclosing bold");
	TGTestExpectEqualInteger(&outcome, entities[0].offset, 4,
			"the link entity must start where its text starts");
	TGTestExpectEqualInteger(&outcome, entities[0].length, 4,
			"the link entity must cover exactly the link text");
	TGTestExpectTrue(&outcome, [((TDTextEntityTypeTextUrl *)entities[0].type).url isEqualToString:@"https://example.com"],
			"the link entity must carry the url");
	TGTestExpectTrue(&outcome, [entities[1].type.typeName isEqualToString:@"textEntityTypeBold"],
			"the enclosing bold must be the second entity");
	TGTestExpectEqualInteger(&outcome, entities[1].offset, 4,
			"the bold entity must start at the bold text");
	TGTestExpectEqualInteger(&outcome, entities[1].length, 4,
			"the bold entity must cover the bold text");

	return outcome;
}

TGTestOutcome TGPageBlocksTypedTestAnchorAndEmptyRichTextEntities(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDRichText *anchor = [TDRichText objectWithJSON:TDFixtureJSON(@"richTextAnchorLink", @{
		@"anchor_name" : @"sec1",
		@"url" : @"",
		@"text" : TDFixtureJSON(@"richTextPlain", @{ @"text" : @"jump"}),
	})];
	NSArray<TDTextEntity *> *anchorEntities = nil;
	NSString *anchorText = TGPageRichText(anchor, &anchorEntities);

	TGTestExpectTrue(&outcome, [anchorText isEqualToString:@"jump"],
			"an anchor link must contribute its visible text");
	TGTestExpectEqualInteger(&outcome, anchorEntities.count, 1,
			"an anchor link with visible text must produce exactly one entity");
	TGTestExpectTrue(&outcome,
		[((TDTextEntityTypeTextUrl *)anchorEntities.firstObject.type).url isEqualToString:
			[TGPageAnchorLinkScheme stringByAppendingString:@"sec1"]],
		"an anchor link must address the anchor through the instant view scheme, not its empty url");

	TDRichText *empty = [TDRichText objectWithJSON:TDFixtureJSON(@"richTextPlain", @{ @"text" : @""})];
	NSArray<TDTextEntity *> *emptyEntities = nil;
	TGTestExpectTrue(&outcome, [TGPageRichText(empty, &emptyEntities) length] == 0 && emptyEntities.count == 0,
			"an empty plain node must produce no text and no entities");

	TDRichText *subscript = [TDRichText objectWithJSON:TDFixtureJSON(@"richTextSubscript", @{
		@"text" : TDFixtureJSON(@"richTextPlain", @{ @"text" : @"2"}),
	})];
	NSArray<TDTextEntity *> *subscriptEntities = nil;
	TGTestExpectTrue(&outcome, [TGPageRichText(subscript, &subscriptEntities) isEqualToString:@"2"],
			"a subscript must keep its text");
	TGTestExpectEqualInteger(&outcome, subscriptEntities.count, 0,
			"a subscript has no entity type, so it must not produce an entity");

	return outcome;
}

TGTestOutcome TGPageBlocksTypedTestMentionNameCarriesUserId(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDRichText *node = [TDRichText objectWithJSON:TDFixtureJSON(@"richTextMentionName", @{
		@"user_id" : @42,
		@"text" : TDFixtureJSON(@"richTextPlain", @{ @"text" : @"Ann"}),
	})];
	NSArray<TDTextEntity *> *entities = nil;
	TGPageRichText(node, &entities);

	TGTestExpectEqualInteger(&outcome, entities.count, 1,
			"a mention name with visible text must produce one entity");
	TGTestExpectTrue(&outcome, [entities.firstObject.type.typeName isEqualToString:@"textEntityTypeMentionName"],
			"a mention name must become a mention name entity");
	TGTestExpectEqualLongLong(&outcome, ((TDTextEntityTypeMentionName *)entities.firstObject.type).userId, 42,
			"the mention name entity must keep the user id");

	return outcome;
}

TGTestOutcome TGPageBlocksTypedTestPlainTextJoinsNestedBlocks(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDPageBlock *quote = [TDPageBlock objectWithJSON:TDFixtureJSON(@"pageBlockBlockQuote", @{
		@"blocks" : @[
			TDFixtureJSON(@"pageBlockParagraph", @{ @"text" : TDFixtureJSON(@"richTextPlain", @{ @"text" : @"one"})}),
			TDFixtureJSON(@"pageBlockParagraph", @{ @"text" : TDFixtureJSON(@"richTextPlain", @{ @"text" : @"two"})}),
		],
		@"credit" : TDFixtureJSON(@"richTextPlain", @{ @"text" : @""}),
	})];

	TGTestExpectTrue(&outcome, TGPageBlockText(quote) == nil,
			"a block quote has no text of its own, only nested blocks");
	TGTestExpectTrue(&outcome, [TGPageBlockPlainText(quote) isEqualToString:@"one two"],
			"a block quote's plain text must join its nested paragraphs with single spaces");

	TDPageBlock *title = [TDPageBlock objectWithJSON:TDFixtureJSON(@"pageBlockTitle", @{
		@"title" : TDFixtureJSON(@"richTextPlain", @{ @"text" : @"Headline"}),
	})];
	TGTestExpectTrue(&outcome, [TGPageBlockPlainText(title) isEqualToString:@"Headline"],
			"a title block's plain text must be its own rich text");

	return outcome;
}

TGTestOutcome TGPageBlocksTypedTestPhotoSizeFileIdAndCoverURL(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDPageBlock *photo = [TDPageBlock objectWithJSON:TDFixtureJSON(@"pageBlockPhoto", @{
		@"photo" : TDFixtureJSON(@"photo", @{
			@"sizes" : @[
				TDFixtureJSON(@"photoSize", @{ @"photo" : TDFixtureJSON(@"file", @{ @"id" : @112}), @"width" : @400, @"height" : @300}),
				TDFixtureJSON(@"photoSize", @{ @"photo" : TDFixtureJSON(@"file", @{ @"id" : @555}), @"width" : @800, @"height" : @600}),
			],
		}),
		@"caption" : TDFixtureJSON(@"pageBlockCaption", @{
			@"text" : TDFixtureJSON(@"richTextPlain", @{ @"text" : @"Lead"}),
			@"credit" : TDFixtureJSON(@"richTextPlain", @{ @"text" : @""}),
		}),
		@"url" : @"https://example.com/photo",
		@"has_spoiler" : @NO,
	})];
	NSInteger width = 0, height = 0;
	TGPageMediaSize(photo, &width, &height);

	TGTestExpectEqualLongLong(&outcome, [TGPageMediaFileId(photo) longLongValue], 555,
			"a photo must report the file id of its largest size");
	TGTestExpectEqualInteger(&outcome, width, 800,
			"a photo must report the width of its largest size");
	TGTestExpectEqualInteger(&outcome, height, 600,
			"a photo must report the height of its largest size");
	TGTestExpectTrue(&outcome, [TGPageBlockURL(photo) isEqualToString:@"https://example.com/photo"],
			"a photo block must expose its outbound url");
	TGTestExpectTrue(&outcome, [TGPageRichText(TGPageMediaCaptionText(photo), nil) isEqualToString:@"Lead"],
			"a photo block must expose its caption text");

	TDPageBlock *cover = [TDPageBlock objectWithJSON:TDFixtureJSON(@"pageBlockCover", @{
		@"cover" : TDFixtureJSON(@"pageBlockPhoto", @{
			@"photo" : TDFixtureJSON(@"photo", @{ @"sizes" : @[]}),
			@"caption" : TDFixtureJSON(@"pageBlockCaption", @{
				@"text" : TDFixtureJSON(@"richTextPlain", @{ @"text" : @""}),
				@"credit" : TDFixtureJSON(@"richTextPlain", @{ @"text" : @""}),
			}),
			@"url" : @"https://example.com/cover",
			@"has_spoiler" : @NO,
		}),
	})];

	TGTestExpectTrue(&outcome, TGPageBlockMedia(cover) != nil && TGPageBlockMedia(cover).kind == TDPageBlockKindPageBlockPhoto,
			"a cover's media must be its inner block");
	TGTestExpectTrue(&outcome, [TGPageBlockURL(cover) isEqualToString:@"https://example.com/cover"],
			"a cover must expose the url of its inner photo");

	return outcome;
}

TGTestOutcome TGPageBlocksTypedTestLinkAndFormattingKindsMapToEntityTypes(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray<NSDictionary *> *nodes = @[
		TDFixtureJSON(@"richTextEmailAddress", @{ @"email_address" : @"a@b.com",
		  @"text" : TDFixtureJSON(@"richTextPlain", @{ @"text" : @"a@b.com"})}),
		TDFixtureJSON(@"richTextPhoneNumber", @{ @"phone_number" : @"+123456789",
		  @"text" : TDFixtureJSON(@"richTextPlain", @{ @"text" : @"+123456789"})}),
		TDFixtureJSON(@"richTextMention", @{ @"username" : @"durov",
		  @"text" : TDFixtureJSON(@"richTextPlain", @{ @"text" : @"@durov"})}),
		TDFixtureJSON(@"richTextHashtag", @{ @"hashtag" : @"telegram",
		  @"text" : TDFixtureJSON(@"richTextPlain", @{ @"text" : @"#telegram"})}),
		TDFixtureJSON(@"richTextCashtag", @{ @"cashtag" : @"BTC",
		  @"text" : TDFixtureJSON(@"richTextPlain", @{ @"text" : @"$BTC"})}),
		TDFixtureJSON(@"richTextBankCardNumber", @{ @"bank_card_number" : @"4111111111111111",
		  @"text" : TDFixtureJSON(@"richTextPlain", @{ @"text" : @"4111 1111 1111 1111"})}),
		TDFixtureJSON(@"richTextFixed", @{ @"text" : TDFixtureJSON(@"richTextPlain", @{ @"text" : @"code"})}),
		TDFixtureJSON(@"richTextStrikethrough", @{ @"text" : TDFixtureJSON(@"richTextPlain", @{ @"text" : @"s"})}),
		TDFixtureJSON(@"richTextSpoiler", @{ @"text" : TDFixtureJSON(@"richTextPlain", @{ @"text" : @"hidden"})}),
		TDFixtureJSON(@"richTextUnderline", @{ @"text" : TDFixtureJSON(@"richTextPlain", @{ @"text" : @"u"})}),
		TDFixtureJSON(@"richTextItalic", @{ @"text" : TDFixtureJSON(@"richTextPlain", @{ @"text" : @"i"})}),
	];
	NSArray<NSString *> *types = @[
		@"textEntityTypeEmailAddress",
		@"textEntityTypePhoneNumber",
		@"textEntityTypeMention",
		@"textEntityTypeHashtag",
		@"textEntityTypeCashtag",
		@"textEntityTypeBankCardNumber",
		@"textEntityTypeCode",
		@"textEntityTypeStrikethrough",
		@"textEntityTypeSpoiler",
		@"textEntityTypeUnderline",
		@"textEntityTypeItalic",
	];
	TGTestExpectEqualInteger(&outcome, nodes.count, types.count, "every kind under test must have an expected entity type");
	for (NSUInteger i = 0; i < nodes.count; i++) {
		TDRichText *node = [TDRichText objectWithJSON:nodes[i]];
		NSArray<TDTextEntity *> *entities = nil;
		TGPageRichText(node, &entities);
		TGTestExpectEqualInteger(&outcome, entities.count, 1, "a single rich text node must produce exactly one entity");
		TGTestExpectTrue(&outcome, [entities.firstObject.type.typeName isEqualToString:types[i]],
				"a rich text kind must map to its text entity type");
	}

	return outcome;
}

TGTestOutcome TGPageBlocksTypedTestNilNodesHaveNoText(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray<TDTextEntity *> *entities = nil;
	NSString *text = TGPageRichText(nil, &entities);
	TGTestExpectTrue(&outcome, text.length == 0, "a nil rich text node must produce no text");
	TGTestExpectEqualInteger(&outcome, entities.count, 0, "a nil rich text node must produce no entities");
	TGTestExpectTrue(&outcome, TGPageBlockPlainText(nil).length == 0, "a nil page block must have no plain text");

	return outcome;
}
