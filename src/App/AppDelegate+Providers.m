#import "AppDelegate+Private.h"
#import "RootViewController.h"
#import "TGCall.h"
#import "TGCapabilities.h"
#import "TGCustomEmojiCache.h"
#import "TGMusicPlayerBar.h"
#import "TGMusicPlayerViewController.h"
#import "TGRichText.h"
#import "TGTheme.h"

@implementation AppDelegate (Providers)

- (void)installCrossLayerProviders {
	TGRichTextSetCustomEmojiImageProvider(^UIImage *(long long customEmojiId) {
		return TGCustomEmojiCachedImage(customEmojiId);
	});
	TGRichTextSetCustomEmojiImageRequester(^(long long customEmojiId) {
		TGCustomEmojiRequestImage(customEmojiId);
	});
	[TGCapabilities setVideoEncoderProbe:^BOOL {
		return [TGCall canSendVideo];
	}];
}

- (void)installMusicPlayerBarHooks {
	[TGMusicPlayerBar setHostProvider:^UIView * {
		UINavigationController *detail = [RootViewController detailNavigationController];
		if (detail && detail.isViewLoaded && detail.view.window)
			return detail.view;
		return nil;
	}];

	[TGMusicPlayerBar setFullPlayerPresenter:^{
		UIViewController *host = [UIApplication sharedApplication].keyWindow.rootViewController;
		while (host.presentedViewController)
			host = host.presentedViewController;
		if (!host)
			return;

		TGMusicPlayerViewController *screen = [[TGMusicPlayerViewController alloc] init];
		UINavigationController *navigation =
			[[UINavigationController alloc] initWithRootViewController:screen];
		[[TGTheme shared] styleNavigationBar:navigation.navigationBar];
		navigation.modalTransitionStyle = UIModalTransitionStyleCoverVertical;
		[host presentViewController:navigation animated:YES completion:nil];
	}];
}

@end
