#import "TDError.h"
#import "TDOk.h"
#import "TDChat.h"
#import "TDChatType.h"
#import "TDChatTypeSupergroup.h"
#import "TDChatPhotoInfo.h"
#import "TDFile.h"
#import "TDChats.h"
#import "TDSupergroup.h"
#import "TDSupergroupFullInfo.h"
#import "TDChatStatistics.h"
#import "TDStatisticalGraph.h"
#import "TDStatisticalGraphError.h"
#import "TDMessageStatistics.h"
#import "TDPollVoteStatistics.h"
#import "TDChatBoostStatus.h"
#import "TDChatBoostSlots.h"
#import "TDChatBoostLink.h"
#import "TDChatBoostLinkInfo.h"
#import "TDFoundChatBoosts.h"
#import "TDChatBoostLevelFeatures.h"
#import "TDChatBoostFeatures.h"
#import "TDGetChat.h"
#import "TDGetSupergroup.h"
#import "TDGetSupergroupFullInfo.h"
#import "TDToggleSupergroupSignMessages.h"
#import "TDSetChatDiscussionGroup.h"
#import "TDGetSuitableDiscussionChats.h"
#import "TDGetChatStatistics.h"
#import "TDGetStatisticalGraph.h"
#import "TDGetMessageStatistics.h"
#import "TDGetPollVoteStatistics.h"
#import "TDGetChatBoostStatus.h"
#import "TDGetAvailableChatBoostSlots.h"
#import "TDBoostChat.h"
#import "TDGetChatBoostLink.h"
#import "TDGetChatBoostLinkInfo.h"
#import "TDGetChatBoosts.h"
#import "TDGetChatBoostLevelFeatures.h"
#import "TDGetChatBoostFeatures.h"
#import "TDGetChatSimilarChats.h"
#import "TDOpenChatSimilarChat.h"
#import "TGClient+ChatState.h"
#import "TGClient+Private.h"
#import "TGClient+TypedAnswer.h"
#import "TGClient+Channels.h"
#import "TGChannelsDerivation.h"
#import "TGFlattenChannels.h"
#import "TGLocalization.h"
#import "TGStrings.h"

static TDError *TGChFailure(NSString *message) {
	return [[TDError alloc] initWithCode:400 message:message];
}

@implementation TGClient (Channels)

#pragma mark - Shared plumbing

- (void)tgch_chatType:(int64_t)chatId completion:(void (^)(TDChatType *type, TDError *error))completion {
	[self sendFunction:[[TDGetChat alloc] initWithChatId:chatId] typedCompletion:^(TDChat *chat, TDError *error) {
		completion(chat.type, error);
	}];
}

- (void)tgch_supergroupOfChat:(int64_t)chatId
				   completion:(void (^)(TDChatTypeSupergroup *type, TDError *error))completion {
	[self tgch_chatType:chatId completion:^(TDChatType *type, TDError *error) {
		if (error) {
			completion(nil, error);
			return;
		}
		if (type.kind != TDChatTypeKindChatTypeSupergroup) {
			completion(nil, TGChFailure(@"Chat is not a supergroup"));
			return;
		}
		completion((TDChatTypeSupergroup *)type, nil);
	}];
}

- (void)tgch_supergroupFullInfoForChat:(int64_t)chatId
							completion:(void (^)(TDSupergroupFullInfo *full, TDError *error))completion {
	[self tgch_supergroupOfChat:chatId completion:^(TDChatTypeSupergroup *type, TDError *error) {
		if (error) {
			completion(nil, error);
			return;
		}
		[self sendFunction:[[TDGetSupergroupFullInfo alloc] initWithSupergroupId:type.supergroupId]
			typedCompletion:^(TDSupergroupFullInfo *full, TDError *fullError) {
				completion(full, fullError);
			}];
	}];
}

#pragma mark - Signatures

