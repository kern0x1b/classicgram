#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

@class TGMessagePresentation;

NSString *TGQuoteKindLabel(NSDictionary *original);
NSString *TGQuoteAuthorText(TGMessagePresentation *m, NSDictionary *original);
NSString *TGQuoteBodyTextFor(TGMessagePresentation *m, NSDictionary *original, BOOL missing);
NSString *TGQuoteDisplayText(TGMessagePresentation *m, NSDictionary *original, BOOL missing);
BOOL TGMessageBurnsOnOpening(TGMessagePresentation *m);
NSString *TGBurnLabelText(TGMessagePresentation *m);
NSString *TGLiveLocationLineText(TGMessagePresentation *m);
NSString *TGFactCheckText(TGMessagePresentation *m);
NSString *TGSuggestedPostLine(TGMessagePresentation *m);
NSString *TGAppendingFactCheck(NSString *base, TGMessagePresentation *m, NSRange *outRange);
NSString *TGAppendingSuggestedPost(NSString *base, TGMessagePresentation *m, NSRange *outRange);
UIImage *TGViewsEyeImage(UIColor *tint);
