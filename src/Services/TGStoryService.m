#import "TDLib.h"
#import "TGClient.h"
#import "TGClient+TDSenders.h"
#import "TGMessageService.h"
#import "TGNotificationCatalog.h"
#import "TGStoryDerivation.h"
#import "TGStoryService.h"
#import "TGStrings.h"

static TDError *TGStoryRequestFailure(void) {
	return [[TDError alloc] initWithCode:500 message:TGStr_Error_RequestDidNotFinish()];
}

static TDError *TGStoryPostFailure(NSString *message) {
	return [[TDError alloc] initWithCode:500 message:message];
}

static void TGStoryAlbumCompletion(TDStoryAlbum *album, TDError *error, void (^completion)(TDStoryAlbum *album, TDError *error)) {
	if (error != nil) {
		completion(nil, error);
		return;
	}
	if (album == nil || album.identifier == 0) {
		completion(nil, TGStoryRequestFailure());
		return;
	}
	completion(album, nil);
}

static void TGStoryReadCompletion(TDStory *story, TDError *error, void (^completion)(TDStory *story, TDError *error)) {
	if (error != nil) {
		completion(nil, error);
		return;
	}
	if (story == nil) {
		completion(nil, TGStoryRequestFailure());
		return;
	}
	completion(story, nil);
}

static NSMutableArray *TGStoryPostWatchers(void) {
	static NSMutableArray *watchers = nil;
	static dispatch_once_t once;
	dispatch_once(&once, ^{ watchers = [[NSMutableArray alloc] init]; });
	return watchers;
}

@interface TGStoryPostWatcher : NSObject

+ (void)watchChat:(int64_t)chatId
		  storyId:(NSInteger)storyId
			 path:(NSString *)path
		 progress:(void (^)(float fraction))progress
	   completion:(void (^)(TDStory *story, TDError *error))completion;

+ (void)cancelAll;

@end

@implementation TGStoryPostWatcher {
	int64_t _chatId;
	NSInteger _storyId;
	NSString *_path;
	void (^_progress)(float);
	void (^_completion)(TDStory *, TDError *);
	NSTimer *_deadline;
	BOOL _finished;
	id _storyUpdateObserverToken;
}

+ (void)watchChat:(int64_t)chatId
		  storyId:(NSInteger)storyId
			 path:(NSString *)path
		 progress:(void (^)(float))progress
	   completion:(void (^)(TDStory *, TDError *))completion {
	TGStoryPostWatcher *watcher = [[TGStoryPostWatcher alloc] init];
	watcher->_chatId = chatId;
	watcher->_storyId = storyId;
	watcher->_path = [path copy];
	watcher->_progress = [progress copy];
	watcher->_completion = [completion copy];
	[TGStoryPostWatchers() addObject:watcher];
	__weak TGStoryPostWatcher *weakWatcher = watcher;
	watcher->_storyUpdateObserverToken = [TGStoryUpdate observe:^(TGStoryUpdatePayload *payload) {
		__strong TGStoryPostWatcher *strongWatcher = weakWatcher;
		if (!strongWatcher)
			return;
		[strongWatcher handleStoryUpdate:payload];
	}];
	[watcher armDeadline];
}

- (void)dealloc {
	[_deadline invalidate];
	[[NSNotificationCenter defaultCenter] removeObserver:self];
	if (_storyUpdateObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:_storyUpdateObserverToken];
}

- (void)armDeadline {
	[_deadline invalidate];
	_deadline = [NSTimer scheduledTimerWithTimeInterval:180.0
												 target:self
											   selector:@selector(deadlinePassed)
											   userInfo:nil
												repeats:NO];
}

- (void)deadlinePassed {
	_deadline = nil;
	[self finishWithStory:nil
					error:TGStoryPostFailure(TGStr_Story_PostError_UploadStalled())];
}

- (void)finishWithStory:(TDStory *)story error:(TDError *)error {
	if (_finished)
		return;
	_finished = YES;
	if (story == nil && error == nil)
		error = TGStoryRequestFailure();
	[_deadline invalidate];
	_deadline = nil;
	[[NSNotificationCenter defaultCenter] removeObserver:self];
	if (_storyUpdateObserverToken) {
		[[NSNotificationCenter defaultCenter] removeObserver:_storyUpdateObserverToken];
		_storyUpdateObserverToken = nil;
	}

	void (^completion)(TDStory *, TDError *) = _completion;
	_completion = nil;
	_progress = nil;
	if (completion)
		completion(story, error);
	[TGStoryPostWatchers() removeObject:self];
}

