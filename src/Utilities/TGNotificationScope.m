#import "TGNotificationScope.h"
#import "TDNotificationSettingsScopePrivateChats.h"
#import "TDNotificationSettingsScopeGroupChats.h"
#import "TDNotificationSettingsScopeChannelChats.h"

NSArray *TGNotificationScopeKinds(void) {
	return @[
		@(TDNotificationSettingsScopeKindNotificationSettingsScopePrivateChats),
		@(TDNotificationSettingsScopeKindNotificationSettingsScopeGroupChats),
		@(TDNotificationSettingsScopeKindNotificationSettingsScopeChannelChats),
	];
}

NSString *TGNotificationScopeName(TDNotificationSettingsScopeKind kind) {
	switch (kind) {
		case TDNotificationSettingsScopeKindNotificationSettingsScopePrivateChats:
			return @"private";
		case TDNotificationSettingsScopeKindNotificationSettingsScopeGroupChats:
			return @"groups";
		case TDNotificationSettingsScopeKindNotificationSettingsScopeChannelChats:
			return @"channels";
		case TDNotificationSettingsScopeKindUnknown:
			return @"unknown";
	}
	return @"unknown";
}

TDNotificationSettingsScope *TGNotificationScopeObject(TDNotificationSettingsScopeKind kind) {
	switch (kind) {
		case TDNotificationSettingsScopeKindNotificationSettingsScopePrivateChats:
			return [[TDNotificationSettingsScopePrivateChats alloc] init];
		case TDNotificationSettingsScopeKindNotificationSettingsScopeGroupChats:
			return [[TDNotificationSettingsScopeGroupChats alloc] init];
		case TDNotificationSettingsScopeKindNotificationSettingsScopeChannelChats:
			return [[TDNotificationSettingsScopeChannelChats alloc] init];
		case TDNotificationSettingsScopeKindUnknown:
			return nil;
	}
	return nil;
}
