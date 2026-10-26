#import <Foundation/Foundation.h>
#import "TGTableSection.h"

typedef NS_ENUM(NSInteger, TGTableSeparatorStyle) {
	TGTableSeparatorSystem,
	TGTableSeparatorGrouped
};

typedef NS_ENUM(NSInteger, TGTableAlignmentStyle) {
	TGTableAlignmentSystem,
	TGTableAlignmentLeading
};

typedef NS_ENUM(NSInteger, TGTableLinkHighlightStyle) {
	TGTableLinkHighlightSystem,
	TGTableLinkHighlightWhite
};

typedef NS_ENUM(NSInteger, TGTableAppearStyle) {
	TGTableAppearKeep,
	TGTableAppearReload
};

typedef struct {
	TGTableSeparatorStyle separator;
	TGTableAlignmentStyle alignment;
	TGTableLinkHighlightStyle linkHighlight;
	TGTableAppearStyle appear;
	CGFloat untitledHeaderHeight;
	CGFloat untitledFooterHeight;
	CGFloat rowHeight;
} TGTableFidelity;

extern const CGFloat TGTableFidelityUIKit;

TGTableFidelity TGTableFidelityMake(TGTableSeparatorStyle separator, TGTableAlignmentStyle alignment,
	TGTableLinkHighlightStyle linkHighlight, TGTableAppearStyle appear,
	CGFloat untitledHeaderHeight, CGFloat untitledFooterHeight, CGFloat rowHeight);

@interface TGTableScreen : NSObject

@property (nonatomic, copy, readonly) NSString *title;
@property (nonatomic, copy, readonly) NSString *copiedText;
@property (nonatomic, assign, readonly) TGTableFidelity fidelity;
@property (nonatomic, strong, readonly) NSArray *sections;
@property (nonatomic, assign) BOOL closesWithDone;

+ (instancetype)screenWithTitle:(NSString *)title copiedText:(NSString *)copiedText fidelity:(TGTableFidelity)fidelity;

- (void)addSection:(TGTableSection *)section;

@end