- (void)applyFileUpdate:(TDFile *)file {
	if (!_progress || !_path.length)
		return;
	NSString *local = file.local.path;
	if (![local isEqualToString:_path] &&
		![local.lastPathComponent isEqualToString:_path.lastPathComponent])
		return;

	TDRemoteFile *remote = file.remote;
	double total = file.expectedSize;
	if (total <= 0)
		total = file.size;
	double sent = remote.uploadedSize;

	float fraction = 0.0f;
	if (remote.isUploadingCompleted)
		fraction = 1.0f;
	else if (total > 0)
		fraction = (float)(sent / total);
	if (fraction < 0.0f)
		fraction = 0.0f;
	if (fraction > 1.0f)
		fraction = 1.0f;

	[self armDeadline];
	_progress(fraction);
}

- (void)handleStoryUpdate:(TGStoryUpdatePayload *)payload {
	TDUpdate *update = payload.update;
	TDUpdateKind kind = update.kind;

	if (kind == TDUpdateKindUpdateFile) {
		[self applyFileUpdate:((TDUpdateFile *)update).file];
		return;
	}

	if (kind == TDUpdateKindUpdateStoryPostSucceeded) {
		TDUpdateStoryPostSucceeded *succeeded = (TDUpdateStoryPostSucceeded *)update;
		if (succeeded.oldStoryId != _storyId)
			return;
		if (_progress)
			_progress(1.0f);
		[self finishWithStory:succeeded.story error:nil];
		return;
	}

	if (kind == TDUpdateKindUpdateStoryPostFailed) {
		TDUpdateStoryPostFailed *failed = (TDUpdateStoryPostFailed *)update;
		if (failed.story.identifier != _storyId)
			return;
		NSString *text = TGStoryErrorText(failed.error.message);
		TDCanPostStoryResult *canPost = failed.errorType;
		if (canPost && canPost.kind != TDCanPostStoryResultKindCanPostStoryResultOk)
			text = TGStoryLimitReason(canPost.typeName);
		[self finishWithStory:nil error:TGStoryPostFailure(text)];
		return;
	}

	if (kind == TDUpdateKindUpdateStoryDeleted) {
		TDUpdateStoryDeleted *deleted = (TDUpdateStoryDeleted *)update;
		if (deleted.storyId != _storyId || deleted.storyPosterChatId != _chatId)
			return;
		[self finishWithStory:nil error:TGStoryPostFailure(TGStr_Story_PostError_Cancelled())];
		return;
	}

	if (kind == TDUpdateKindUpdateStory) {
		TDStory *story = ((TDUpdateStory *)update).story;
		if (story.identifier != _storyId || story.posterChatId != _chatId)
			return;
		if (!story.isBeingPosted)
			[self finishWithStory:story error:nil];
	}
}

+ (void)cancelAll {
	NSArray *watchers = [TGStoryPostWatchers() copy];
	for (TGStoryPostWatcher *watcher in watchers)
		[watcher finishWithStory:nil error:TGStoryPostFailure(TGStr_Story_PostError_AccountSwitched())];
}

@end

@interface TGStoryService ()

+ (void)postStoryContent:(TDInputStoryContent *)content
					path:(NSString *)path
				  asChat:(int64_t)chatId
				 caption:(NSString *)caption
				 privacy:(TGStoryPrivacy)privacy
				 userIds:(NSArray *)userIds
			activePeriod:(NSInteger)activePeriod
				   areas:(NSArray<TDInputStoryArea *> *_Nullable)areas
			   toProfile:(BOOL)toProfile
				progress:(void (^_Nullable)(float fraction))progress
			  completion:(void (^)(TDStory *story, TDError *error))completion;

@end

@implementation TGStoryService

+ (void)resolveStoryLink:(NSString *)link completion:(void (^)(int64_t chatId, NSInteger storyId, TDError *_Nullable error))completion {
	if (!link.length) {
		completion(0, 0, TGStoryRequestFailure());
		return;
	}
	[self internalLinkTypeWithLink:link completion:^(TDInternalLinkType *type, TDError *error) {
		if (error != nil) {
			completion(0, 0, error);
			return;
		}
		if (type.kind != TDInternalLinkTypeKindInternalLinkTypeStory) {
			completion(0, 0, TGStoryRequestFailure());
			return;
		}
		TDInternalLinkTypeStory *story = (TDInternalLinkTypeStory *)type;
		int32_t storyId = story.storyId;
		[self publicChatWithUsername:story.storyPosterUsername completion:^(TDChat *chat, TDError *chatError) {
			if (chatError != nil) {
				completion(0, 0, chatError);
				return;
			}
			if (chat == nil) {
				completion(0, 0, TGStoryRequestFailure());
				return;
			}
			completion(chat.identifier, storyId, nil);
		}];
	}];
}