- (void)channelSignaturesForChat:(int64_t)chatId
					  completion:(void (^)(NSDictionary *info, TDError *error))completion {
	[self tgch_supergroupOfChat:chatId completion:^(TDChatTypeSupergroup *type, TDError *error) {
		if (error) {
			if (completion)
				completion(nil, error);
			return;
		}
		[self sendFunction:[[TDGetSupergroup alloc] initWithSupergroupId:type.supergroupId]
			typedCompletion:^(TDSupergroup *group, TDError *groupError) {
				if (!completion)
					return;
				if (groupError) {
					completion(nil, groupError);
					return;
				}
				completion(TGChannelsSignatureInfo(group), nil);
			}];
	}];
}

- (void)setChannelSignaturesForChat:(int64_t)chatId
					   signMessages:(BOOL)sign
				 showAuthorProfiles:(BOOL)showAuthorProfiles
						 completion:(void (^)(TDError *error))completion {
	[self tgch_supergroupOfChat:chatId completion:^(TDChatTypeSupergroup *type, TDError *error) {
		if (error) {
			if (completion)
				completion(error);
			return;
		}
		[self sendFunction:[[TDToggleSupergroupSignMessages alloc] initWithSupergroupId:type.supergroupId
																			 signMessages:sign
																		showMessageSender:sign && showAuthorProfiles]
			typedCompletion:^(TDOk *result, TDError *toggleError) {
				if (completion)
					completion(toggleError);
			}];
	}];
}

#pragma mark - Discussion group

- (void)discussionGroupForChannel:(int64_t)chatId
					   completion:(void (^)(NSNumber *linkedChatId, TDError *error))completion {
	[self tgch_supergroupFullInfoForChat:chatId completion:^(TDSupergroupFullInfo *full, TDError *error) {
		if (!completion)
			return;
		if (error) {
			completion(nil, error);
			return;
		}
		completion(full.linkedChatId != 0 ? @(full.linkedChatId) : nil, nil);
	}];
}

- (void)tgch_discussionCandidateForChat:(int64_t)chatId
							 completion:(void (^)(NSDictionary *entry, TDError *error))completion {
	[self sendFunction:[[TDGetChat alloc] initWithChatId:chatId] typedCompletion:^(TDChat *chat, TDError *error) {
		if (error) {
			completion(nil, error);
			return;
		}
		TDChatType *type = chat.type;
		if (type.kind == TDChatTypeKindChatTypeBasicGroup) {
			completion(@{@"id" : @(chatId), @"title" : chat.title, @"ineligibility" : @"needsUpgrade"}, nil);
			return;
		}
		if (type.kind != TDChatTypeKindChatTypeSupergroup) {
			completion(nil, nil);
			return;
		}
		NSMutableDictionary *entry = [NSMutableDictionary dictionaryWithDictionary:@{
			@"id" : @(chatId),
			@"title" : chat.title,
		}];
		[self sendFunction:[[TDGetSupergroupFullInfo alloc] initWithSupergroupId:((TDChatTypeSupergroup *)type).supergroupId]
			typedCompletion:^(TDSupergroupFullInfo *full, TDError *fullError) {
				if (fullError) {
					completion(nil, fullError);
					return;
				}
				if (!full.isAllHistoryAvailable)
					entry[@"ineligibility"] = @"needsHistoryToggle";
				completion(entry, nil);
			}];
	}];
}

- (void)suitableDiscussionChatsWithCompletion:(void (^)(NSArray *chats, TDError *error))completion {
	[self sendFunction:[[TDGetSuitableDiscussionChats alloc] init] typedCompletion:^(TDChats *result, TDError *error) {
		if (error) {
			if (completion)
				completion(nil, error);
			return;
		}
		NSArray<NSNumber *> *ids = result.chatIds;
		if (!ids.count) {
			if (completion)
				completion(@[], nil);
			return;
		}
		NSMutableArray *candidates = [NSMutableArray arrayWithCapacity:ids.count];
		for (NSUInteger i = 0; i < ids.count; i++)
			[candidates addObject:[NSNull null]];
		__block NSUInteger pending = ids.count;
		__block TDError *firstError = nil;
		for (NSUInteger i = 0; i < ids.count; i++) {
			NSUInteger index = i;
			[self tgch_discussionCandidateForChat:ids[i].longLongValue
									   completion:^(NSDictionary *entry, TDError *candidateError) {
				if (candidateError)
					firstError = firstError ?: candidateError;
				else if (entry)
					candidates[index] = entry;
				if (--pending > 0 || !completion)
					return;
				if (firstError) {
					completion(nil, firstError);
					return;
				}
				NSMutableArray *out = [NSMutableArray array];
				for (id entry in candidates)
					if ([entry isKindOfClass:NSDictionary.class])
						[out addObject:entry];
				completion(out, nil);
			}];
		}
	}];
}

