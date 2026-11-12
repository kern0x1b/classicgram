#import "tg_web_link_derivation_tests.h"
#import "TDFixtures.h"
#import "../../src/TDLibClient/TGWebLinkDerivation.h"
#import "../../src/Wire/Message/TGPageBlocks.h"
#import "../../src/Wire/Message/TGLinkPreviewPresentation.h"
#import "TDInternalLinkType.h"
#import "TDLoginUrlInfo.h"
#import "TDOauthLinkInfo.h"
#import "TDLinkPreview.h"
#import "TDPageBlock.h"
#import "TDWebPageInstantView.h"
#import "TDLib.h"

TGTestOutcome TGWebLinkDerivationTestInternalLinkKinds(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDInternalLinkType *publicChat = [TDInternalLinkType objectWithJSON:TDFixtureJSON(@"internalLinkTypePublicChat", @{
		@"chat_username" : @"durov",
		@"draft_text" : @"hi",
		@"open_profile" : @NO,
	})];
	TGTestExpectTrue(&outcome, [((TDInternalLinkTypePublicChat *)publicChat).chatUsername isEqualToString:@"durov"],
		"a public chat link carries its username");
	TGTestExpectTrue(&outcome, [((TDInternalLinkTypePublicChat *)publicChat).draftText isEqualToString:@"hi"],
		"a public chat link carries its draft text");
	TGTestExpectTrue(&outcome, TGWebLinkTypeSupported(publicChat),
		"a public chat link is supported by the client");

	TDInternalLinkType *webApp = [TDInternalLinkType objectWithJSON:TDFixtureJSON(@"internalLinkTypeWebApp", @{
		@"bot_username" : @"bot",
		@"web_app_short_name" : @"app",
	})];
	TGTestExpectTrue(&outcome, !TGWebLinkTypeSupported(webApp),
		"a web app link is reported as unsupported by the client");
	TGTestExpectTrue(&outcome, [((TDInternalLinkTypeWebApp *)webApp).webAppShortName isEqualToString:@"app"],
		"a web app link carries its short name");
	return outcome;
}