+ (void)storyForMessageWithChatId:(int64_t)chatId messageId:(int64_t)messageId completion:(void (^)(TDStory *story, TDError *error))completion {
	[TGMessageService messageWithChatId:chatId messageId:messageId completion:^(TDMessage *message, TDError *messageError) {
		if (messageError != nil) {
			completion(nil, messageError);
			return;
		}
		if (![message.content isKindOfClass:[TDMessageStory class]]) {
			completion(nil, TGStoryRequestFailure());
			return;
		}
		TDMessageStory *content = (TDMessageStory *)message.content;
		[self storyWithPosterChatId:content.storyPosterChatId storyId:content.storyId completion:^(TDStory *story, TDError *storyError) {
			if (storyError != nil) {
				completion(nil, storyError);
				return;
			}
			if (story == nil) {
				completion(nil, TGStoryRequestFailure());
				return;
			}
			completion(story, nil);
		}];
	}];
}

+ (void)activeStoriesWithChatId:(int64_t)chatId completion:(void (^)(TDChatActiveStories *active, TDError *error))completion {
	[[TGClient shared] tdGetChatActiveStoriesWithChatId:chatId completion:^(TDChatActiveStories *active, TDError *error) {
		if (error != nil) {
			completion(nil, error);
			return;
		}
		if (active == nil || active.list == nil) {
			completion(nil, TGStoryRequestFailure());
			return;
		}
		completion(active, nil);
	}];
}

+ (void)postPhotoStoryAtPath:(NSString *)path
					  asChat:(int64_t)chatId
					 caption:(NSString *)caption
					 privacy:(TGStoryPrivacy)privacy
					 userIds:(NSArray *)userIds
				activePeriod:(NSInteger)activePeriod
					   areas:(NSArray<TDInputStoryArea *> *_Nullable)areas
				   toProfile:(BOOL)toProfile
					progress:(void (^_Nullable)(float fraction))progress
				  completion:(void (^)(TDStory *_Nullable story, TDError *_Nullable error))completion {
	[self postStoryContent:TGStoryPhotoInputContent(path)
					  path:path
					asChat:chatId
				   caption:caption
				   privacy:privacy
				   userIds:userIds
			  activePeriod:activePeriod
					 areas:areas
				 toProfile:toProfile
				  progress:progress
				completion:completion];
}

+ (void)postVideoStoryAtPath:(NSString *)path
					duration:(double)duration
					  asChat:(int64_t)chatId
					 caption:(NSString *)caption
					 privacy:(TGStoryPrivacy)privacy
					 userIds:(NSArray *)userIds
				activePeriod:(NSInteger)activePeriod
					   areas:(NSArray<TDInputStoryArea *> *_Nullable)areas
				   toProfile:(BOOL)toProfile
					progress:(void (^_Nullable)(float fraction))progress
				  completion:(void (^)(TDStory *_Nullable story, TDError *_Nullable error))completion {
	[self postStoryContent:TGStoryVideoInputContent(path, duration)
					  path:path
					asChat:chatId
				   caption:caption
				   privacy:privacy
				   userIds:userIds
			  activePeriod:activePeriod
					 areas:areas
				 toProfile:toProfile
				  progress:progress
				completion:completion];
}

