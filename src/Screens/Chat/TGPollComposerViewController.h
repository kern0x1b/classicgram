#import <UIKit/UIKit.h>
#import "TGTableScreenController.h"

@interface TGPollComposerViewController : TGTableScreenController

@property (nonatomic, copy) void (^onSend)(NSString *question,
	NSArray *options,
	BOOL anonymous,
	BOOL multipleAnswers,
	NSInteger correctOption,
	NSString *explanation,
	void (^completion)(BOOL success));
@end
