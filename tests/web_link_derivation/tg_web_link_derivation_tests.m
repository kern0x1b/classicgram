#import "tg_web_link_derivation_tests.h"
#import "../../src/TDLibClient/TGWebLinkDerivation.h"
#import "../../src/TDLibClient/TGWebPageDerivation.h"
#import "TDInternalLinkType.h"
#import "TDLoginUrlInfo.h"
#import "TDOauthLinkInfo.h"
#import "TDTMeUrl.h"
#import "TDLinkPreview.h"
#import "TDPageBlock.h"
#import "TDWebPageInstantView.h"

TGTestOutcome TGWebLinkDerivationTestInternalLinkKinds(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDInternalLinkType *publicChat = [TDInternalLinkType objectWithJSON:@{
		@"@type" : @"internalLinkTypePublicChat",
		@"chat_username" : @"durov",
		@"draft_text" : @"hi",
		@"open_profile" : @NO,
	}];
	NSDictionary *info = TGWebLinkInternalInfo(publicChat, @"https://t.me/durov");
	TGTestExpectTrue(&outcome, [info[@"kind"] isEqualToString:@"publicChat"],
			"a public chat link reads as the publicChat kind");
	TGTestExpectTrue(&outcome, [info[@"username"] isEqualToString:@"durov"],
			"a public chat link carries its username");
	TGTestExpectTrue(&outcome, [info[@"draftText"] isEqualToString:@"hi"],
			"a public chat link carries its draft text");
	TGTestExpectTrue(&outcome, [info[@"supported"] boolValue],
			"a public chat link is supported by the client");
	TGTestExpectTrue(&outcome, [info[@"link"] isEqualToString:@"https://t.me/durov"],
			"the original link is kept on the info");

	TDInternalLinkType *webApp = [TDInternalLinkType objectWithJSON:@{
		@"@type" : @"internalLinkTypeWebApp",
		@"bot_username" : @"bot",
		@"web_app_short_name" : @"app",
	}];
	NSDictionary *appInfo = TGWebLinkInternalInfo(webApp, @"https://t.me/bot/app");
	TGTestExpectTrue(&outcome, ![appInfo[@"supported"] boolValue],
			"a web app link is reported as unsupported by the client");
	TGTestExpectTrue(&outcome, [appInfo[@"webAppShortName"] isEqualToString:@"app"],
			"a web app link carries its short name");

	TGTestExpectTrue(&outcome, TGWebLinkInternalInfo(nil, @"https://t.me") == nil,
			"a missing link type yields no info, so the caller reports an error");
	return outcome;
}

TGTestOutcome TGWebLinkDerivationTestLoginUrlInfo(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDLoginUrlInfo *open = [TDLoginUrlInfo objectWithJSON:@{
		@"@type" : @"loginUrlInfoOpen",
		@"url" : @"https://open.example",
		@"skip_confirmation" : @YES,
	}];
	NSDictionary *openInfo = TGWebLinkLoginUrlInfo(open);
	TGTestExpectTrue(&outcome, [openInfo[@"url"] isEqualToString:@"https://open.example"],
			"an open login url carries its url");
	TGTestExpectTrue(&outcome, ![openInfo[@"needsConfirmation"] boolValue],
			"a skipped confirmation needs no confirmation");

	TDLoginUrlInfo *confirm = [TDLoginUrlInfo objectWithJSON:@{
		@"@type" : @"loginUrlInfoRequestConfirmation",
		@"url" : @"https://confirm.example",
		@"domain" : @"example.com",
		@"bot_user_id" : @42,
		@"request_write_access" : @YES,
	}];
	NSDictionary *confirmInfo = TGWebLinkLoginUrlInfo(confirm);
	TGTestExpectTrue(&outcome, [confirmInfo[@"needsConfirmation"] boolValue],
			"a login url that requests confirmation needs confirmation");
	TGTestExpectTrue(&outcome, [confirmInfo[@"domain"] isEqualToString:@"example.com"],
			"a confirmation login url carries its domain");
	TGTestExpectTrue(&outcome, [confirmInfo[@"botUserId"] longLongValue] == 42,
			"a confirmation login url carries its bot user id");
	TGTestExpectTrue(&outcome, [confirmInfo[@"requestWriteAccess"] boolValue],
			"a confirmation login url carries the write access request");

	TGTestExpectTrue(&outcome, TGWebLinkLoginUrlInfo(nil) == nil,
			"a missing login url info yields no info");
	return outcome;
}

