#import <Foundation/Foundation.h>
#import <string.h>
#import "TGFlattenContext.h"
#import "TGServiceLine.h"
#import "TGMessagePreview.h"
#import "TGFlattenMessages.h"
#import "TGFlattenMessageContent.h"
#import "TGFlattenMessages.h"
#import "../../src/Wire/Message/TGMessagePresentation.h"
#import "TGFlattenFiles.h"
#import "TGForumsDerivation.h"
#import "../../src/Wire/Message/TGMessageModel.h"
#import "TDLib.h"
#import "../../src/TDLibClient/TGMessagesDerivation.h"
#import "TGSearchDerivation.h"
#import "TGServiceSharedLine.h"
#import "TGMediaPreviewName.h"
#import "TGDisappearingMedia.h"
#import "TGChatListOutgoingState.h"
#import "TGGroupsDerivation.h"
#import "TDChatMemberStatus.h"
#import "TGStoryDerivation.h"
#import "../support/tg_flatten_message_fixture.h"

static void TGEquivAppend(NSMutableString *out, id value);

static NSString *TGEquivQuickReplyLabel(NSString *ctype) {
	return ctype.length ? TGQuickReplyContentLabel(TDMessageContentKindForTypeName(ctype)) : @"";
}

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

static NSDictionary *TGEquivWithoutRetiredKeys(NSDictionary *flat) {
	NSMutableDictionary *kept = [flat mutableCopy];
	for (NSString *key in @[ @"typedMessage", @"replyMarkup", @"audioSize", @"invoiceReceiptMessageId", @"entities",
			 @"replyEntities", @"factCheckEntities", @"pollExplanationEntities", @"views", @"commentCount",
			 @"destructTimer", @"destructIn" ])
		[kept removeObjectForKey:key];
	return kept;
}

static NSString *TGEquivProbe(NSInteger probe, NSDictionary *m, TGFlattenContext *context) {
	NSDictionary *content = [m[@"content"] isKindOfClass:NSDictionary.class] ? m[@"content"] : nil;
	NSString *ctype = [content[@"@type"] isKindOfClass:NSString.class] ? content[@"@type"] : nil;
	NSMutableString *out = [NSMutableString string];
	@try {
		switch (probe) {
		case 0:
			TGEquivAppend(out, TGEquivWithoutRetiredKeys(TGFlattenMessage(m, context)));
			break;
		case 1:
			TGEquivAppend(out, TGMessagePreview([TDMessage objectWithJSON:m], context));
			break;
		case 2:
			TGEquivAppend(out, TGMessageContentKindLabel(m[@"content"]));
			break;
		case 3:
			TGEquivAppend(out, TGMessageKindLabel(TDMessageContentKindForTypeName(ctype)));
			break;
		case 4:
			TGEquivAppend(out, TGPinnedDescriptorForContentKind(TDMessageContentKindForTypeName(ctype)));
			break;
		case 5:
			{
				TGMessagePresentation *presented = [TGMessagePresentation presentationOfFlat:TGFlattenMessage(m, context) context:context];
				TGEquivAppend(out, presented.text);
				TGEquivAppend(out, presented.caption);
				TGEquivAppend(out, presented.captionText);
			}
			break;
		case 6:
			TGEquivAppend(out, TGDisappearingMediaLabel(ctype));
			break;
		case 7:
			TGEquivAppend(out, TGMediaPreviewName([TDMessageContent objectWithJSON:m[@"content"]]));
			break;
		case 8:
			TGEquivAppend(out, @(TGMediaContentDisappears(m[@"content"])));
			break;
		case 9:
			TGEquivAppend(out, @(TGMessageDisappearsTyped([TDMessage objectWithJSON:m])));
			break;
		case 11:
			TGEquivAppend(out, @(TGMCHasMediaInfo([TDMessage objectWithJSON:m])));
			break;
		case 12:
			TGEquivAppend(out, TGMsgBrief([TDMessage objectWithJSON:m]));
			break;
		case 13:
			TGEquivAppend(out, TGEquivQuickReplyLabel(ctype));
			break;
		case 14:
			TGEquivAppend(out, TGForumsMessagePreview([TDMessage objectWithJSON:m]));
			break;
		case 16:
			TGEquivAppend(out, TGSavedPreview([TDMessage objectWithJSON:m]));
			break;
		case 17:
			TGEquivAppend(out, TGSearchTextForContent([TDMessageContent objectWithJSON:m[@"content"]]));
			break;
		case 18:
			TGEquivAppend(out, TGSearchPhotoIdForContent([TDMessageContent objectWithJSON:m[@"content"]]));
			break;
		case 19:
			TGEquivAppend(out, TGChatListOutgoingState([TDMessage objectWithJSON:m], YES));
			break;
		case 22:
			TGEquivAppend(out, TGGroupsStatusName([TDChatMemberStatus objectWithJSON:m]));
			break;
		case 23:
			TGEquivAppend(out, TGSendFailureMessage([TDMessageSendingState objectWithJSON:m], NO));
			break;
		case 24:
			TGEquivAppend(out, TGCustomEmojiRunsFromEntities(TGEquivArray(m[@"entities"]), @"text"));
			break;
		case 25:
			TGEquivAppend(out, TGMentionNameRunsFromEntities(TGEquivArray(m[@"entities"]), @"text"));
			break;
		case 26:
			TGEquivAppend(out, TGStoryLimitReason([TDCanPostStoryResult objectWithJSON:m]));
			break;
		}
	} @catch (NSException *exception) {
		[out appendFormat:@"!%@", exception.name];
	}
	return out;
}

static const NSInteger TGEquivProbeCount = 29;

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
