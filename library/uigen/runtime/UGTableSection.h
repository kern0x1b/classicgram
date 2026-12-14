#import <Foundation/Foundation.h>
#import "UGTableRow.h"

@interface UGTableSection : NSObject

@property (nonatomic, copy, readonly) NSString *identifier;
@property (nonatomic, copy, readonly) NSString *header;
@property (nonatomic, copy, readonly) NSString *footer;
@property (nonatomic, strong, readonly) NSArray *rows;
@property (nonatomic, strong, readonly) NSNumber *untitledHeaderHeight;
@property (nonatomic, strong, readonly) NSNumber *untitledFooterHeight;

+ (instancetype)sectionWithIdentifier:(NSString *)identifier
							   header:(NSString *)header
							   footer:(NSString *)footer;

@property (nonatomic, copy) void (^reorderAction)(NSInteger from, NSInteger to);
@property (nonatomic, copy) void (^removeAction)(NSInteger index);
@property (nonatomic, copy) NSString *removeTitle;
@property (nonatomic, assign) BOOL loading;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL footerPositive;
@property (nonatomic, assign) BOOL footerNegative;
@property (nonatomic, assign) CGFloat editingHeaderGap;
@property (nonatomic, copy) NSString *loadingFooter;
@property (nonatomic, copy) NSString *loadFailedFooter;
@property (nonatomic, copy) NSString *emptyFooter;
@property (nonatomic, copy) NSAttributedString *richFooter;
@property (nonatomic, copy) void (^richFooterLink)(NSDictionary *link);
@property (nonatomic, assign) BOOL hasMore;
@property (nonatomic, copy) dispatch_block_t loadMoreAction;
@property (nonatomic, strong) id<UGTableSlotData> headerSlotData;
@property (nonatomic, assign) CGFloat headerSlotHeight;

- (NSString *)statusText;
- (NSString *)effectiveFooter;
- (void)addRow:(UGTableRow *)row;
- (void)addRows:(NSArray *)rows;
- (void)removeRowAtIndex:(NSInteger)index;
- (void)moveRowFromIndex:(NSInteger)from toIndex:(NSInteger)to;
- (void)overrideUntitledHeaderHeight:(CGFloat)height;
- (void)overrideUntitledFooterHeight:(CGFloat)height;

@end
