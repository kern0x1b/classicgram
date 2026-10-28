#import "TGClient+ChatState.h"
#import "TGClient+Messages.h"
#import "TGClient+Private.h"
#import "TGClient+MessageContent.h"
#import "TGMessageTopic.h"
#import "TGMessagesDerivation.h"
#import "TGClient+Notifications.h"
#import "TGFlattenMessageContent.h"
#import "TGFlattenMessages.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGStringTruncation.h"
#import "TDLib.h"
#import "TGClient+TypedAnswer.h"

static NSDictionary *TGMCDict(id value) {
	return [value isKindOfClass:[NSDictionary class]] ? value : nil;
}

static NSArray *TGMCArray(id value) {
	return [value isKindOfClass:[NSArray class]] ? value : nil;
}

static NSString *TGMCString(id value) {
	return [value isKindOfClass:[NSString class]] ? value : @"";
}

static NSNumber *TGMCNumber(id value) {
	return [value isKindOfClass:[NSNumber class]] ? value : @0;
}

static NSDictionary *TGMCFormattedText(NSString *text) {
	return @{@"@type" : @"formattedText",
		@"text" : text ?: @"",
		@"entities" : @[]};
}

static TDInputFile *TGMCLocalFile(NSString *path) {
	return [[TDInputFileLocal alloc] initWithPath:path ?: @""];
}

static TDLinkPreviewOptions *TGMCDefaultLinkPreviewOptions(void) {
	return [[TDLinkPreviewOptions alloc] initWithIsDisabled:NO url:@"" forceSmallMedia:NO forceLargeMedia:NO showAboveText:NO];
}

NSDictionary *TGCustomEmojiEntity(NSInteger offset, NSInteger length, long long customEmojiId) {
	return @{
		@"@type" : @"textEntity",
		@"offset" : @((int32_t)offset),
		@"length" : @((int32_t)length),
		@"type" : @{
			@"@type" : @"textEntityTypeCustomEmoji",
			@"custom_emoji_id" : [NSString stringWithFormat:@"%lld", customEmojiId],
		},
	};
}

NSDictionary *TGMentionNameEntity(NSInteger offset, NSInteger length, int64_t userId) {
	return @{
		@"@type" : @"textEntity",
		@"offset" : @((int32_t)offset),
		@"length" : @((int32_t)length),
		@"type" : @{
			@"@type" : @"textEntityTypeMentionName",
			@"user_id" : @(userId),
		},
	};
}

static NSNumber *TGMCFileId(id file) {
	NSDictionary *dict = TGMCDict(file);
	return dict ? TGMCNumber(dict[@"id"]) : @0;
}

static NSNumber *TGMCThumbId(id owner) {
	NSDictionary *dict = TGMCDict(owner);
	NSDictionary *thumbnail = TGMCDict(dict[@"thumbnail"]);
	return TGMCFileId(thumbnail[@"file"]);
}

@implementation TGClient (MessageContent)

static BOOL TGMCChatIsForum(TGClient *client, int64_t chatId) {
	id value = client.chatsById[@(chatId)][@"isForum"];
	return [value isKindOfClass:NSNumber.class] && [value boolValue];
}

- (TDSendMessage *)mc_sendRequestForChat:(int64_t)chatId
								  thread:(int64_t)threadId
					 directMessagesTopic:(int64_t)directMessagesTopicId
							  savedTopic:(int64_t)savedTopicId
								 content:(TDInputMessageContent *)content
								 replyTo:(int64_t)replyToId
								 options:(NSDictionary *)options {
	return [[TDSendMessage alloc] initWithChatId:chatId
										 topicId:TGTopicMessageTopic(threadId, directMessagesTopicId, 0, TGMCChatIsForum(self, chatId))
										 replyTo:TGMessagesReplyTo(replyToId, options[@"quoteText"],
													 TGWireEntitiesFromFlattened(options[@"quoteEntities"]),
													 [options[@"quotePosition"] integerValue])
										 options:TGMsgSendOptions(options)
									 replyMarkup:nil
							 inputMessageContent:content];
}

- (void)mc_send:(TDInputMessageContent *)content
				 toChat:(int64_t)chatId
				 thread:(int64_t)threadId
	directMessagesTopic:(int64_t)directMessagesTopicId
			 savedTopic:(int64_t)savedTopicId
				replyTo:(int64_t)replyToId
				options:(NSDictionary *)options
			 completion:(void (^)(int64_t messageId))completion {
	[self sendFunction:[self mc_sendRequestForChat:chatId
											thread:threadId
							   directMessagesTopic:directMessagesTopicId
										savedTopic:savedTopicId
										   content:content
										   replyTo:replyToId
										   options:options]
		typedCompletion:^(TDMessage *result, TDError *error) {
			if (error)
				NSLog(@"TGClient: send rejected: %d %@", error.code, error.message);
			if (completion)
				completion(error ? 0 : result.identifier);
		}];
}

- (void)mc_parse:(NSString *)text completion:(void (^)(TDFormattedText *formatted))completion {
	if (!text.length) {
		if (completion)
			completion(TGMessagesFormattedText(@"", nil));
		return;
	}
	[self sendFunction:[[TDParseMarkdown alloc] initWithText:TGMessagesFormattedText(text, nil)]
		typedCompletion:^(TDFormattedText *result, TDError *error) {
			if (!completion)
				return;
			if (error || !result.text.length) {
				completion(TGMessagesFormattedText(text, nil));
				return;
			}
			completion(result);
		}];
}