+ (void)postStoryContent:(TDInputStoryContent *)content
					path:(NSString *)path
				  asChat:(int64_t)chatId
				 caption:(NSString *)caption
				 privacy:(TGStoryPrivacy)privacy
				 userIds:(NSArray *)userIds
			activePeriod:(NSInteger)activePeriod
				   areas:(NSArray<TDInputStoryArea *> *_Nullable)areas
			   toProfile:(BOOL)toProfile
				progress:(void (^_Nullable)(float fraction))progress
			  completion:(void (^)(TDStory *story, TDError *error))completion {
	if (!path.length || !content) {
		completion(nil, TGStoryPostFailure(TGStr_Story_PostError_NothingToPost()));
		return;
	}
	if (![[NSFileManager defaultManager] fileExistsAtPath:path]) {
		completion(nil, TGStoryPostFailure(TGStr_Story_PostError_FileMissing()));
		return;
	}
	if (activePeriod != TGStoryPeriodSixHours && activePeriod != TGStoryPeriodTwelveHours &&
		activePeriod != TGStoryPeriodDay && activePeriod != TGStoryPeriodTwoDays) {
		completion(nil, TGStoryPostFailure(TGStr_Story_PostError_NotAccepted()));
		return;
	}
	int32_t period = (int32_t)activePeriod;

	if (progress)
		progress(0.0f);

	[[TGClient shared] tdPostStoryWithChatId:chatId
									 content:content
									   areas:[[TDInputStoryAreas alloc] initWithAreas:areas ?: @[]]
									 caption:[[TDFormattedText alloc] initWithText:caption entities:@[]]
											music:nil
							 privacySettings:TGStoryPrivacySettingsFor(privacy, userIds)
									albumIds:@[]
								activePeriod:period
							 fromStoryFullId:nil
						  isPostedToChatPage:toProfile
							  protectContent:NO
								  completion:^(TDStory *temporary, TDError *error) {
		if (error != nil) {
			completion(nil, error);
			return;
		}
		if (temporary == nil || temporary.identifier == 0) {
			completion(nil, TGStoryPostFailure(TGStr_Story_PostError_NotAccepted()));
			return;
		}
		if (!temporary.isBeingPosted) {
			if (progress)
				progress(1.0f);
			completion(temporary, nil);
			return;
		}
		[TGStoryPostWatcher watchChat:chatId
							  storyId:temporary.identifier
								 path:path
							 progress:progress
						   completion:completion];
	}];
}

+ (void)cancelStoryPostsForAccountSwitch {
	[TGStoryPostWatcher cancelAll];
}

+ (void)repostStory:(NSInteger)storyId fromChat:(int64_t)fromChatId asChat:(int64_t)chatId caption:(NSString *)caption privacy:(TGStoryPrivacy)privacy completion:(void (^)(TDStory *story, TDError *error))completion {
	[self storyWithPosterChatId:fromChatId storyId:storyId completion:^(TDStory *source, TDError *sourceError) {
		if (sourceError != nil) {
			completion(nil, sourceError);
			return;
		}
		if (source == nil) {
			completion(nil, TGStoryRequestFailure());
			return;
		}
		TDInputStoryContent *content = TGStoryRepostInputContent(source);
		if (content == nil) {
			completion(nil, TGStoryPostFailure(TGStr_Story_PostError_RepostUnavailable()));
			return;
		}
		[[TGClient shared] tdPostStoryWithChatId:chatId
										 content:content
										   areas:[[TDInputStoryAreas alloc] initWithAreas:@[]]
										 caption:[[TDFormattedText alloc] initWithText:caption entities:@[]]
												music:nil
								 privacySettings:TGStoryPrivacySettingsFor(privacy, nil)
										albumIds:@[]
									activePeriod:TGStoryPeriodDay
								 fromStoryFullId:[[TDStoryFullId alloc] initWithPosterChatId:fromChatId storyId:(int32_t)storyId]
							  isPostedToChatPage:NO
								  protectContent:NO
									  completion:^(TDStory *story, TDError *error) {
			if (error != nil) {
				completion(nil, error);
				return;
			}
			if (story == nil || story.identifier == 0) {
				completion(nil, TGStoryPostFailure(TGStr_Story_PostError_NotAccepted()));
				return;
			}
			completion(story, nil);
		}];
	}];
}

+ (void)reportStoryWithStoryPosterChatId:(int64_t)chatId storyId:(NSInteger)storyId optionId:(NSData *)optionId text:(NSString *)text completion:(void (^)(TDReportStoryResult *result, TDError *error))completion {
	if (optionId == nil) {
		completion(nil, TGStoryRequestFailure());
		return;
	}
	[[TGClient shared] tdReportStoryWithStoryPosterChatId:chatId storyId:(int32_t)storyId optionId:optionId text:text completion:^(TDReportStoryResult *result, TDError *error) {
		if (error != nil) {
			completion(nil, error);
			return;
		}
		if (result == nil) {
			completion(nil, TGStoryRequestFailure());
			return;
		}
		completion(result, nil);
	}];
}

+ (void)createStoryAlbumWithChatId:(int64_t)chatId name:(NSString *)name storyIds:(NSArray *)storyIds completion:(void (^)(TDStoryAlbum *album, TDError *error))completion {
	[[TGClient shared] tdCreateStoryAlbumWithStoryPosterChatId:chatId name:name storyIds:storyIds completion:^(TDStoryAlbum *album, TDError *error) {
		TGStoryAlbumCompletion(album, error, completion);
	}];
}