TGTestOutcome TGWebLinkDerivationTestOauthInfo(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDOauthLinkInfo *oauth = [TDOauthLinkInfo objectWithJSON:@{
		@"@type" : @"oauthLinkInfo",
		@"user_id" : @7,
		@"domain" : @"example.com",
		@"from_app" : @YES,
		@"match_code_first" : @YES,
		@"match_codes" : @[ @"12", @"", @"34" ],
	}];
	NSDictionary *info = TGWebLinkOauthInfo(oauth);
	TGTestExpectTrue(&outcome, [info[@"userId"] longLongValue] == 7,
			"an oauth request carries the user id");
	TGTestExpectTrue(&outcome, [info[@"domain"] isEqualToString:@"example.com"],
			"an oauth request carries its domain");
	TGTestExpectTrue(&outcome, [info[@"fromApp"] boolValue] && [info[@"matchCodeFirst"] boolValue],
			"an oauth request carries its origin and match code order");
	TGTestExpectTrue(&outcome, [info[@"matchCodes"] count] == 2,
			"empty match codes are dropped, leaving the two real codes");
	TGTestExpectTrue(&outcome, TGWebLinkOauthInfo(nil) == nil,
			"a missing oauth info yields no info");
	return outcome;
}

TGTestOutcome TGWebLinkDerivationTestTMeUrls(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDTMeUrl *user = [TDTMeUrl objectWithJSON:@{
		@"@type" : @"tMeUrl",
		@"url" : @"https://t.me/someone",
		@"type" : @{@"@type" : @"tMeUrlTypeUser", @"user_id" : @5},
	}];
	TDTMeUrl *invite = [TDTMeUrl objectWithJSON:@{
		@"@type" : @"tMeUrl",
		@"url" : @"https://t.me/+invite",
		@"type" : @{
			@"@type" : @"tMeUrlTypeChatInvite",
			@"info" : @{
				@"@type" : @"chatInviteLinkInfo",
				@"chat_id" : @-100,
				@"title" : @"Group",
				@"member_count" : @3,
			},
		},
	}];
	NSArray *urls = TGWebLinkTMeUrls(@[ user, invite ]);
	TGTestExpectTrue(&outcome, urls.count == 2, "every recognised t.me url is kept, in order");
	TGTestExpectTrue(&outcome, [urls[0][@"kind"] isEqualToString:@"user"],
			"a user t.me url reads as the user kind");
	TGTestExpectTrue(&outcome, [urls[0][@"userId"] longLongValue] == 5,
			"a user t.me url carries the user id");
	TGTestExpectTrue(&outcome, [urls[1][@"kind"] isEqualToString:@"chatInvite"],
			"an invite t.me url reads as the chat invite kind");
	TGTestExpectTrue(&outcome, [urls[1][@"title"] isEqualToString:@"Group"],
			"an invite t.me url carries the chat title");
	TGTestExpectTrue(&outcome, [urls[1][@"memberCount"] intValue] == 3,
			"an invite t.me url carries the member count");
	TGTestExpectTrue(&outcome, [urls[1][@"chatId"] longLongValue] == -100,
			"an invite t.me url carries the chat id it resolves to");
	return outcome;
}