#pragma mark - text entities

- (void)parseMarkdown:(NSString *)text
		   completion:(void (^)(NSString *, NSArray *))completion {
	[self mc_parse:text completion:^(TDFormattedText *formatted) {
		if (completion)
			completion(formatted.text,
				TGMCFlattenEntities(TGMessagesWireEntities(formatted.entities)));
	}];
}

- (void)formattedTextFromMarkdown:(NSString *)text
						completion:(void (^)(NSString *, NSArray *))completion {
	[self mc_parse:text completion:^(TDFormattedText *formatted) {
		if (completion)
			completion(formatted.text,
				TGMessagesWireEntities(formatted.entities));
	}];
}

- (void)entitiesInText:(NSString *)text completion:(void (^)(NSArray *))completion {
	if (!text.length) {
		if (completion)
			completion(@[]);
		return;
	}
	[self request:@{@"@type" : @"getTextEntities", @"text" : text}
		completion:^(NSDictionary *result) {
			if (!completion)
				return;
			completion(TGResultIsError(result) ? @[] : TGMCFlattenEntities(result[@"entities"]));
		}];
}

- (void)sendMarkdown:(NSString *)text
				 toChat:(int64_t)chatId
				 thread:(int64_t)threadId
	directMessagesTopic:(int64_t)directMessagesTopicId
			 savedTopic:(int64_t)savedTopicId
				replyTo:(int64_t)replyToId {
	if (!text.length)
		return;
	__weak TGClient *weakSelf = self;
	[self mc_parse:text completion:^(TDFormattedText *formatted) {
		TGClient *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		TDInputMessageText *content = [[TDInputMessageText alloc] initWithText:formatted
															linkPreviewOptions:nil
																	clearDraft:NO];
		[strongSelf sendFunction:[strongSelf mc_sendRequestForChat:chatId
															thread:threadId
											   directMessagesTopic:directMessagesTopicId
														savedTopic:savedTopicId
														   content:content
														   replyTo:replyToId
														   options:nil]
				 typedCompletion:nil];
	}];
}

static void TGMCSendEditCaptionRequest(TGClient *client, int64_t messageId, int64_t chatId,
	TDFormattedText *formattedCaption, BOOL showCaptionAboveMedia, void (^completion)(BOOL)) {
	[client sendFunction:[[TDEditMessageCaption alloc] initWithChatId:chatId
															messageId:messageId
														  replyMarkup:nil
															  caption:formattedCaption
												showCaptionAboveMedia:showCaptionAboveMedia]
		 typedCompletion:^(TDMessage *result, TDError *error) {
			 if (completion)
				 completion(error == nil);
		 }];
}

- (void)editCaptionOfMessage:(int64_t)messageId
					  inChat:(int64_t)chatId
					 caption:(NSString *)caption
					entities:(NSArray *)entities
	  showCaptionAboveMedia:(BOOL)showCaptionAboveMedia
				  completion:(void (^)(BOOL))completion {
	if (entities.count > 0) {
		TGMCSendEditCaptionRequest(self, messageId, chatId, TGMessagesFormattedText(caption, entities),
			showCaptionAboveMedia, completion);
		return;
	}

	__weak TGClient *weakSelf = self;
	[self mc_parse:caption completion:^(TDFormattedText *formatted) {
		TGClient *strongSelf = weakSelf;
		if (!strongSelf) {
			if (completion)
				completion(NO);
			return;
		}
		TGMCSendEditCaptionRequest(strongSelf, messageId, chatId, formatted, showCaptionAboveMedia,
			completion);
	}];
}

- (void)editMessageWithMarkdown:(int64_t)messageId
						 inChat:(int64_t)chatId
						   text:(NSString *)text
			 linkPreviewOptions:(NSDictionary *)linkPreviewOptions
					 completion:(void (^)(BOOL))completion {
	__weak TGClient *weakSelf = self;
	[self mc_parse:text completion:^(TDFormattedText *formatted) {
		TGClient *strongSelf = weakSelf;
		if (!strongSelf) {
			if (completion)
				completion(NO);
			return;
		}
		TDLinkPreviewOptions *preview = [TDLinkPreviewOptions objectWithJSON:linkPreviewOptions] ?: TGMCDefaultLinkPreviewOptions();
		TDInputMessageText *content = [[TDInputMessageText alloc] initWithText:formatted
															linkPreviewOptions:preview
																	clearDraft:NO];
		[strongSelf sendFunction:[[TDEditMessageText alloc] initWithChatId:chatId
																 messageId:messageId
															   replyMarkup:nil
													   inputMessageContent:content]
				 typedCompletion:^(TDMessage *result, TDError *error) {
					 if (completion)
						 completion(error == nil);
				 }];
	}];
}

