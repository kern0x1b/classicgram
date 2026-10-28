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
#import "TDChatStatisticsAdministratorActionsInfo.h"
#import "TDChatStatisticsChannel.h"
#import "TDChatStatisticsInteractionInfo.h"
#import "TDChatStatisticsInviterInfo.h"
#import "TDChatStatisticsMessageSenderInfo.h"
#import "TDChatStatisticsObjectTypeMessage.h"
#import "TDChatStatisticsObjectTypeStory.h"
#import "TDChatStatisticsSupergroup.h"
#import "TDDateRange.h"
#import "TDStatisticalGraph.h"
#import "TDStatisticalGraphError.h"
#import "TDMessageStatistics.h"
#import "TDPollVoteStatistics.h"
#import "TDChatBoostStatus.h"
#import "TDChatBoostSlots.h"
#import "TDChatBoostLink.h"
#import "TDChatBoostLinkInfo.h"
#import "TDChatBoost.h"
#import "TDChatBoostSourceGiftCode.h"
#import "TDChatBoostSourceGiveaway.h"
#import "TDChatBoostSourcePremium.h"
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
			NSMutableDictionary *out = [NSMutableDictionary dictionary];
			out[@"kind"] = isChannel ? @"channel" : @"supergroup";

			TDDateRange *period = isChannel ? ((TDChatStatisticsChannel *)result).period : ((TDChatStatisticsSupergroup *)result).period;
			if (period)
				out[@"period"] = @{@"start_date" : @(period.startDate), @"end_date" : @(period.endDate)};

			NSMutableArray *values = [NSMutableArray array];
			NSMutableArray *graphs = [NSMutableArray array];
			if (isChannel) {
				TDChatStatisticsChannel *channel = (TDChatStatisticsChannel *)result;
				TGChannelsAddValue(values, @"member_count", TGStr_Stats_Followers(), channel.memberCount);
				TGChannelsAddValue(values, @"mean_message_view_count", TGStr_Stats_MeanViews(), channel.meanMessageViewCount);
				TGChannelsAddValue(values, @"mean_message_share_count", TGStr_Stats_MeanShares(), channel.meanMessageShareCount);
				TGChannelsAddValue(values, @"mean_message_reaction_count", TGStr_Stats_MeanReactions(), channel.meanMessageReactionCount);
				TGChannelsAddValue(values, @"mean_story_view_count", TGStr_Stats_MeanStoryViews(), channel.meanStoryViewCount);
				TGChannelsAddValue(values, @"mean_story_share_count", TGStr_Stats_MeanStoryShares(), channel.meanStoryShareCount);
				TGChannelsAddValue(values, @"mean_story_reaction_count", TGStr_Stats_MeanStoryReactions(), channel.meanStoryReactionCount);
				[values addObject:@{
					@"key" : @"enabled_notifications_percentage",
					@"title" : TGStr_Stats_Notifications(),
					@"value" : @(channel.enabledNotificationsPercentage),
					@"previous" : @(0),
					@"growth" : @(0)
				}];
				TGChannelsAddGraph(graphs, @"member_count_graph", TGStr_Stats_Growth(), channel.memberCountGraph);
				TGChannelsAddGraph(graphs, @"join_graph", TGStr_Stats_Followers(), channel.joinGraph);
				TGChannelsAddGraph(graphs, @"mute_graph", TGStr_Stats_Notifications(), channel.muteGraph);
				TGChannelsAddGraph(graphs, @"view_count_by_hour_graph", TGStr_Stats_ViewsByHour(), channel.viewCountByHourGraph);
				TGChannelsAddGraph(graphs, @"view_count_by_source_graph", TGStr_Stats_ViewsBySource(), channel.viewCountBySourceGraph);
				TGChannelsAddGraph(graphs, @"join_by_source_graph", TGStr_Stats_NewFollowersBySource(), channel.joinBySourceGraph);
				TGChannelsAddGraph(graphs, @"language_graph", TGStr_Stats_Languages(), channel.languageGraph);
				TGChannelsAddGraph(graphs, @"message_interaction_graph", TGStr_Stats_Interactions(), channel.messageInteractionGraph);
				TGChannelsAddGraph(graphs, @"message_reaction_graph", TGStr_Stats_Reactions(), channel.messageReactionGraph);
				TGChannelsAddGraph(graphs, @"story_interaction_graph", TGStr_Stats_StoryInteractions(), channel.storyInteractionGraph);
				TGChannelsAddGraph(graphs, @"story_reaction_graph", TGStr_Stats_StoryReactions(), channel.storyReactionGraph);
				TGChannelsAddGraph(graphs, @"instant_view_interaction_graph", TGStr_Stats_InstantViewInteractions(), channel.instantViewInteractionGraph);

				NSMutableArray *recent = [NSMutableArray array];
				for (TDChatStatisticsInteractionInfo *info in channel.recentInteractions) {
					NSNumber *messageId = @(0);
					NSNumber *storyId = @(0);
					if ([info.objectType isKindOfClass:TDChatStatisticsObjectTypeMessage.class])
						messageId = @(((TDChatStatisticsObjectTypeMessage *)info.objectType).messageId);
					if ([info.objectType isKindOfClass:TDChatStatisticsObjectTypeStory.class])
						storyId = @(((TDChatStatisticsObjectTypeStory *)info.objectType).storyId);
					[recent addObject:@{
						@"message_id" : messageId,
						@"story_id" : storyId,
						@"view_count" : @(info.viewCount),
						@"forward_count" : @(info.forwardCount),
						@"reaction_count" : @(info.reactionCount)
					}];
				}
				out[@"recent_interactions"] = recent;
			} else {
				TDChatStatisticsSupergroup *supergroup = (TDChatStatisticsSupergroup *)result;
				TGChannelsAddValue(values, @"member_count", TGStr_Stats_Members(), supergroup.memberCount);
				TGChannelsAddValue(values, @"message_count", TGStr_Stats_Messages(), supergroup.messageCount);
				TGChannelsAddValue(values, @"viewer_count", TGStr_Stats_ViewingMembers(), supergroup.viewerCount);
				TGChannelsAddValue(values, @"sender_count", TGStr_Stats_PostingMembers(), supergroup.senderCount);
				TGChannelsAddGraph(graphs, @"member_count_graph", TGStr_Stats_Growth(), supergroup.memberCountGraph);
				TGChannelsAddGraph(graphs, @"join_graph", TGStr_Stats_NewMembers(), supergroup.joinGraph);
				TGChannelsAddGraph(graphs, @"join_by_source_graph", TGStr_Stats_NewMembersBySource(), supergroup.joinBySourceGraph);
				TGChannelsAddGraph(graphs, @"language_graph", TGStr_Stats_Languages(), supergroup.languageGraph);
				TGChannelsAddGraph(graphs, @"message_content_graph", TGStr_Stats_Messages(), supergroup.messageContentGraph);
				TGChannelsAddGraph(graphs, @"action_graph", TGStr_Stats_Actions(), supergroup.actionGraph);
				TGChannelsAddGraph(graphs, @"day_graph", TGStr_Stats_TimeOfDay(), supergroup.dayGraph);
				TGChannelsAddGraph(graphs, @"week_graph", TGStr_Stats_DayOfWeek(), supergroup.weekGraph);

				NSMutableArray *senders = [NSMutableArray array];
				for (TDChatStatisticsMessageSenderInfo *info in supergroup.topSenders) {
					[senders addObject:@{
						@"user_id" : @(info.userId),
						@"name" : [self nameForUserId:info.userId] ?: @"",
						@"sent_message_count" : @(info.sentMessageCount),
						@"average_character_count" : @(info.averageCharacterCount)
					}];
				}
				out[@"top_senders"] = senders;

				NSMutableArray *admins = [NSMutableArray array];
				for (TDChatStatisticsAdministratorActionsInfo *info in supergroup.topAdministrators) {
					[admins addObject:@{
						@"user_id" : @(info.userId),
						@"name" : [self nameForUserId:info.userId] ?: @"",
						@"deleted_message_count" : @(info.deletedMessageCount),
						@"banned_user_count" : @(info.bannedUserCount),
						@"restricted_user_count" : @(info.restrictedUserCount)
					}];
				}
				out[@"top_administrators"] = admins;

				NSMutableArray *inviters = [NSMutableArray array];
				for (TDChatStatisticsInviterInfo *info in supergroup.topInviters) {
					[inviters addObject:@{
						@"user_id" : @(info.userId),
						@"name" : [self nameForUserId:info.userId] ?: @"",
						@"added_member_count" : @(info.addedMemberCount)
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
			completion(TGChannelsGraph(@"graph", @"", result), nil);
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
			TGChannelsAddGraph(graphs, @"message_interaction_graph", TGStr_Stats_Interactions(), result.messageInteractionGraph);
			TGChannelsAddGraph(graphs, @"message_reaction_graph", TGStr_Stats_Reactions(), result.messageReactionGraph);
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
			NSDictionary *graph = TGChannelsGraph(@"vote_graph", TGStr_Stats_VotesOverTime(), result.voteGraph);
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
			NSArray *applied = result.appliedSlotIds ?: @[];
			completion(@{
				@"boost_url" : result.boostUrl ?: @"",
				@"level" : @(result.level),
				@"boost_count" : @(result.boostCount),
				@"gift_code_boost_count" : @(result.giftCodeBoostCount),
				@"current_level_boost_count" : @(result.currentLevelBoostCount),
				@"next_level_boost_count" : @(result.nextLevelBoostCount),
				@"premium_member_count" : @(result.premiumMemberCount),
				@"premium_member_percentage" : @(result.premiumMemberPercentage),
				@"applied_slot_ids" : applied,
				@"is_boosted" : @(applied.count > 0),
				@"prepaid_giveaways" : TGChannelsFlattenPrepaidGiveaways(result.prepaidGiveaways),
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
			completion(TGChannelsFlattenBoostSlots(result.slots, [[NSDate date] timeIntervalSince1970]), nil);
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
			completion(TGChannelsFlattenBoostSlots(result.slots, [[NSDate date] timeIntervalSince1970]), nil);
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

- (NSArray *)tgch_flattenBoosts:(NSArray<TDChatBoost *> *)boosts {
	NSMutableArray *out = [NSMutableArray array];
	for (TDChatBoost *boost in boosts) {
		TDChatBoostSource *source = boost.source;
		NSString *kind = @"premium";
		int64_t userId = 0;
		NSString *giftCode = @"";
		int64_t starCount = 0;
		int64_t giveawayMessageId = 0;
		BOOL isUnclaimed = NO;
		if ([source isKindOfClass:TDChatBoostSourceGiftCode.class]) {
			kind = @"gift_code";
			userId = ((TDChatBoostSourceGiftCode *)source).userId;
			giftCode = ((TDChatBoostSourceGiftCode *)source).giftCode ?: @"";
		} else if ([source isKindOfClass:TDChatBoostSourceGiveaway.class]) {
			TDChatBoostSourceGiveaway *giveaway = (TDChatBoostSourceGiveaway *)source;
			kind = @"giveaway";
			userId = giveaway.userId;
			giftCode = giveaway.giftCode ?: @"";
			starCount = giveaway.starCount;
			giveawayMessageId = giveaway.giveawayMessageId;
			isUnclaimed = giveaway.isUnclaimed;
		} else if ([source isKindOfClass:TDChatBoostSourcePremium.class]) {
			userId = ((TDChatBoostSourcePremium *)source).userId;
		}
		[out addObject:@{
			@"id" : boost.identifier ?: @"",
			@"count" : @(boost.count),
			@"source" : kind,
			@"user_id" : @(userId),
			@"name" : [self nameForUserId:userId] ?: @"",
			@"gift_code" : giftCode,
			@"star_count" : @(starCount),
			@"giveaway_message_id" : @(giveawayMessageId),
			@"is_unclaimed" : @(isUnclaimed),
			@"start_date" : @(boost.startDate),
			@"expiration_date" : @(boost.expirationDate),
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
			completion([self tgch_flattenBoosts:result.boosts], result.nextOffset, result.totalCount, nil);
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
			completion(TGChannelsFlattenLevelFeatures(result), nil);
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
			NSMutableArray *levels = [NSMutableArray array];
			for (TDChatBoostLevelFeatures *level in result.features)
				[levels addObject:TGChannelsFlattenLevelFeatures(level)];
			NSDictionary *minimums = @{
				@"min_profile_background_custom_emoji_boost_level" : @(result.minProfileBackgroundCustomEmojiBoostLevel),
				@"min_background_custom_emoji_boost_level" : @(result.minBackgroundCustomEmojiBoostLevel),
				@"min_emoji_status_boost_level" : @(result.minEmojiStatusBoostLevel),
				@"min_chat_theme_background_boost_level" : @(result.minChatThemeBackgroundBoostLevel),
				@"min_custom_background_boost_level" : @(result.minCustomBackgroundBoostLevel),
				@"min_custom_emoji_sticker_set_boost_level" : @(result.minCustomEmojiStickerSetBoostLevel),
				@"min_automatic_translation_boost_level" : @(result.minAutomaticTranslationBoostLevel),
				@"min_speech_recognition_boost_level" : @(result.minSpeechRecognitionBoostLevel),
			};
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
