#import <UIKit/UIKit.h>
#import "TGPollComposerController.h"

@interface TGPollComposerViewController : TGPollComposerController

@property (nonatomic, copy) void (^onSend)(NSString *question,
	NSArray *options,
	BOOL anonymous,
	BOOL multipleAnswers,
	NSInteger correctOption,
	NSString *explanation,
	void (^completion)(BOOL success));
@end
