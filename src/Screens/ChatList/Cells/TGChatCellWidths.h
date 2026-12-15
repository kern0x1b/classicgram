#import <UIKit/UIKit.h>
#import <stdint.h>

typedef NS_ENUM(NSInteger, TGChatCellWidthsPhase) {
	TGChatCellWidthsPhaseMeasure,
	TGChatCellWidthsPhaseFinish,
	TGChatCellWidthsPhaseApply
};

typedef void (*TGChatCellWidthsProbe)(TGChatCellWidthsPhase phase);
typedef CGSize (*TGChatCellTextMeasure)(NSString *text, UIFont *font, CGSize limit, NSLineBreakMode mode, NSInteger maxLines);

void TGChatCellWidthsLoad(TGChatCellTextMeasure fresh);
CGSize TGChatCellMeasure(NSString *text, UIFont *font, CGSize limit, NSLineBreakMode mode, NSInteger maxLines, TGChatCellTextMeasure measure);
void TGChatCellWidthsVerify(int32_t generation);
int32_t TGChatCellWidthsCurrentGeneration(void);
void TGChatCellWidthsAdvanceGeneration(void);
void TGChatCellWidthsSetProbe(TGChatCellWidthsProbe probe);