+ (void)setStoryAlbumNameWithChatId:(int64_t)chatId storyAlbumId:(NSInteger)storyAlbumId name:(NSString *)name completion:(void (^)(TDStoryAlbum *album, TDError *error))completion {
	[[TGClient shared] tdSetStoryAlbumNameWithChatId:chatId storyAlbumId:(int32_t)storyAlbumId name:name completion:^(TDStoryAlbum *album, TDError *error) {
		TGStoryAlbumCompletion(album, error, completion);
	}];
}

+ (void)addStoryAlbumStoriesWithChatId:(int64_t)chatId storyAlbumId:(NSInteger)storyAlbumId storyIds:(NSArray *)storyIds completion:(void (^)(TDStoryAlbum *album, TDError *error))completion {
	[[TGClient shared] tdAddStoryAlbumStoriesWithChatId:chatId storyAlbumId:(int32_t)storyAlbumId storyIds:storyIds completion:^(TDStoryAlbum *album, TDError *error) {
		TGStoryAlbumCompletion(album, error, completion);
	}];
}

+ (void)removeStoryAlbumStoriesWithChatId:(int64_t)chatId storyAlbumId:(NSInteger)storyAlbumId storyIds:(NSArray *)storyIds completion:(void (^)(TDStoryAlbum *album, TDError *error))completion {
	[[TGClient shared] tdRemoveStoryAlbumStoriesWithChatId:chatId storyAlbumId:(int32_t)storyAlbumId storyIds:storyIds completion:^(TDStoryAlbum *album, TDError *error) {
		TGStoryAlbumCompletion(album, error, completion);
	}];
}

+ (void)reorderStoryAlbumStoriesWithChatId:(int64_t)chatId storyAlbumId:(NSInteger)storyAlbumId storyIds:(NSArray *)storyIds completion:(void (^)(TDStoryAlbum *album, TDError *error))completion {
	[[TGClient shared] tdReorderStoryAlbumStoriesWithChatId:chatId storyAlbumId:(int32_t)storyAlbumId storyIds:storyIds completion:^(TDStoryAlbum *album, TDError *error) {
		TGStoryAlbumCompletion(album, error, completion);
	}];
}

+ (void)reactToStoryWithStoryPosterChatId:(int64_t)chatId storyId:(NSInteger)storyId reactionType:(TDReactionType *)reactionType updateRecentReactions:(BOOL)updateRecentReactions completion:(void (^)(TDStory *story, TDError *error))completion {
	[self setStoryReactionWithStoryPosterChatId:chatId storyId:(int32_t)storyId reactionType:reactionType updateRecentReactions:updateRecentReactions completion:^(__unused TDOk *ok, TDError *error) {
		if (error != nil) {
			completion(nil, error);
			return;
		}
		[self storyWithPosterChatId:chatId storyId:(int32_t)storyId completion:^(TDStory *story, TDError *readError) {
			TGStoryReadCompletion(story, readError, completion);
		}];
	}];
}

+ (void)updateStoryIsPostedToChatPageWithStoryPosterChatId:(int64_t)chatId storyId:(NSInteger)storyId isPostedToChatPage:(BOOL)isPostedToChatPage completion:(void (^)(TDStory *story, TDError *error))completion {
	[self setStoryIsPostedToChatPageWithStoryPosterChatId:chatId storyId:(int32_t)storyId isPostedToChatPage:isPostedToChatPage completion:^(__unused TDOk *ok, TDError *error) {
		if (error != nil) {
			completion(nil, error);
			return;
		}
		[self storyWithPosterChatId:chatId storyId:(int32_t)storyId completion:^(TDStory *story, TDError *readError) {
			TGStoryReadCompletion(story, readError, completion);
		}];
	}];
}

+ (void)replaceStoryPhotoAndReadWithStoryPosterChatId:(int64_t)chatId storyId:(NSInteger)storyId photoPath:(NSString *)photoPath caption:(NSString *)caption completion:(void (^)(TDStory *story, TDError *error))completion {
	[self editStory:storyId inChat:chatId photoPath:photoPath caption:caption completion:^(TDError *error) {
		if (error != nil) {
			completion(nil, error);
			return;
		}
		[self storyWithPosterChatId:chatId storyId:(int32_t)storyId completion:^(TDStory *story, TDError *readError) {
			TGStoryReadCompletion(story, readError, completion);
		}];
	}];
}

@end