- (void)setDiscussionGroup:(int64_t)discussionChatId
				forChannel:(int64_t)chatId
				completion:(void (^)(TDError *error))completion {
	[self sendFunction:[[TDSetChatDiscussionGroup alloc] initWithChatId:chatId discussionChatId:discussionChatId]
		typedCompletion:^(TDOk *result, TDError *error) {
			if (completion)
				completion(error);
		}];
}

- (void)isAllHistoryAvailableForChat:(int64_t)chatId
						  completion:(void (^)(BOOL available, TDError *error))completion {
	[self tgch_supergroupFullInfoForChat:chatId completion:^(TDSupergroupFullInfo *full, TDError *error) {
		if (completion)
			completion(full.isAllHistoryAvailable, error);
	}];
}

#pragma mark - Statistics

- (void)canGetStatisticsForChat:(int64_t)chatId
					 completion:(void (^)(BOOL canGet, TDError *error))completion {
	[self tgch_supergroupFullInfoForChat:chatId completion:^(TDSupergroupFullInfo *full, TDError *error) {
		if (completion)
			completion(full.canGetStatistics, error);
	}];
}

- (void)statisticsForChat:(int64_t)chatId
				   isDark:(BOOL)isDark
			   completion:(void (^)(NSDictionary *stats, TDError *error))completion {
	[self sendFunction:[[TDGetChatStatistics alloc] initWithChatId:chatId isDark:isDark]
		typedCompletion:^(TDChatStatistics *result, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			BOOL isChannel = result.kind == TDChatStatisticsKindChatStatisticsChannel;
			if (!isChannel && result.kind != TDChatStatisticsKindChatStatisticsSupergroup) {
				completion(nil, TGChFailure(TGStr_Stats_LoadFailed()));
				return;
			}
			NSDictionary *json = result.rawJSON;
			NSMutableDictionary *out = [NSMutableDictionary dictionary];
			out[@"kind"] = isChannel ? @"channel" : @"supergroup";

			NSDictionary *period = TGChannelsDict(json[@"period"]);
			if (period)
				out[@"period"] = @{@"start_date" : TGChannelsNumber(period[@"start_date"]),
					@"end_date" : TGChannelsNumber(period[@"end_date"])};

			NSMutableArray *values = [NSMutableArray array];
			NSMutableArray *graphs = [NSMutableArray array];
			if (isChannel) {
				TGChAddValues(values, json, @[
					@"member_count", TGStr_Stats_Followers(),
					@"mean_message_view_count", TGStr_Stats_MeanViews(),
					@"mean_message_share_count", TGStr_Stats_MeanShares(),
					@"mean_message_reaction_count", TGStr_Stats_MeanReactions(),
					@"mean_story_view_count", TGStr_Stats_MeanStoryViews(),
					@"mean_story_share_count", TGStr_Stats_MeanStoryShares(),
					@"mean_story_reaction_count", TGStr_Stats_MeanStoryReactions()
				]);
				[values addObject:@{
					@"key" : @"enabled_notifications_percentage",
					@"title" : TGStr_Stats_Notifications(),
					@"value" : TGChannelsNumber(json[@"enabled_notifications_percentage"]),
					@"previous" : @(0),
					@"growth" : @(0)
				}];
				TGChAddGraphs(graphs, json, @[
					@"member_count_graph", TGStr_Stats_Growth(),
					@"join_graph", TGStr_Stats_Followers(),
					@"mute_graph", TGStr_Stats_Notifications(),
					@"view_count_by_hour_graph", TGStr_Stats_ViewsByHour(),
					@"view_count_by_source_graph", TGStr_Stats_ViewsBySource(),
					@"join_by_source_graph", TGStr_Stats_NewFollowersBySource(),
					@"language_graph", TGStr_Stats_Languages(),
					@"message_interaction_graph", TGStr_Stats_Interactions(),
					@"message_reaction_graph", TGStr_Stats_Reactions(),
					@"story_interaction_graph", TGStr_Stats_StoryInteractions(),
					@"story_reaction_graph", TGStr_Stats_StoryReactions(),
					@"instant_view_interaction_graph", TGStr_Stats_InstantViewInteractions()
				]);

				NSMutableArray *recent = [NSMutableArray array];
				for (id rawInfo in TGChannelsArray(json[@"recent_interactions"]) ?: @[]) {
					NSDictionary *info = TGChannelsDict(rawInfo);
					if (!info)
						continue;
					NSDictionary *object = TGChannelsDict(info[@"object_type"]);
					[recent addObject:@{
						@"message_id" : TGChannelsNumber(object[@"message_id"]),
						@"story_id" : TGChannelsNumber(object[@"story_id"]),
						@"view_count" : TGChannelsNumber(info[@"view_count"]),
						@"forward_count" : TGChannelsNumber(info[@"forward_count"]),
						@"reaction_count" : TGChannelsNumber(info[@"reaction_count"])
					}];
				}
				out[@"recent_interactions"] = recent;
			} else {
				TGChAddValues(values, json, @[
					@"member_count", TGStr_Stats_Members(),
					@"message_count", TGStr_Stats_Messages(),
					@"viewer_count", TGStr_Stats_ViewingMembers(),
					@"sender_count", TGStr_Stats_PostingMembers()
				]);
				TGChAddGraphs(graphs, json, @[
					@"member_count_graph", TGStr_Stats_Growth(),
					@"join_graph", TGStr_Stats_NewMembers(),
					@"join_by_source_graph", TGStr_Stats_NewMembersBySource(),
					@"language_graph", TGStr_Stats_Languages(),
					@"message_content_graph", TGStr_Stats_Messages(),
					@"action_graph", TGStr_Stats_Actions(),
					@"day_graph", TGStr_Stats_TimeOfDay(),
					@"week_graph", TGStr_Stats_DayOfWeek()
				]);

				NSMutableArray *senders = [NSMutableArray array];
				for (id raw in TGChannelsArray(json[@"top_senders"]) ?: @[]) {
					NSDictionary *info = TGChannelsDict(raw);
					if (!info)
						continue;
					NSNumber *userId = TGChannelsNumber(info[@"user_id"]);
					[senders addObject:@{
						@"user_id" : userId,
						@"name" : [self nameForUserId:[userId longLongValue]] ?: @"",
						@"sent_message_count" : TGChannelsNumber(info[@"sent_message_count"]),
						@"average_character_count" : TGChannelsNumber(info[@"average_character_count"])
					}];
				}
				out[@"top_senders"] = senders;

				NSMutableArray *admins = [NSMutableArray array];
				for (id raw in TGChannelsArray(json[@"top_administrators"]) ?: @[]) {
					NSDictionary *info = TGChannelsDict(raw);
					if (!info)
						continue;
					NSNumber *userId = TGChannelsNumber(info[@"user_id"]);
					[admins addObject:@{
						@"user_id" : userId,
						@"name" : [self nameForUserId:[userId longLongValue]] ?: @"",
						@"deleted_message_count" : TGChannelsNumber(info[@"deleted_message_count"]),
						@"banned_user_count" : TGChannelsNumber(info[@"banned_user_count"]),
						@"restricted_user_count" : TGChannelsNumber(info[@"restricted_user_count"])
					}];
				}
				out[@"top_administrators"] = admins;

				NSMutableArray *inviters = [NSMutableArray array];
				for (id raw in TGChannelsArray(json[@"top_inviters"]) ?: @[]) {
					NSDictionary *info = TGChannelsDict(raw);
					if (!info)
						continue;
					NSNumber *userId = TGChannelsNumber(info[@"user_id"]);
					[inviters addObject:@{
						@"user_id" : userId,
						@"name" : [self nameForUserId:[userId longLongValue]] ?: @"",
						@"added_member_count" : TGChannelsNumber(info[@"added_member_count"])
					}];
				}
				out[@"top_inviters"] = inviters;
			}
			out[@"values"] = values;
			out[@"graphs"] = graphs;
			completion(out, nil);
		}];
}

