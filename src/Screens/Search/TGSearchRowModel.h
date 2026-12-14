#import <UIKit/UIKit.h>

typedef NS_ENUM(NSInteger, TGSearchClear) {
	TGSearchClearNone,
	TGSearchClearRecents,
	TGSearchClearRecentTags,
};

@interface TGSearchRowModel : NSObject

@property (nonatomic, copy) NSString *rowId;
@property (nonatomic, copy) NSString *sectionTitle;
@property (nonatomic, assign) BOOL first;
@property (nonatomic, assign) TGSearchClear clearKind;
@property (nonatomic, assign) BOOL isMessage;
@property (nonatomic, assign) BOOL generic;
@property (nonatomic, assign) BOOL removable;
@property (nonatomic, strong) id row;
@property (nonatomic, strong) NSDictionary *source;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) UIImage *image;
@property (nonatomic, assign) NSInteger tagIndex;

@end
