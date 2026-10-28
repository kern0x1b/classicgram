#import "TGReactionNotificationDraft.h"
#import "TDReactionNotificationSettings.h"
#import "TDReactionNotificationSourceAll.h"
#import "TDReactionNotificationSourceContacts.h"
#import "TDReactionNotificationSourceNone.h"

static TDReactionNotificationSource *TGReactionNotificationSourceObject(TDReactionNotificationSourceKind kind) {
	switch (kind) {
		case TDReactionNotificationSourceKindReactionNotificationSourceAll:
			return [[TDReactionNotificationSourceAll alloc] init];
		case TDReactionNotificationSourceKindReactionNotificationSourceContacts:
			return [[TDReactionNotificationSourceContacts alloc] init];
		case TDReactionNotificationSourceKindReactionNotificationSourceNone:
			return [[TDReactionNotificationSourceNone alloc] init];
		case TDReactionNotificationSourceKindUnknown:
			return nil;
	}
}

@implementation TGReactionNotificationDraft

+ (instancetype)initialState {
	TGReactionNotificationDraft *draft = [[TGReactionNotificationDraft alloc] init];
	draft.messageSource = TDReactionNotificationSourceKindReactionNotificationSourceContacts;
	draft.storySource = TDReactionNotificationSourceKindReactionNotificationSourceContacts;
	draft.pollVoteSource = TDReactionNotificationSourceKindReactionNotificationSourceContacts;
	draft.soundId = 0;
	draft.showPreview = YES;
	return draft;
}

+ (instancetype)draftFromSettings:(TDReactionNotificationSettings *)settings {
	if (!settings)
		return nil;
	TGReactionNotificationDraft *draft = [[TGReactionNotificationDraft alloc] init];
	draft.messageSource = settings.messageReactionSource.kind;
	draft.storySource = settings.storyReactionSource.kind;
	draft.pollVoteSource = settings.pollVoteSource.kind;
	draft.soundId = settings.soundId;
	draft.showPreview = settings.showPreview;
	return draft;
}

+ (NSString *)nameForSourceKind:(TDReactionNotificationSourceKind)kind {
	switch (kind) {
		case TDReactionNotificationSourceKindReactionNotificationSourceAll:
			return @"all";
		case TDReactionNotificationSourceKindReactionNotificationSourceContacts:
			return @"contacts";
		case TDReactionNotificationSourceKindReactionNotificationSourceNone:
			return @"none";
		case TDReactionNotificationSourceKindUnknown:
			return nil;
	}
}

+ (TDReactionNotificationSourceKind)sourceKindForName:(NSString *)name {
	if ([name isEqualToString:@"all"])
		return TDReactionNotificationSourceKindReactionNotificationSourceAll;
	if ([name isEqualToString:@"contacts"])
		return TDReactionNotificationSourceKindReactionNotificationSourceContacts;
	if ([name isEqualToString:@"none"])
		return TDReactionNotificationSourceKindReactionNotificationSourceNone;
	return TDReactionNotificationSourceKindUnknown;
}

- (TDReactionNotificationSettings *)settings {
	return [[TDReactionNotificationSettings alloc] initWithMessageReactionSource:TGReactionNotificationSourceObject(self.messageSource)
		storyReactionSource:TGReactionNotificationSourceObject(self.storySource)
		pollVoteSource:TGReactionNotificationSourceObject(self.pollVoteSource)
		soundId:self.soundId
		showPreview:self.showPreview];
}

@end
