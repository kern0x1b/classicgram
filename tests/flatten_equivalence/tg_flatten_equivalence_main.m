#import <Foundation/Foundation.h>
#import <string.h>
#import "TGFlattenMessage.h"
#import "TGFlattenMessageContent.h"
#import "TGFlattenMessages.h"
#import "TGFlattenFiles.h"
#import "TGFlattenForums.h"
#import "TGFlattenDirectMessages.h"
#import "TGFlattenSavedMessages.h"
#import "TGFlattenSearch.h"
#import "TGServiceSharedLine.h"
#import "TGMediaPreviewName.h"
#import "TGDisappearingMedia.h"
#import "TGChatListOutgoingState.h"
#import "TGFlattenGroups.h"
#import "TGFlattenReactions.h"
#import "TGFlattenStory.h"
#import "../support/tg_flatten_message_fixture.h"

static void TGEquivAppend(NSMutableString *out, id value);

static void TGEquivAppendString(NSMutableString *out, NSString *value) {
	NSData *units = [value dataUsingEncoding:NSUTF16LittleEndianStringEncoding];
	if (!units) {
		[out appendString:@"bad"];
		return;
	}
	[out appendString:@"s"];
	const unsigned char *bytes = units.bytes;
	for (NSUInteger index = 0; index < units.length; index++)
		[out appendFormat:@"%02x", bytes[index]];
}

static void TGEquivAppend(NSMutableString *out, id value) {
	if (!value) {
		[out appendString:@"nil"];
		return;
	}
	if (value == [NSNull null]) {
		[out appendString:@"null"];
		return;
	}
	if ([value isKindOfClass:NSString.class]) {
		TGEquivAppendString(out, value);
		return;
	}
	if ([value isKindOfClass:NSNumber.class]) {
		NSNumber *number = value;
		const char *type = number.objCType;
		if (strcmp(type, @encode(BOOL)) == 0 || strcmp(type, "c") == 0)
			[out appendFormat:@"b%d", number.boolValue ? 1 : 0];
		else if (strcmp(type, @encode(double)) == 0 || strcmp(type, @encode(float)) == 0)
			[out appendFormat:@"d%.17g", number.doubleValue];
		else
			[out appendFormat:@"i%lld:%s", number.longLongValue, type];
		return;
	}
	if ([value isKindOfClass:NSData.class]) {
		NSData *data = value;
		const unsigned char *bytes = data.bytes;
		[out appendString:@"D"];
		for (NSUInteger index = 0; index < data.length; index++)
			[out appendFormat:@"%02x", bytes[index]];
		return;
	}
	if ([value isKindOfClass:NSArray.class]) {
		[out appendString:@"["];
		for (id item in (NSArray *)value) {
			TGEquivAppend(out, item);
			[out appendString:@","];
		}
		[out appendString:@"]"];
		return;
	}
	if ([value isKindOfClass:NSDictionary.class]) {
		NSDictionary *dictionary = value;
		[out appendString:@"{"];
		for (NSString *key in [dictionary.allKeys sortedArrayUsingSelector:@selector(compare:)]) {
			TGEquivAppendString(out, key);
			[out appendString:@"="];
			TGEquivAppend(out, dictionary[key]);
			[out appendString:@","];
		}
		[out appendString:@"}"];
		return;
	}
	[out appendFormat:@"?%@", NSStringFromClass([value class])];
}

static NSArray *TGEquivArray(id value) {
	return [value isKindOfClass:NSArray.class] ? value : @[];
}