- (void)statisticalGraphForChat:(int64_t)chatId
						  token:(NSString *)token
						zoomAtX:(int64_t)x
					 completion:(void (^)(NSDictionary *graph, TDError *error))completion {
	if (token.length == 0) {
		if (completion)
			completion(nil, TGChFailure(@"Statistics token is empty"));
		return;
	}
	[self sendFunction:[[TDGetStatisticalGraph alloc] initWithChatId:chatId token:token x:x]
		typedCompletion:^(TDStatisticalGraph *result, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			if (result.kind == TDStatisticalGraphKindStatisticalGraphError) {
				completion(nil, TGChFailure(((TDStatisticalGraphError *)result).errorMessage));
				return;
			}
			completion(TGChGraph(@"graph", @"", result.rawJSON), nil);
		}];
}

- (void)statisticsForMessage:(int64_t)messageId
					  inChat:(int64_t)chatId
					  isDark:(BOOL)isDark
				  completion:(void (^)(NSArray *graphs, TDError *error))completion {
	[self sendFunction:[[TDGetMessageStatistics alloc] initWithChatId:chatId messageId:messageId isDark:isDark]
		typedCompletion:^(TDMessageStatistics *result, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			NSMutableArray *graphs = [NSMutableArray array];
			TGChAddGraphs(graphs, result.rawJSON, @[
				@"message_interaction_graph", TGStr_Stats_Interactions(),
				@"message_reaction_graph", TGStr_Stats_Reactions()
			]);
			completion(graphs, nil);
		}];
}