- (void)actualAuthorOfMessage:(int64_t)messageId
					   inChat:(int64_t)chatId
				   completion:(void (^)(NSString *name, int64_t userId))completion {
	[self request:@{
		@"@type" : @"getMessageAuthor",
		@"chat_id" : @(chatId),
		@"message_id" : @(messageId),
	} completion:^(NSDictionary *result) {
		if (!completion)
			return;
		if (TGResultIsError(result) || ![result[@"@type"] isEqualToString:@"user"]) {
			completion(nil, 0);
			return;
		}

		int64_t userId = [result[@"id"] longLongValue];
		NSString *name = [[NSString stringWithFormat:@"%@ %@",
			TGMCString(result[@"first_name"]), TGMCString(result[@"last_name"])]
			stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
		if (userId && name.length) {
			[self capUserRegistriesIfNeeded];
			self.usersById[@(userId)] = name;
			self.userRecordsById[@(userId)] = [[TDUser alloc] initWithJSON:result];
		}
		completion(name.length ? name : nil, userId);
	}];
}

#pragma mark - inspecting media

- (void)mediaInfoForMessage:(int64_t)messageId
					 inChat:(int64_t)chatId
				 completion:(void (^)(NSDictionary *))completion {
	[self request:@{@"@type" : @"getMessage",
		@"chat_id" : @(chatId),
		@"message_id" : @(messageId)}
		completion:^(NSDictionary *result) {
			if (!completion)
				return;
			completion(TGResultIsError(result) ? nil : TGMCMediaInfo(result));
		}];
}

- (void)openContentOfMessage:(int64_t)messageId inChat:(int64_t)chatId {
	[self send:@{@"@type" : @"openMessageContent",
		@"chat_id" : @(chatId),
		@"message_id" : @(messageId)}];
}

- (NSString *)placeholderTextForContentKind:(NSString *)kind {
	TDMessageContentKind contentKind = TDMessageContentKindForTypeName(kind);
	switch (contentKind) {
		case TDMessageContentKindMessageExpiredPhoto:
			return TGStr_Message_ImageExpired();
		case TDMessageContentKindMessageExpiredVideo:
			return TGStr_Message_VideoExpired();
		case TDMessageContentKindMessageExpiredVoiceNote:
			return TGStr_Message_VoiceMessageExpired();
		case TDMessageContentKindMessageExpiredVideoNote:
			return TGStr_Message_VideoMessageExpired();
		case TDMessageContentKindMessageUnsupported:
			return TGStr_Conversation_UnsupportedMediaPlaceholder();
		default:
			break;
	}
	return nil;
}

#pragma mark - sending media

- (void)sendPhotoAtPath:(NSString *)path
				 toChat:(int64_t)chatId
				 thread:(int64_t)threadId
	directMessagesTopic:(int64_t)directMessagesTopicId
			 savedTopic:(int64_t)savedTopicId
				replyTo:(int64_t)replyToId
				caption:(NSString *)caption
				spoiler:(BOOL)spoiler
	selfDestructSeconds:(NSInteger)selfDestructSeconds
				options:(NSDictionary *)options {
	if (!path.length)
		return;
	__weak TGClient *weakSelf = self;
	[self mc_parse:caption completion:^(TDFormattedText *formatted) {
		TGClient *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		TDInputPhoto *photo = [[TDInputPhoto alloc] initWithPhoto:TGMCLocalFile(path)
														thumbnail:nil
															video:nil
											  addedStickerFileIds:@[]
															width:0
														   height:0];
		TDInputMessagePhoto *content = [[TDInputMessagePhoto alloc] initWithPhoto:photo
																		  caption:formatted
															showCaptionAboveMedia:NO
																 selfDestructType:TGMCSelfDestruct(selfDestructSeconds)
																	   hasSpoiler:spoiler];
		[strongSelf mc_send:content
						 toChat:chatId
						 thread:threadId
			directMessagesTopic:directMessagesTopicId
					 savedTopic:savedTopicId
						replyTo:replyToId
						options:options
					 completion:nil];
	}];
}

- (void)sendVideoAtPath:(NSString *)path
				 toChat:(int64_t)chatId
				 thread:(int64_t)threadId
	directMessagesTopic:(int64_t)directMessagesTopicId
			 savedTopic:(int64_t)savedTopicId
				replyTo:(int64_t)replyToId
				caption:(NSString *)caption
			   duration:(NSInteger)duration
				  width:(NSInteger)width
				 height:(NSInteger)height
				spoiler:(BOOL)spoiler
	selfDestructSeconds:(NSInteger)selfDestructSeconds
				options:(NSDictionary *)options {
	if (!path.length)
		return;
	__weak TGClient *weakSelf = self;
	[self mc_parse:caption completion:^(TDFormattedText *formatted) {
		TGClient *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		TDInputVideo *video = [[TDInputVideo alloc] initWithVideo:TGMCLocalFile(path)
														thumbnail:nil
															cover:nil
												   startTimestamp:0
											  addedStickerFileIds:@[]
														 duration:(int32_t)duration
															width:(int32_t)width
														   height:(int32_t)height
												supportsStreaming:NO];
		TDInputMessageVideo *content = [[TDInputMessageVideo alloc] initWithVideo:video
																		  caption:formatted
															showCaptionAboveMedia:NO
																 selfDestructType:TGMCSelfDestruct(selfDestructSeconds)
																	   hasSpoiler:spoiler];
		[strongSelf mc_send:content
						 toChat:chatId
						 thread:threadId
			directMessagesTopic:directMessagesTopicId
					 savedTopic:savedTopicId
						replyTo:replyToId
						options:options
					 completion:nil];
	}];
}

- (void)sendVideoNoteAtPath:(NSString *)path
					 toChat:(int64_t)chatId
					 thread:(int64_t)threadId
		directMessagesTopic:(int64_t)directMessagesTopicId
				 savedTopic:(int64_t)savedTopicId
					replyTo:(int64_t)replyToId
				   duration:(NSInteger)duration
					   side:(NSInteger)side
					options:(NSDictionary *)options {
	if (!path.length)
		return;
	TDInputVideoNote *videoNote = [[TDInputVideoNote alloc] initWithVideoNote:TGMCLocalFile(path)
																	thumbnail:nil
																	 duration:(int32_t)duration
																	   length:(int32_t)(side > 0 ? side : 240)];
	TDInputMessageVideoNote *content = [[TDInputMessageVideoNote alloc] initWithVideoNote:videoNote
																		 selfDestructType:nil];
	[self sendFunction:[self mc_sendRequestForChat:chatId
											thread:threadId
							   directMessagesTopic:directMessagesTopicId
										savedTopic:savedTopicId
										   content:content
										   replyTo:replyToId
										   options:options]
		typedCompletion:nil];
}

- (void)sendAnimationAtPath:(NSString *)path
					 toChat:(int64_t)chatId
					 thread:(int64_t)threadId
		directMessagesTopic:(int64_t)directMessagesTopicId
				 savedTopic:(int64_t)savedTopicId
					replyTo:(int64_t)replyToId
					caption:(NSString *)caption
				   duration:(NSInteger)duration
					  width:(NSInteger)width
					 height:(NSInteger)height
					options:(NSDictionary *)options {
	if (!path.length)
		return;
	__weak TGClient *weakSelf = self;
	[self mc_parse:caption completion:^(TDFormattedText *formatted) {
		TGClient *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		TDInputAnimation *animation = [[TDInputAnimation alloc] initWithAnimation:TGMCLocalFile(path)
																		thumbnail:nil
															  addedStickerFileIds:@[]
																		 duration:(int32_t)duration
																			width:(int32_t)width
																		   height:(int32_t)height];
		TDInputMessageAnimation *content = [[TDInputMessageAnimation alloc] initWithAnimation:animation
																					  caption:formatted
																		showCaptionAboveMedia:NO
																				   hasSpoiler:NO];
		[strongSelf mc_send:content
						 toChat:chatId
						 thread:threadId
			directMessagesTopic:directMessagesTopicId
					 savedTopic:savedTopicId
						replyTo:replyToId
						options:options
					 completion:nil];
	}];
}

- (void)sendAudioAtPath:(NSString *)path
				 toChat:(int64_t)chatId
				 thread:(int64_t)threadId
	directMessagesTopic:(int64_t)directMessagesTopicId
			 savedTopic:(int64_t)savedTopicId
				replyTo:(int64_t)replyToId
				  title:(NSString *)title
			  performer:(NSString *)performer
			   duration:(NSInteger)duration
				caption:(NSString *)caption
				options:(NSDictionary *)options {
	if (!path.length)
		return;
	__weak TGClient *weakSelf = self;
	[self mc_parse:caption completion:^(TDFormattedText *formatted) {
		TGClient *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		TDInputAudio *audio = [[TDInputAudio alloc] initWithAudio:TGMCLocalFile(path)
											  albumCoverThumbnail:nil
														 duration:(int32_t)duration
															title:title ?: @""
														performer:performer ?: @""];
		TDInputMessageAudio *content = [[TDInputMessageAudio alloc] initWithAudio:audio caption:formatted];
		[strongSelf mc_send:content
						 toChat:chatId
						 thread:threadId
			directMessagesTopic:directMessagesTopicId
					 savedTopic:savedTopicId
						replyTo:replyToId
						options:options
					 completion:nil];
	}];
}

- (void)sendDocumentAtPath:(NSString *)path
					toChat:(int64_t)chatId
					thread:(int64_t)threadId
	   directMessagesTopic:(int64_t)directMessagesTopicId
				savedTopic:(int64_t)savedTopicId
				   replyTo:(int64_t)replyToId
				   caption:(NSString *)caption
				   options:(NSDictionary *)options {
	if (!path.length)
		return;
	__weak TGClient *weakSelf = self;
	[self mc_parse:caption completion:^(TDFormattedText *formatted) {
		TGClient *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		TDInputDocument *document = [[TDInputDocument alloc] initWithDocument:TGMCLocalFile(path)
																	thumbnail:nil
												  disableContentTypeDetection:NO];
		TDInputMessageDocument *content = [[TDInputMessageDocument alloc] initWithDocument:document
																				   caption:formatted];
		[strongSelf mc_send:content
						 toChat:chatId
						 thread:threadId
			directMessagesTopic:directMessagesTopicId
					 savedTopic:savedTopicId
						replyTo:replyToId
						options:options
					 completion:nil];
	}];
}

- (void)sendPhotoAlbumAtPaths:(NSArray *)paths
					   toChat:(int64_t)chatId
					   thread:(int64_t)threadId
		  directMessagesTopic:(int64_t)directMessagesTopicId
				   savedTopic:(int64_t)savedTopicId
					  replyTo:(int64_t)replyToId
					  caption:(NSString *)caption
					  spoiler:(BOOL)spoiler
		  selfDestructSeconds:(NSInteger)selfDestructSeconds
					  options:(NSDictionary *)options
				   completion:(void (^)(NSInteger))completion {
	NSArray *safePaths = TGMCArray(paths);
	if (!safePaths.count) {
		if (completion)
			completion(0);
		return;
	}
	__weak TGClient *weakSelf = self;
	[self mc_parse:caption completion:^(TDFormattedText *formatted) {
		TGClient *strongSelf = weakSelf;
		if (!strongSelf) {
			if (completion)
				completion(0);
			return;
		}
		NSMutableArray<TDInputMessageContent *> *contents = [NSMutableArray array];
		for (id item in safePaths) {
			NSString *path = [item isKindOfClass:[NSString class]] ? item : nil;
			if (!path.length)
				continue;
			TDInputPhoto *photo = [[TDInputPhoto alloc] initWithPhoto:TGMCLocalFile(path)
															thumbnail:nil
																video:nil
												  addedStickerFileIds:@[]
																width:0
															   height:0];
			TDFormattedText *itemCaption = contents.count == 0 ? formatted : TGMessagesPlainFormattedText(@"");
			[contents addObject:[[TDInputMessagePhoto alloc] initWithPhoto:photo
																   caption:itemCaption
													 showCaptionAboveMedia:NO
														  selfDestructType:TGMCSelfDestruct(selfDestructSeconds)
																hasSpoiler:spoiler]];
		}
		if (!contents.count) {
			if (completion)
				completion(0);
			return;
		}
		NSMutableDictionary *albumOptions = [(options ?: @{}) mutableCopy];
		if ([albumOptions[@"paidStarCount"] longLongValue] > 0)
			albumOptions[@"paidStarMessageCount"] = @(contents.count);
		TDMessageTopic *topic = TGTopicMessageTopic(threadId, directMessagesTopicId, 0,
			TGMCChatIsForum(strongSelf, chatId));
		TDSendMessageAlbum *request = [[TDSendMessageAlbum alloc] initWithChatId:chatId
																		 topicId:topic
																		 replyTo:TGMessagesReplyTo(replyToId, albumOptions[@"quoteText"],
																					 TGWireEntitiesFromFlattened(albumOptions[@"quoteEntities"]),
																					 [albumOptions[@"quotePosition"] integerValue])
																		 options:TGMsgSendOptions(albumOptions)
															inputMessageContents:contents];
		[strongSelf sendFunction:request typedCompletion:^(TDMessages *result, TDError *error) {
			if (completion)
				completion(error ? 0 : (NSInteger)result.messages.count);
		}];
	}];
}

- (void)sendVenueWithTitle:(NSString *)title
				   address:(NSString *)address
				  latitude:(double)latitude
				 longitude:(double)longitude
					toChat:(int64_t)chatId
				   replyTo:(int64_t)replyToId
				   options:(NSDictionary *)options {
	TDLocation *location = [[TDLocation alloc] initWithLatitude:latitude longitude:longitude horizontalAccuracy:0];
	TDVenue *venue = [[TDVenue alloc] initWithLocation:location
												 title:title ?: @""
											   address:address ?: @""
											  provider:@""
											identifier:@""
												  type:@""];
	[self mc_send:[[TDInputMessageVenue alloc] initWithVenue:venue]
					 toChat:chatId
					 thread:0
		directMessagesTopic:0
				 savedTopic:0
					replyTo:replyToId
					options:options
				 completion:nil];
}

- (void)sendLiveLocationWithLatitude:(double)latitude
						   longitude:(double)longitude
							 heading:(NSInteger)heading
							accuracy:(double)accuracy
							  period:(NSInteger)period
							  toChat:(int64_t)chatId
							 replyTo:(int64_t)replyToId
						  completion:(void (^)(int64_t))completion {
	NSInteger safePeriod = period;
	if (safePeriod < 60)
		safePeriod = 60;
	if (safePeriod > 86400)
		safePeriod = 86400;
	TDLocation *location = [[TDLocation alloc] initWithLatitude:latitude longitude:longitude horizontalAccuracy:accuracy];
	TDLiveLocation *liveLocation = [[TDLiveLocation alloc] initWithLocation:location
																 livePeriod:(int32_t)safePeriod
																	heading:(int32_t)heading
													   proximityAlertRadius:0];
	[self mc_send:[[TDInputMessageLiveLocation alloc] initWithLocation:liveLocation]
					 toChat:chatId
					 thread:0
		directMessagesTopic:0
				 savedTopic:0
					replyTo:replyToId
					options:nil
				 completion:completion];
}

- (void)updateLiveLocation:(int64_t)messageId
					inChat:(int64_t)chatId
				  latitude:(double)latitude
				 longitude:(double)longitude
				   heading:(NSInteger)heading
				  accuracy:(double)accuracy
				completion:(void (^)(BOOL ok, NSInteger errorCode))completion {
	TDLocation *location = [[TDLocation alloc] initWithLatitude:latitude longitude:longitude horizontalAccuracy:accuracy];
	TDLiveLocation *liveLocation = [[TDLiveLocation alloc] initWithLocation:location
																 livePeriod:0
																	heading:(int32_t)heading
													   proximityAlertRadius:0];
	[self sendFunction:[[TDEditMessageLiveLocation alloc] initWithChatId:chatId
															   messageId:messageId
															 replyMarkup:nil
																location:liveLocation]
		typedCompletion:^(TDMessage *result, TDError *error) {
			if (completion)
				completion(error == nil, error ? error.code : 0);
		}];
}

- (void)stopLiveLocation:(int64_t)messageId
				   inChat:(int64_t)chatId
			   completion:(void (^)(BOOL ok, NSInteger errorCode))completion {
	[self sendFunction:[[TDEditMessageLiveLocation alloc] initWithChatId:chatId
															   messageId:messageId
															 replyMarkup:nil
																location:nil]
		typedCompletion:^(TDMessage *result, TDError *error) {
			if (completion)
				completion(error == nil, error ? error.code : 0);
		}];
}

- (void)sendDice:(NSString *)emoji
				 toChat:(int64_t)chatId
				 thread:(int64_t)threadId
	directMessagesTopic:(int64_t)directMessagesTopicId
			 savedTopic:(int64_t)savedTopicId {
	TDInputMessageDice *dice = [[TDInputMessageDice alloc] initWithEmoji:emoji.length ? emoji : @"\U0001F3B2"
															  clearDraft:NO];
	[self mc_send:dice
					 toChat:chatId
					 thread:threadId
		directMessagesTopic:directMessagesTopicId
				 savedTopic:savedTopicId
					replyTo:0
					options:nil
				 completion:nil];
}

#pragma mark - polls

- (void)sendPollWithQuestion:(NSString *)question
					 options:(NSArray *)options
				   anonymous:(BOOL)anonymous
			 multipleAnswers:(BOOL)multipleAnswers
		   quizCorrectOption:(NSInteger)quizCorrectOption
			 quizExplanation:(NSString *)quizExplanation
					  toChat:(int64_t)chatId
					  thread:(int64_t)threadId
		 directMessagesTopic:(int64_t)directMessagesTopicId
				  savedTopic:(int64_t)savedTopicId
					 replyTo:(int64_t)replyToId
				 sendOptions:(NSDictionary *)sendOptions
				  completion:(void (^)(int64_t))completion {
	NSArray *safeOptions = TGMCArray(options);
	if (!question.length || safeOptions.count < 2) {
		if (completion)
			completion(0);
		return;
	}

	NSMutableArray<TDInputPollOption *> *pollOptions = [NSMutableArray array];
	for (id item in safeOptions) {
		NSString *option = [item isKindOfClass:[NSString class]] ? item : nil;
		if (!option.length)
			continue;
		[pollOptions addObject:[[TDInputPollOption alloc] initWithText:TGMessagesPlainFormattedText(option) media:nil]];
	}
	if (pollOptions.count < 2) {
		if (completion)
			completion(0);
		return;
	}

	BOOL isQuiz = quizCorrectOption >= 0 &&
		quizCorrectOption < (NSInteger)pollOptions.count;
	NSString *explanation = [quizExplanation isKindOfClass:[NSString class]]
		? quizExplanation
		: @"";
	if (explanation.length > 200)
		explanation = TGSafeSubstringToIndex(explanation, 200);
	TDInputPollType *type = isQuiz
		? [[TDInputPollTypeQuiz alloc] initWithCorrectOptionIds:@[ @(quizCorrectOption) ]
													explanation:TGMessagesPlainFormattedText(explanation)
											   explanationMedia:nil]
		: [[TDInputPollTypeRegular alloc] initWithAllowAddingOptions:NO];

	TDInputMessagePoll *poll = [[TDInputMessagePoll alloc] initWithQuestion:TGMessagesPlainFormattedText(question)
																	options:pollOptions
														   descriptionValue:nil
																	  media:nil
																isAnonymous:anonymous
													  allowsMultipleAnswers:(!isQuiz && multipleAnswers)
															 allowsRevoting:!isQuiz
																membersOnly:NO
															   countryCodes:@[]
															 shuffleOptions:NO
													 hideResultsUntilCloses:NO
																	   type:type
																 openPeriod:0
																  closeDate:0
																   isClosed:NO];
	[self mc_send:poll
					 toChat:chatId
					 thread:threadId
		directMessagesTopic:directMessagesTopicId
				 savedTopic:savedTopicId
					replyTo:replyToId
					options:sendOptions
				 completion:completion];
}

- (void)stopPoll:(int64_t)messageId inChat:(int64_t)chatId {
	[self stopPoll:messageId inChat:chatId completion:nil];
}

- (void)stopPoll:(int64_t)messageId
		  inChat:(int64_t)chatId
	  completion:(void (^)(BOOL ok))completion {
	[self request:@{@"@type" : @"stopPoll",
		@"chat_id" : @(chatId),
		@"message_id" : @(messageId)}
		completion:^(NSDictionary *result) {
			if (completion)
				completion(!TGResultIsError(result));
		}];
}

- (void)votersForPollOption:(NSInteger)optionIndex
				  ofMessage:(int64_t)messageId
					 inChat:(int64_t)chatId
					 offset:(NSInteger)offset
					  limit:(NSInteger)limit
				 completion:(void (^)(BOOL, NSArray *, NSInteger))completion {
	__weak TGClient *weakSelf = self;
	[self request:@{
		@"@type" : @"getPollVoters",
		@"chat_id" : @(chatId),
		@"message_id" : @(messageId),
		@"option_id" : @(optionIndex),
		@"offset" : @(offset > 0 ? offset : 0),
		@"limit" : @(limit > 0 ? limit : 50),
	} completion:^(NSDictionary *result) {
		if (!completion)
			return;
		if (TGResultIsError(result)) {
			completion(NO, @[], 0);
			return;
		}
		TGClient *strongSelf = weakSelf;
		NSMutableArray *out = [NSMutableArray array];
		for (id item in TGMCArray(result[@"voters"])) {
			NSDictionary *voter = TGMCDict(item);
			NSDictionary *sender = TGMCDict(voter[@"voter_id"]);
			BOOL isChatVoter = TDMessageSenderKindForTypeName(sender[@"@type"]) == TDMessageSenderKindMessageSenderChat;
			int64_t senderId = isChatVoter
				? [TGMCNumber(sender[@"chat_id"]) longLongValue]
				: [TGMCNumber(sender[@"user_id"]) longLongValue];
			NSString *name = isChatVoter
				? [strongSelf titleForChatId:senderId]
				: [strongSelf nameForUserId:senderId];
			if (!name.length)
				name = TGStr_Chat_UnknownVoter();
			[out addObject:@{@"id" : @(senderId), @"name" : name}];
		}
		completion(YES, out, [TGMCNumber(result[@"total_count"]) integerValue]);
	}];
}

#pragma mark - links

- (void)linkForMessage:(int64_t)messageId
				inChat:(int64_t)chatId
		mediaTimestamp:(NSInteger)mediaTimestamp
			  forAlbum:(BOOL)forAlbum
			completion:(void (^)(NSString *))completion {
	[self request:@{
		@"@type" : @"getMessageLink",
		@"chat_id" : @(chatId),
		@"message_id" : @(messageId),
		@"media_timestamp" : @(mediaTimestamp > 0 ? mediaTimestamp : 0),
		@"for_album" : @(forAlbum),
		@"in_message_thread" : @NO,
	} completion:^(NSDictionary *result) {
		if (!completion)
			return;
		NSString *link = TGMCString(result[@"link"]);
		completion((TGResultIsError(result) || !link.length) ? nil : link);
	}];
}

- (void)resolveMessageLink:(NSString *)url
				completion:(void (^)(NSDictionary *))completion {
	if (!url.length) {
		if (completion)
			completion(nil);
		return;
	}
	[self request:@{@"@type" : @"getMessageLinkInfo", @"url" : url}
		completion:^(NSDictionary *result) {
			if (!completion)
				return;
			if (TGResultIsError(result)) {
				completion(nil);
				return;
			}
			NSDictionary *message = TGMCDict(result[@"message"]);
			completion(@{
				@"chatId" : TGMCNumber(result[@"chat_id"]),
				@"messageId" : TGMCNumber(message[@"id"]),
				@"mediaTimestamp" : TGMCNumber(result[@"media_timestamp"]),
			});
		}];
}

- (void)linkPreviewForText:(NSString *)text
				completion:(void (^)(NSDictionary *))completion {
	if (!text.length) {
		if (completion)
			completion(nil);
		return;
	}
	[self request:@{
		@"@type" : @"getLinkPreview",
		@"text" : TGMCFormattedText(text),
		@"link_preview_options" : @{@"@type" : @"linkPreviewOptions",
			@"is_disabled" : @NO},
	} completion:^(NSDictionary *result) {
		if (!completion)
			return;
		if (TGResultIsError(result)) {
			completion(nil);
			return;
		}
		NSDictionary *type = TGMCDict(result[@"type"]);
		NSNumber *photoId = @0;
		NSDictionary *photo = TGMCDict(type[@"photo"]);
		NSArray *sizes = TGMCArray(photo[@"sizes"]);
		if (sizes.count)
			photoId = TGMCFileId(TGMCDict([sizes lastObject])[@"photo"]);
		completion(@{
			@"url" : TGMCString(result[@"url"]),
			@"siteName" : TGMCString(result[@"site_name"]),
			@"title" : TGMCString(result[@"title"]),
			@"description" : TGMCString(TGMCDict(result[@"description"])[@"text"]),
			@"kind" : TGMCString(type[@"@type"]),
			@"photoId" : photoId,
		});
	}];
}

#pragma mark - odds and ends

- (void)bankCardInfoForNumber:(NSString *)cardNumber
				   completion:(void (^)(NSString *title, NSArray *actions))completion {
	if (!cardNumber.length) {
		if (completion)
			completion(nil, nil);
		return;
	}
	[self request:@{
		@"@type" : @"getBankCardInfo",
		@"bank_card_number" : cardNumber,
	} completion:^(NSDictionary *result) {
		if (!completion)
			return;
		if (TGResultIsError(result)) {
			completion(nil, nil);
			return;
		}
		NSMutableArray *actions = [NSMutableArray array];
		for (id entry in TGMCArray(result[@"actions"])) {
			NSDictionary *action = TGMCDict(entry);
			NSString *text = TGMCString(action[@"text"]);
			NSString *url = TGMCString(action[@"url"]);
			if (text.length && url.length)
				[actions addObject:@{@"text" : text, @"url" : url}];
		}
		NSString *title = TGMCString(result[@"title"]);
		completion(title.length ? title : nil, actions);
	}];
}

- (void)translateMessage:(int64_t)messageId
				  inChat:(int64_t)chatId
			  toLanguage:(NSString *)languageCode
			  completion:(void (^)(NSString *))completion {
	[self request:@{
		@"@type" : @"translateMessageText",
		@"chat_id" : @(chatId),
		@"message_id" : @(messageId),
		@"to_language_code" : languageCode.length ? languageCode : @"en",
	} completion:^(NSDictionary *result) {
		if (!completion)
			return;
		NSString *text = TGMCString(result[@"text"]);
		completion((TGResultIsError(result) || !text.length) ? nil : text);
	}];
}

- (void)mapThumbnailForLatitude:(double)latitude
					  longitude:(double)longitude
						   zoom:(NSInteger)zoom
						  width:(NSInteger)width
						 height:(NSInteger)height
						  scale:(NSInteger)scale
						 inChat:(int64_t)chatId
					 completion:(void (^)(long long))completion {
	[self request:@{
		@"@type" : @"getMapThumbnailFile",
		@"location" : @{@"@type" : @"location",
			@"latitude" : @(latitude),
			@"longitude" : @(longitude)},
		@"zoom" : @(zoom > 0 ? zoom : 16),
		@"width" : @(width > 0 ? width : 320),
		@"height" : @(height > 0 ? height : 160),
		@"scale" : @(scale > 0 ? scale : 1),
		@"chat_id" : @(chatId),
	} completion:^(NSDictionary *result) {
		if (!completion)
			return;
		completion(TGResultIsError(result) ? 0 : [TGMCNumber(result[@"id"]) longLongValue]);
	}];
}

NSString *const TGAnimatedEmojiClickedNotification = @"TGAnimatedEmojiClickedNotification";
NSString *const TGAnimatedEmojiClickedChatIdKey = @"chatId";
NSString *const TGAnimatedEmojiClickedStickerFileIdKey = @"stickerFileId";
NSString *const TGAnimatedEmojiClickedIsAnimatedKey = @"isAnimated";

- (void)clickAnimatedEmojiInMessage:(int64_t)messageId
							 inChat:(int64_t)chatId
						 completion:(void (^)(long long, BOOL))completion {
	[self request:@{@"@type" : @"clickAnimatedEmojiMessage",
		@"chat_id" : @(chatId),
		@"message_id" : @(messageId)}
		completion:^(NSDictionary *result) {
			if (!completion)
				return;
			if (TGResultIsError(result)) {
				completion(0, NO);
				return;
			}
			BOOL isAnimated = TDStickerFormatKindForTypeName(TGMCString(result[@"format"][@"@type"])) == TDStickerFormatKindStickerFormatTgs;
			completion([TGMCFileId(result[@"sticker"]) longLongValue], isAnimated);
		}];
}

- (void)storyForMessage:(int64_t)messageId
				 inChat:(int64_t)chatId
			 completion:(void (^)(NSDictionary *))completion {
	__weak TGClient *weakSelf = self;
	[self request:@{@"@type" : @"getMessage",
		@"chat_id" : @(chatId),
		@"message_id" : @(messageId)}
		completion:^(NSDictionary *message) {
			TGClient *strongSelf = weakSelf;
			NSDictionary *content = TGMCDict(message[@"content"]);
			if (!strongSelf || TGResultIsError(message) ||
				TDMessageContentKindForTypeName(TGMCString(content[@"@type"])) != TDMessageContentKindMessageStory) {
				if (completion)
					completion(nil);
				return;
			}
			[strongSelf request:@{
				@"@type" : @"getStory",
				@"story_poster_chat_id" : TGMCNumber(content[@"story_poster_chat_id"]),
				@"story_id" : TGMCNumber(content[@"story_id"]),
				@"only_local" : @NO,
			} completion:^(NSDictionary *story) {
				if (!completion)
					return;
				if (TGResultIsError(story)) {
					completion(nil);
					return;
				}
				NSDictionary *storyContent = TGMCDict(story[@"content"]);
				NSString *kind = TGMCString(storyContent[@"@type"]);
				BOOL isVideo = TDStoryContentKindForTypeName(kind) == TDStoryContentKindStoryContentVideo;
				NSNumber *fileId = @0;
				NSNumber *thumbId = @0;
				if (isVideo) {
					NSDictionary *video = TGMCDict(storyContent[@"video"]);
					fileId = TGMCFileId(video[@"video"]);
					thumbId = TGMCThumbId(video);
				} else {
					NSArray *sizes = TGMCArray(TGMCDict(storyContent[@"photo"])[@"sizes"]);
					if (sizes.count) {
						fileId = TGMCFileId(TGMCDict([sizes lastObject])[@"photo"]);
						thumbId = TGMCFileId(TGMCDict([sizes firstObject])[@"photo"]);
					}
				}
				completion(@{
					@"caption" : TGMCString(TGMCDict(story[@"caption"])[@"text"]),
					@"date" : TGMCNumber(story[@"date"]),
					@"isVideo" : @(isVideo),
					@"fileId" : fileId,
					@"thumbId" : thumbId,
				});
			}];
		}];
}

@end