TGTestOutcome TGWebLinkDerivationTestLinkPreview(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDLinkPreview *article = [TDLinkPreview objectWithJSON:@{
		@"@type" : @"linkPreview",
		@"url" : @"https://a.example",
		@"display_url" : @"a.example",
		@"site_name" : @"A",
		@"title" : @"Title",
		@"description" : @{@"@type" : @"formattedText", @"text" : @"desc", @"entities" : @[]},
		@"type" : @{
			@"@type" : @"linkPreviewTypeArticle",
			@"photo" : @{
				@"@type" : @"photo",
				@"sizes" : @[ @{
					@"@type" : @"photoSize",
					@"type" : @"m",
					@"photo" : @{@"@type" : @"file", @"id" : @11},
					@"width" : @10,
					@"height" : @10,
				} ],
			},
		},
		@"instant_view_version" : @2,
	}];
	NSDictionary *info = TGWebLinkPreview(article);
	TGTestExpectTrue(&outcome, [info[@"kind"] isEqualToString:@"article"],
			"an article preview reads as the article kind");
	TGTestExpectTrue(&outcome, [info[@"description"] isEqualToString:@"desc"],
			"a preview carries its description text");
	TGTestExpectTrue(&outcome, [info[@"photoFileId"] longLongValue] == 11,
			"a preview photo is taken from its photo size");
	TGTestExpectTrue(&outcome, [info[@"mediaKind"] isEqualToString:@"photo"],
			"an article with a photo has photo media");
	TGTestExpectTrue(&outcome, [info[@"hasInstantView"] boolValue],
			"a preview with an instant view version has an instant view");

	TDLinkPreview *video = [TDLinkPreview objectWithJSON:@{
		@"@type" : @"linkPreview",
		@"url" : @"https://v.example",
		@"type" : @{
			@"@type" : @"linkPreviewTypeExternalVideo",
			@"url" : @"https://v.example/clip.mp4",
			@"mime_type" : @"video/mp4",
			@"width" : @320,
			@"height" : @240,
			@"duration" : @5,
		},
	}];
	NSDictionary *videoInfo = TGWebLinkPreview(video);
	TGTestExpectTrue(&outcome, [videoInfo[@"mediaKind"] isEqualToString:@"external"],
			"an external video preview has external media");
	TGTestExpectTrue(&outcome, [videoInfo[@"externalUrl"] isEqualToString:@"https://v.example/clip.mp4"],
			"an external video preview carries the media url");
	TGTestExpectTrue(&outcome, [videoInfo[@"width"] intValue] == 320,
			"an external video preview carries its width");
	TGTestExpectTrue(&outcome, TGWebLinkPreview(nil) == nil,
			"a missing preview yields no info");
	return outcome;
}