- (void)pollVoteStatisticsForMessage:(int64_t)messageId
							  inChat:(int64_t)chatId
							  isDark:(BOOL)isDark
						  completion:(void (^)(NSDictionary *graph, TDError *error))completion {
	[self sendFunction:[[TDGetPollVoteStatistics alloc] initWithChatId:chatId messageId:messageId isDark:isDark]
		typedCompletion:^(TDPollVoteStatistics *result, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			NSDictionary *graph = TGChGraph(@"vote_graph", TGStr_Stats_VotesOverTime(), result.rawJSON[@"vote_graph"]);
			completion(graph[@"json"] ? graph : nil, nil);
		}];
}

#pragma mark - Boosts

- (void)boostStatusForChat:(int64_t)chatId
				completion:(void (^)(NSDictionary *status, TDError *error))completion {
	[self sendFunction:[[TDGetChatBoostStatus alloc] initWithChatId:chatId]
		typedCompletion:^(TDChatBoostStatus *result, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			NSDictionary *json = result.rawJSON;
			NSArray *applied = TGChannelsArray(json[@"applied_slot_ids"]) ?: @[];
			completion(@{
				@"boost_url" : TGChannelsString(json[@"boost_url"]),
				@"level" : TGChannelsNumber(json[@"level"]),
				@"boost_count" : TGChannelsNumber(json[@"boost_count"]),
				@"gift_code_boost_count" : TGChannelsNumber(json[@"gift_code_boost_count"]),
				@"current_level_boost_count" : TGChannelsNumber(json[@"current_level_boost_count"]),
				@"next_level_boost_count" : TGChannelsNumber(json[@"next_level_boost_count"]),
				@"premium_member_count" : TGChannelsNumber(json[@"premium_member_count"]),
				@"premium_member_percentage" : TGChannelsNumber(json[@"premium_member_percentage"]),
				@"applied_slot_ids" : applied,
				@"is_boosted" : @(applied.count > 0),
				@"prepaid_giveaways" : TGChannelsFlattenPrepaidGiveaways(json),
			}, nil);
		}];
}

- (void)channelBoostSlotsWithCompletion:(void (^)(NSArray *slots, TDError *error))completion {
	[self sendFunction:[[TDGetAvailableChatBoostSlots alloc] init]
		typedCompletion:^(TDChatBoostSlots *result, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			completion(TGChannelsFlattenBoostSlots(result.rawJSON, [[NSDate date] timeIntervalSince1970]), nil);
		}];
}

