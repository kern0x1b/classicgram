#import <Foundation/Foundation.h>

typedef NS_ENUM(NSInteger, TGChecklistTaskMenuOutcome) {
	TGChecklistTaskMenuOutcomeOffer,
	TGChecklistTaskMenuOutcomeHide,
	TGChecklistTaskMenuOutcomeFailed,
};

TGChecklistTaskMenuOutcome TGChecklistTaskMenuOutcomeFor(BOOL answerFailed, BOOL canBeEdited);
int32_t TGNextChecklistTaskId(NSArray *tasks);
NSArray *TGChecklistTasksByReplacingTaskId(NSArray *tasks, int32_t taskId, NSString *text);
NSArray *TGChecklistTasksByRemovingTaskId(NSArray *tasks, int32_t taskId);