TGTestOutcome TGWebLinkDerivationTestPageBlocks(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDPageBlock *paragraph = [TDPageBlock objectWithJSON:@{
		@"@type" : @"pageBlockParagraph",
		@"text" : @{
			@"@type" : @"richTexts",
			@"texts" : @[
				@{@"@type" : @"richTextPlain", @"text" : @"Hello "},
				@{
					@"@type" : @"richTextBold",
					@"text" : @{@"@type" : @"richTextPlain", @"text" : @"world"},
				},
			],
		},
	}];
	NSArray *blocks = TGWebPageBlocks(@[ paragraph ]);
	TGTestExpectTrue(&outcome, blocks.count == 1, "a paragraph block becomes one block");
	TGTestExpectTrue(&outcome, [blocks[0][@"kind"] isEqualToString:@"paragraph"],
			"a paragraph block reads as the paragraph kind");
	TGTestExpectTrue(&outcome, [blocks[0][@"text"] isEqualToString:@"Hello world"],
			"rich text nodes concatenate into the block text");
	NSArray *runs = blocks[0][@"runs"];
	TGTestExpectTrue(&outcome, runs.count == 1, "a bold node adds one run");
	TGTestExpectTrue(&outcome, [runs[0][@"kind"] isEqualToString:@"bold"],
			"the run takes its kind from the rich text node");
	TGTestExpectTrue(&outcome, [runs[0][@"offset"] integerValue] == 6 && [runs[0][@"length"] integerValue] == 5,
			"the run covers the bold text only");
	TGTestExpectTrue(&outcome, ![runs[0][@"tappable"] boolValue],
			"a bold run is not tappable");

	TDPageBlock *photo = [TDPageBlock objectWithJSON:@{
		@"@type" : @"pageBlockPhoto",
		@"photo" : @{
			@"@type" : @"photo",
			@"sizes" : @[
				@{
					@"@type" : @"photoSize",
					@"type" : @"s",
					@"photo" : @{@"@type" : @"file", @"id" : @21},
					@"width" : @10,
					@"height" : @10,
				},
				@{
					@"@type" : @"photoSize",
					@"type" : @"x",
					@"photo" : @{@"@type" : @"file", @"id" : @22},
					@"width" : @100,
					@"height" : @100,
				},
			],
		},
		@"caption" : @{
			@"@type" : @"pageBlockCaption",
			@"text" : @{@"@type" : @"richTextPlain", @"text" : @"cap"},
		},
	}];
	NSDictionary *photoBlock = TGWebPageBlocks(@[ photo ]).firstObject;
	TGTestExpectTrue(&outcome, [photoBlock[@"kind"] isEqualToString:@"photo"],
			"a photo block reads as the photo kind");
	TGTestExpectTrue(&outcome, [photoBlock[@"photoFileId"] longLongValue] == 22,
			"a photo block takes the largest size");
	TGTestExpectTrue(&outcome, [photoBlock[@"width"] intValue] == 100,
			"a photo block carries the size of the chosen photo");
	TGTestExpectTrue(&outcome, [photoBlock[@"captionText"] isEqualToString:@"cap"],
			"a photo block carries its caption text");

	TDPageBlock *list = [TDPageBlock objectWithJSON:@{
		@"@type" : @"pageBlockList",
		@"items" : @[ @{
			@"@type" : @"pageBlockListItem",
			@"label" : @"1",
			@"blocks" : @[ @{
				@"@type" : @"pageBlockParagraph",
				@"text" : @{@"@type" : @"richTextPlain", @"text" : @"one"},
			} ],
		} ],
	}];
	NSDictionary *listBlock = TGWebPageBlocks(@[ list ]).firstObject;
	NSArray *items = listBlock[@"items"];
	TGTestExpectTrue(&outcome, items.count == 1 && [items[0][@"label"] isEqualToString:@"1"],
			"a list block keeps each item with its label");
	TGTestExpectTrue(&outcome, [items[0][@"blocks"] count] == 1,
			"a list item keeps its nested blocks");
	return outcome;
}

TGTestOutcome TGWebLinkDerivationTestInstantView(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDWebPageInstantView *view = [TDWebPageInstantView objectWithJSON:@{
		@"@type" : @"webPageInstantView",
		@"blocks" : @[ @{
			@"@type" : @"pageBlockParagraph",
			@"text" : @{@"@type" : @"richTextPlain", @"text" : @"body"},
		} ],
		@"view_count" : @7,
		@"version" : @2,
		@"is_rtl" : @NO,
		@"is_full" : @YES,
	}];
	NSDictionary *info = TGWebPageInstantView(view);
	TGTestExpectTrue(&outcome, [info[@"blocks"] count] == 1,
			"an instant view keeps its blocks");
	TGTestExpectTrue(&outcome, [info[@"viewCount"] intValue] == 7,
			"an instant view carries its view count");
	TGTestExpectTrue(&outcome, [info[@"version"] intValue] == 2,
			"an instant view carries its version");
	TGTestExpectTrue(&outcome, [info[@"isFull"] boolValue] && ![info[@"isRtl"] boolValue],
			"an instant view carries its completeness and direction");
	TGTestExpectTrue(&outcome, TGWebPageInstantView(nil) == nil,
			"a missing instant view yields no info");
	return outcome;
}