- (void)boostChat:(int64_t)chatId
	  withSlotIds:(NSArray *)slotIds
	   completion:(void (^)(NSArray *slots, TDError *error))completion {
	NSMutableArray<NSNumber *> *ids = [NSMutableArray array];
	for (id raw in ([slotIds isKindOfClass:NSArray.class] ? slotIds : @[]))
		if ([raw isKindOfClass:NSNumber.class])
			[ids addObject:raw];
	[self sendFunction:[[TDBoostChat alloc] initWithChatId:chatId slotIds:ids]
		typedCompletion:^(TDChatBoostSlots *result, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			completion(TGChannelsFlattenBoostSlots(result.rawJSON, [[NSDate date] timeIntervalSince1970]), nil);
		}];
}

- (void)boostLinkForChat:(int64_t)chatId
			  completion:(void (^)(NSString *link, BOOL isPublic, TDError *error))completion {
	[self sendFunction:[[TDGetChatBoostLink alloc] initWithChatId:chatId]
		typedCompletion:^(TDChatBoostLink *result, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, NO, error);
				return;
			}
			completion(result.link.length ? result.link : nil, result.isPublic, nil);
		}];
}

- (void)resolveBoostLink:(NSString *)url
			  completion:(void (^)(NSNumber *chatId, BOOL isPublic, TDError *error))completion {
	if (url.length == 0) {
		if (completion)
			completion(nil, NO, TGChFailure(@"Boost link is empty"));
		return;
	}
	[self sendFunction:[[TDGetChatBoostLinkInfo alloc] initWithUrl:url]
		typedCompletion:^(TDChatBoostLinkInfo *result, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, NO, error);
				return;
			}
			completion(result.chatId != 0 ? @(result.chatId) : nil, result.isPublic, nil);
		}];
}

- (void)isChannelChat:(int64_t)chatId completion:(void (^)(BOOL isChannel, TDError *error))completion {
	[self tgch_chatType:chatId completion:^(TDChatType *type, TDError *error) {
		if (!completion)
			return;
		if (error) {
			completion(NO, error);
			return;
		}
		BOOL isChannel = type.kind == TDChatTypeKindChatTypeSupergroup && ((TDChatTypeSupergroup *)type).isChannel;
		completion(isChannel, nil);
	}];
}

- (NSArray *)tgch_flattenBoosts:(NSDictionary *)result {
	NSMutableArray *out = [NSMutableArray array];
	for (id raw in TGChannelsArray(result[@"boosts"]) ?: @[]) {
		NSDictionary *boost = TGChannelsDict(raw);
		if (!boost)
			continue;
		NSDictionary *source = TGChannelsDict(boost[@"source"]);
		NSString *sourceType = TGChannelsString(source[@"@type"]);
		NSString *kind = @"premium";
		if ([sourceType isEqualToString:@"chatBoostSourceGiftCode"])
			kind = @"gift_code";
		else if ([sourceType isEqualToString:@"chatBoostSourceGiveaway"])
			kind = @"giveaway";
		NSNumber *userId = TGChannelsNumber(source[@"user_id"]);
		[out addObject:@{
			@"id" : TGChannelsString(boost[@"id"]),
			@"count" : TGChannelsNumber(boost[@"count"]),
			@"source" : kind,
			@"user_id" : userId,
			@"name" : [self nameForUserId:[userId longLongValue]] ?: @"",
			@"gift_code" : TGChannelsString(source[@"gift_code"]),
			@"star_count" : TGChannelsNumber(source[@"star_count"]),
			@"giveaway_message_id" : TGChannelsNumber(source[@"giveaway_message_id"]),
			@"is_unclaimed" : TGChannelsNumber(source[@"is_unclaimed"]),
			@"start_date" : TGChannelsNumber(boost[@"start_date"]),
			@"expiration_date" : TGChannelsNumber(boost[@"expiration_date"]),
		}];
	}
	return out;
}

