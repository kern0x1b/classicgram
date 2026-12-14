#import "TGMusicDecoder.h"
#import "TGVoiceDecoder.h"
#import "TGLazyFramework.h"
#import <AVFoundation/AVFoundation.h>

static BOOL TGMusicNeedsOpusDecode(NSString *path, NSString *fileName) {
	NSString *ext = path.pathExtension.lowercaseString;
	if (!ext.length)
		ext = fileName.pathExtension.lowercaseString;
	return [ext isEqualToString:@"ogg"] || [ext isEqualToString:@"oga"] || [ext isEqualToString:@"opus"];
}

static NSString *TGMusicPathWithExtension(NSString *path, NSString *fileName) {
	if (path.pathExtension.length)
		return path;
	NSString *ext = fileName.pathExtension.lowercaseString;
	if (!ext.length)
		ext = @"mp3";
	NSString *linked = [NSTemporaryDirectory() stringByAppendingPathComponent:
			[NSString stringWithFormat:@"tgmusic-%@.%@", path.lastPathComponent, ext]];
	NSFileManager *files = [NSFileManager defaultManager];
	if (![files fileExistsAtPath:linked])
		[files createSymbolicLinkAtPath:linked withDestinationPath:path error:nil];
	return [files fileExistsAtPath:linked] ? linked : path;
}

static AVAudioPlayer *TGMusicOpenPlayer(NSString *path, NSString *fileName, BOOL voice) {
	AVAudioPlayer *player = nil;
	if (!voice && !TGMusicNeedsOpusDecode(path, fileName)) {
		NSString *usable = TGMusicPathWithExtension(path, fileName);
		NSURL *url = [NSURL fileURLWithPath:usable];
		player = [[TGAVClass(AVAudioPlayer) alloc] initWithContentsOfURL:url error:nil];
		if (player)
			return player;
	}
	NSString *wav = [TGVoiceDecoder wavFromOpusFile:path];
	if (!wav.length)
		return nil;
	NSURL *wavUrl = [NSURL fileURLWithPath:wav];
	return [[TGAVClass(AVAudioPlayer) alloc] initWithContentsOfURL:wavUrl error:nil];
}

@implementation TGMusicDecoder

+ (void)openPlayerAtPath:(NSString *)path
				fileName:(NSString *)fileName
				   voice:(BOOL)voice
			  completion:(void (^)(AVAudioPlayer *player))completion
{
	dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
		AVAudioPlayer *player = TGMusicOpenPlayer(path, fileName, voice);
		dispatch_async(dispatch_get_main_queue(), ^{
			if (completion)
				completion(player);
		});
	});
}

@end