static NSString *TGEquivProbe(NSInteger probe, NSDictionary *m, TGFlattenContext *context) {
	NSDictionary *content = [m[@"content"] isKindOfClass:NSDictionary.class] ? m[@"content"] : nil;
	NSString *ctype = [content[@"@type"] isKindOfClass:NSString.class] ? content[@"@type"] : nil;
	NSMutableString *out = [NSMutableString string];
	@try {
		switch (probe) {
		case 0:
			TGEquivAppend(out, TGFlattenMessage(m, context));
			break;
		case 1:
			TGEquivAppend(out, TGMessagePreview(m, context));
			break;
		case 2:
			TGEquivAppend(out, TGMessageContentKindLabel(m[@"content"]));
			break;
		case 3:
			TGEquivAppend(out, TGMessageKindLabel(ctype));
			break;
		case 4:
			TGEquivAppend(out, TGPinnedDescriptorForContentKind(ctype));
			break;
		case 5:
			TGEquivAppend(out, TGServiceSharedLine(m[@"content"], ctype, @"Bot"));
			break;
		case 6:
			TGEquivAppend(out, TGDisappearingMediaLabel(ctype));
			break;
		case 7:
			TGEquivAppend(out, TGMediaPreviewName(m[@"content"]));
			break;
		case 8:
			TGEquivAppend(out, @(TGMediaContentDisappears(m[@"content"])));
			break;
		case 9:
			TGEquivAppend(out, @(TGMessageDisappears(m)));
			break;
		case 10:
			TGEquivAppend(out, @(TGMessageIsScheduled(m)));
			break;
		case 11:
			TGEquivAppend(out, TGMCMediaInfo(m));
			break;
		case 12:
			TGEquivAppend(out, TGMsgBrief(m));
			break;
		case 13:
			TGEquivAppend(out, TGQuickReplyContentLabel(ctype));
			break;
		case 14:
			TGEquivAppend(out, TGFileOfMessageContent(m[@"content"], 0));
			break;
		case 15:
			TGEquivAppend(out, TGFileOfMessageContent(m[@"content"], 2));
			break;
		case 16:
			TGEquivAppend(out, TGForumsMessagePreview(m));
			break;
		case 17:
			TGEquivAppend(out, TGDMPreview(m));
			break;
		case 18:
			TGEquivAppend(out, TGSavedPreview(m));
			break;
		case 19:
			TGEquivAppend(out, TGSearchTextForContent(m[@"content"]));
			break;
		case 20:
			TGEquivAppend(out, TGSearchPhotoIdForContent(m[@"content"]));
			break;
		case 21:
			TGEquivAppend(out, TGChatListOutgoingState(m, YES));
			break;
		case 22:
			TGEquivAppend(out, TGDMFlattenTopic(m));
			break;
		case 23:
			TGEquivAppend(out, TGForumsFlattenTopic(m, 2001));
			break;
		case 24:
			TGEquivAppend(out, @(TGForumsTopicIdForNotification(m)));
			break;
		case 25:
			TGEquivAppend(out, TGFlattenMemberIdentity(m));
			break;
		case 26:
			TGEquivAppend(out, TGStatusName(m[@"@type"]));
			break;
		case 27:
			TGEquivAppend(out, TGFlattenMemberRestriction(m));
			break;
		case 28:
			TGEquivAppend(out, TGSendFailureMessage(m, NO));
			break;
		case 29:
			TGEquivAppend(out, TGCustomEmojiRunsFromEntities(TGEquivArray(m[@"entities"]), @"text"));
			break;
		case 30:
			TGEquivAppend(out, TGMentionNameRunsFromEntities(TGEquivArray(m[@"entities"]), @"text"));
			break;
		case 31:
			TGEquivAppend(out, TGReactionUnavailability(m));
			break;
		case 32:
			TGEquivAppend(out, @(TGReactionSenderId(m)));
			break;
		case 33:
			TGEquivAppend(out, TGStoryPrivacyName(m));
			break;
		case 34:
			TGEquivAppend(out, TGStoryLimitReason(m[@"@type"]));
			break;
		case 35:
			TGEquivAppend(out, @(TGStorySenderId(m)));
			break;
		case 36:
			TGEquivAppend(out, TGStoryFlattened(m));
			break;
		case 37:
			TGEquivAppend(out, TGStoriesFlattened(@[m]));
			break;
		case 38:
			TGEquivAppend(out, TGStoryAreaFlattened(m));
			break;
		case 39:
			TGEquivAppend(out, TGServiceCallTitle(m, NO));
			break;
		case 40:
			TGEquivAppend(out, TGFlattenPollFields(m, m));
			break;
		}
	} @catch (NSException *exception) {
		[out appendFormat:@"!%@", exception.name];
	}
	return out;
}

static const NSInteger TGEquivProbeCount = 41;

int main(int argc, const char *argv[]) {
	@autoreleasepool {
		if (argc != 3) {
			fprintf(stderr, "usage: equivalence <inputs.json> <output.txt>\n");
			return 2;
		}
		NSError *error = nil;
		NSData *raw = [NSData dataWithContentsOfFile:[NSString stringWithUTF8String:argv[1]]];
		NSArray *inputs = [NSJSONSerialization JSONObjectWithData:raw
			options:NSJSONReadingMutableContainers error:&error];
		if (![inputs isKindOfClass:NSArray.class]) {
			fprintf(stderr, "equivalence: cannot read %s: %s\n", argv[1],
				error.localizedDescription.UTF8String ?: "not an array");
			return 2;
		}
		TGFlattenContext *context = TGFlattenMessageFixtureContext();
		NSMutableString *out = [NSMutableString string];
		NSInteger index = 0;
		for (id item in inputs) {
			[out appendFormat:@"%ld", (long)index];
			for (NSInteger probe = 0; probe < TGEquivProbeCount; probe++) {
				[out appendString:@"\t"];
				NSDictionary *message = [item isKindOfClass:NSDictionary.class] ? item : @{};
				[out appendString:TGEquivProbe(probe, message, context)];
			}
			[out appendString:@"\n"];
			index++;
		}
		if (![out writeToFile:[NSString stringWithUTF8String:argv[2]] atomically:NO
				encoding:NSUTF8StringEncoding error:&error]) {
			fprintf(stderr, "equivalence: cannot write %s\n", argv[2]);
			return 2;
		}
		printf("equivalence: %ld inputs, %ld probes each\n", (long)inputs.count, (long)TGEquivProbeCount);
	}
	return 0;
}