- (void)boostsForChat:(int64_t)chatId
		onlyGiftCodes:(BOOL)onlyGiftCodes
			   offset:(NSString *)offset
				limit:(NSInteger)limit
		   completion:(void (^)(NSArray *boosts, NSString *nextOffset, NSInteger totalCount, TDError *error))completion {
	NSString *from = [offset isKindOfClass:NSString.class] ? offset : @"";
	[self sendFunction:[[TDGetChatBoosts alloc] initWithChatId:chatId
												 onlyGiftCodes:onlyGiftCodes
														offset:from
														 limit:(int32_t)(limit > 0 ? limit : 50)]
		typedCompletion:^(TDFoundChatBoosts *result, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, nil, 0, error);
				return;
			}
			completion([self tgch_flattenBoosts:result.rawJSON], result.nextOffset, result.totalCount, nil);
		}];
}

- (void)boostLevelFeaturesForChannel:(BOOL)isChannel
							   level:(NSInteger)level
						  completion:(void (^)(NSDictionary *features, TDError *error))completion {
	[self sendFunction:[[TDGetChatBoostLevelFeatures alloc] initWithIsChannel:isChannel level:(int32_t)level]
		typedCompletion:^(TDChatBoostLevelFeatures *result, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			completion(TGChannelsFlattenLevelFeatures(result.rawJSON), nil);
		}];
}

- (void)boostLevelFeatureTableForChannel:(BOOL)isChannel
							  completion:(void (^)(NSArray *levels, NSDictionary *minimums, TDError *error))completion {
	[self sendFunction:[[TDGetChatBoostFeatures alloc] initWithIsChannel:isChannel]
		typedCompletion:^(TDChatBoostFeatures *result, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, nil, error);
				return;
			}
			NSDictionary *json = result.rawJSON;
			NSMutableArray *levels = [NSMutableArray array];
			for (id raw in TGChannelsArray(json[@"features"]) ?: @[]) {
				NSDictionary *flat = TGChannelsFlattenLevelFeatures(TGChannelsDict(raw));
				if (flat)
					[levels addObject:flat];
			}
			NSMutableDictionary *minimums = [NSMutableDictionary dictionary];
			NSArray *keys = @[ @"min_profile_background_custom_emoji_boost_level",
				@"min_background_custom_emoji_boost_level",
				@"min_emoji_status_boost_level",
				@"min_chat_theme_background_boost_level",
				@"min_custom_background_boost_level",
				@"min_custom_emoji_sticker_set_boost_level",
				@"min_automatic_translation_boost_level",
				@"min_speech_recognition_boost_level" ];
			for (NSString *key in keys)
				minimums[key] = TGChannelsNumber(json[key]);
			completion(levels, minimums, nil);
		}];
}

#pragma mark - similar channels

- (void)similarChatsForChat:(int64_t)chatId
				 completion:(void (^)(NSArray *chats, NSInteger totalCount, TDError *error))completion {
	[self sendFunction:[[TDGetChatSimilarChats alloc] initWithChatId:chatId]
		typedCompletion:^(TDChats *result, TDError *error) {
			if (error) {
				if (completion)
					completion(nil, 0, error);
				return;
			}
			NSArray<NSNumber *> *ids = result.chatIds;
			NSInteger total = result.totalCount;
			if (!ids.count) {
				if (completion)
					completion(@[], total, nil);
				return;
			}
			NSMutableArray *chats = [NSMutableArray arrayWithCapacity:ids.count];
			for (NSUInteger i = 0; i < ids.count; i++)
				[chats addObject:[NSNull null]];
			__block NSUInteger remaining = ids.count;
			__block TDError *firstError = nil;
			for (NSUInteger i = 0; i < ids.count; i++) {
				NSUInteger index = i;
				[self sendFunction:[[TDGetChat alloc] initWithChatId:ids[i].longLongValue]
					typedCompletion:^(TDChat *chat, TDError *chatError) {
						if (chatError)
							firstError = firstError ?: chatError;
						else
							chats[index] = TGChannelsSimilarChatEntry(chat);
						if (--remaining > 0 || !completion)
							return;
						if (firstError) {
							completion(@[], total, firstError);
							return;
						}
						completion(chats, total > 0 ? total : (NSInteger)chats.count, nil);
					}];
			}
		}];
}

- (void)openSimilarChat:(int64_t)openedChatId fromChat:(int64_t)chatId {
	[self sendFunction:[[TDOpenChatSimilarChat alloc] initWithChatId:chatId openedChatId:openedChatId]
		typedCompletion:nil];
}

@end