TGTestOutcome TGWebLinkDerivationTestLinkPreview(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDLinkPreview *article = [TDLinkPreview objectWithJSON:TDFixtureJSON(@"linkPreview", @{
		@"url" : @"https://a.example",
		@"display_url" : @"a.example",
		@"site_name" : @"A",
		@"title" : @"Title",
		@"description" : TDFixtureJSON(@"formattedText", @{ @"text" : @"desc", @"entities" : @[]}),
		@"type" : TDFixtureJSON(@"linkPreviewTypeArticle", @{
			@"photo" : TDFixtureJSON(@"photo", @{
				@"sizes" : @[ TDFixtureJSON(@"photoSize", @{
					@"type" : @"m",
					@"photo" : TDFixtureJSON(@"file", @{ @"id" : @11}),
					@"width" : @10,
					@"height" : @10,
				}) ],
			}),
		}),
		@"instant_view_version" : @2,
	})];
	TGLinkPreviewPresentation *info = [TGLinkPreviewPresentation presentationWithLinkPreview:article];
	TGTestExpectTrue(&outcome, [info.url isEqualToString:@"https://a.example"],
			"a preview carries its url");
	TGTestExpectTrue(&outcome, [info.title isEqualToString:@"Title"],
			"a preview carries its title");
	TGTestExpectTrue(&outcome, [info.bodyText isEqualToString:@"desc"],
			"a preview carries its description text");
	TGTestExpectTrue(&outcome, [info.photoFileId longLongValue] == 11,
			"a preview photo is taken from its photo size");
	TGTestExpectTrue(&outcome, info.hasInstantView,
			"a preview with an instant view version has an instant view");

	TDLinkPreview *video = [TDLinkPreview objectWithJSON:TDFixtureJSON(@"linkPreview", @{
		@"url" : @"https://v.example",
		@"type" : TDFixtureJSON(@"linkPreviewTypeExternalVideo", @{
			@"url" : @"https://v.example/clip.mp4",
			@"mime_type" : @"video/mp4",
			@"width" : @320,
			@"height" : @240,
			@"duration" : @5,
		}),
	})];
	TGLinkPreviewPresentation *videoInfo = [TGLinkPreviewPresentation presentationWithLinkPreview:video];
	TGTestExpectTrue(&outcome, [videoInfo.url isEqualToString:@"https://v.example"],
			"an external video preview carries its url");
	TGTestExpectTrue(&outcome, videoInfo.photoFileId == nil,
			"an external video preview without a thumbnail has no photo");
	TGTestExpectTrue(&outcome, [TGLinkPreviewPresentation presentationWithLinkPreview:nil] == nil,
			"a missing preview yields no presentation");

	TDLinkPreview *covered = [TDLinkPreview objectWithJSON:TDFixtureJSON(@"linkPreview", @{
		@"url" : @"https://c.example",
		@"type" : TDFixtureJSON(@"linkPreviewTypeVideo", @{
			@"video" : TDFixtureJSON(@"video", @{
				@"thumbnail" : TDFixtureJSON(@"thumbnail", @{ @"file" : TDFixtureJSON(@"file", @{ @"id" : @22})}),
			}),
			@"cover" : TDFixtureJSON(@"photo", @{
				@"sizes" : @[ TDFixtureJSON(@"photoSize", @{
					@"photo" : TDFixtureJSON(@"file", @{ @"id" : @33}),
					@"width" : @10,
					@"height" : @10,
				}) ],
			}),
		}),
	})];
	TGTestExpectTrue(&outcome, [[TGLinkPreviewPresentation presentationWithLinkPreview:covered].photoFileId longLongValue] == 33,
			"a video preview takes its cover as the photo");

	TDLinkPreview *thumbnailed = [TDLinkPreview objectWithJSON:TDFixtureJSON(@"linkPreview", @{
		@"url" : @"https://c.example",
		@"type" : TDFixtureJSON(@"linkPreviewTypeVideo", @{
			@"video" : TDFixtureJSON(@"video", @{
				@"thumbnail" : TDFixtureJSON(@"thumbnail", @{ @"file" : TDFixtureJSON(@"file", @{ @"id" : @22})}),
			}),
			@"cover" : TDFixtureJSON(@"photo", @{ @"sizes" : @[] }),
		}),
	})];
	TGTestExpectTrue(&outcome, [[TGLinkPreviewPresentation presentationWithLinkPreview:thumbnailed].photoFileId longLongValue] == 22,
			"a video preview without a cover takes its video thumbnail");

	TDLinkPreview *animated = [TDLinkPreview objectWithJSON:TDFixtureJSON(@"linkPreview", @{
		@"url" : @"https://g.example",
		@"type" : TDFixtureJSON(@"linkPreviewTypeAnimation", @{
			@"animation" : TDFixtureJSON(@"animation", @{
				@"thumbnail" : TDFixtureJSON(@"thumbnail", @{ @"file" : TDFixtureJSON(@"file", @{ @"id" : @44})}),
			}),
		}),
	})];
	TGTestExpectTrue(&outcome, [[TGLinkPreviewPresentation presentationWithLinkPreview:animated].photoFileId longLongValue] == 44,
			"an animation preview takes its thumbnail as the photo");
	return outcome;
}

