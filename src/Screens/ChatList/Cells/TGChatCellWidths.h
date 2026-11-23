#import <UIKit/UIKit.h>
#import <stdint.h>

typedef NS_ENUM(NSInteger, TGChatCellWidthsPhase) {
	TGChatCellWidthsPhaseMeasure,
	TGChatCellWidthsPhaseFinish,
	TGChatCellWidthsPhaseApply
};

typedef void (*TGChatCellWidthsProbe)(TGChatCellWidthsPhase phase);

void TGChatCellWidthsLoad(void);
CGSize TGChatCellMeasure(NSString *text, UIFont *font, CGSize limit, NSLineBreakMode mode, NSInteger maxLines);
void TGChatCellWidthsVerify(int32_t generation);
int32_t TGChatCellWidthsCurrentGeneration(void);
void TGChatCellWidthsAdvanceGeneration(void);
void TGChatCellWidthsSetProbe(TGChatCellWidthsProbe probe);
