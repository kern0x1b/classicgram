#import <UIKit/UIKit.h>

extern const CGFloat kCallAvatarSide;

typedef CGSize (*TGCallListTextMeasure)(NSString *text, UIFont *font, CGSize limit, NSLineBreakMode mode, NSInteger maxLines);

typedef struct {
	CGSize viewSize;
	CGFloat nameLineHeight;
	CGFloat nameAscender;
	CGFloat subtitleLineHeight;
	CGFloat dateLineHeight;
	CGFloat dateAscender;
	NSString *nameText;
	UIFont *nameFont;
	BOOL hasDate;
	CGFloat dateTextWidth;
	BOOL hasCount;
	CGFloat countTextWidth;
	BOOL hasArrow;
} TGCallListRowInputs;

typedef struct {
	CGRect nameFrame;
	CGRect countFrame;
	CGRect dateFrame;
	CGRect arrowFrame;
	CGRect subtitleFrame;
} TGCallListRowFrames;

TGCallListRowFrames TGCallListRowLayoutMake(TGCallListRowInputs inputs, TGCallListTextMeasure measure);