TGTestOutcome TGWebLinkDerivationTestPageBlocks(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDPageBlock *paragraph = [TDPageBlock objectWithJSON:TDFixtureJSON(@"pageBlockParagraph", @{
		@"text" : TDFixtureJSON(@"richTexts", @{
			@"texts" : @[
				TDFixtureJSON(@"richTextPlain", @{ @"text" : @"Hello "}),
				TDFixtureJSON(@"richTextBold", @{
					@"text" : TDFixtureJSON(@"richTextPlain", @{ @"text" : @"world"}),
				}),
			],
		}),
	})];
	NSArray<TDTextEntity *> *entities = nil;
	NSString *text = TGPageRichText(TGPageBlockText(paragraph), &entities);
	TGTestExpectTrue(&outcome, [text isEqualToString:@"Hello world"],
			"rich text nodes concatenate into the block text");
	TGTestExpectTrue(&outcome, entities.count == 1, "a bold node adds one entity");
	TGTestExpectTrue(&outcome, [entities[0].type.typeName isEqualToString:@"textEntityTypeBold"],
			"the entity takes its type from the rich text node");
	TGTestExpectTrue(&outcome, entities[0].offset == 6 && entities[0].length == 5,
			"the entity covers the bold text only");

	TDPageBlock *photo = [TDPageBlock objectWithJSON:TDFixtureJSON(@"pageBlockPhoto", @{
		@"photo" : TDFixtureJSON(@"photo", @{
			@"sizes" : @[
				TDFixtureJSON(@"photoSize", @{
					@"type" : @"s",
					@"photo" : TDFixtureJSON(@"file", @{ @"id" : @21}),
					@"width" : @10,
					@"height" : @10,
				}),
				TDFixtureJSON(@"photoSize", @{
					@"type" : @"x",
					@"photo" : TDFixtureJSON(@"file", @{ @"id" : @22}),
					@"width" : @100,
					@"height" : @100,
				}),
			],
		}),
		@"caption" : TDFixtureJSON(@"pageBlockCaption", @{
			@"text" : TDFixtureJSON(@"richTextPlain", @{ @"text" : @"cap"}),
			@"credit" : TDFixtureJSON(@"richTextPlain", @{ @"text" : @""}),
		}),
	})];
	NSInteger width = 0, height = 0;
	TGPageMediaSize(photo, &width, &height);
	TGTestExpectTrue(&outcome, [TGPageMediaFileId(photo) longLongValue] == 22,
			"a photo block takes the largest size");
	TGTestExpectTrue(&outcome, width == 100,
			"a photo block carries the size of the chosen photo");
	TGTestExpectTrue(&outcome, [TGPageRichText(TGPageMediaCaptionText(photo), nil) isEqualToString:@"cap"],
			"a photo block carries its caption text");

	TDPageBlock *list = [TDPageBlock objectWithJSON:TDFixtureJSON(@"pageBlockList", @{
		@"items" : @[ TDFixtureJSON(@"pageBlockListItem", @{
			@"label" : @"1",
			@"blocks" : @[ TDFixtureJSON(@"pageBlockParagraph", @{
				@"text" : TDFixtureJSON(@"richTextPlain", @{ @"text" : @"one"}),
			}) ],
		}) ],
	})];
	NSArray<TDPageBlockListItem *> *items = ((TDPageBlockList *)list).items;
	TGTestExpectTrue(&outcome, items.count == 1 && [items[0].label isEqualToString:@"1"],
			"a list block keeps each item with its label");
	TGTestExpectTrue(&outcome, items[0].blocks.count == 1,
			"a list item keeps its nested blocks");
	return outcome;
}

TGTestOutcome TGWebLinkDerivationTestInstantView(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDWebPageInstantView *view = [TDWebPageInstantView objectWithJSON:TDFixtureJSON(@"webPageInstantView", @{
		@"blocks" : @[ TDFixtureJSON(@"pageBlockParagraph", @{
			@"text" : TDFixtureJSON(@"richTextPlain", @{ @"text" : @"body"}),
		}) ],
		@"view_count" : @7,
		@"version" : @2,
		@"is_rtl" : @NO,
		@"is_full" : @YES,
	})];
	TGTestExpectTrue(&outcome, view.blocks.count == 1,
			"an instant view keeps its blocks");
	TGTestExpectTrue(&outcome, view.viewCount == 7,
			"an instant view carries its view count");
	TGTestExpectTrue(&outcome, view.version == 2,
			"an instant view carries its version");
	TGTestExpectTrue(&outcome, view.isFull && !view.isRtl,
			"an instant view carries its completeness and direction");
	return outcome;
}
