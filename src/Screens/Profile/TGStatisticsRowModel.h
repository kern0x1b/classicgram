#import <Foundation/Foundation.h>

@interface TGStatisticsRowModel : NSObject

@property (nonatomic, readonly, copy) NSString *identifier;
@property (nonatomic, readonly, copy) NSString *sectionTitle;
@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, copy) NSString *detail;
@property (nonatomic, readonly, copy) NSString *subtitle;
@property (nonatomic, readonly, strong) id points;
@property (nonatomic, readonly, copy) NSString *leftDate;
@property (nonatomic, readonly, copy) NSString *rightDate;
@property (nonatomic, readonly, copy) NSString *name;
@property (nonatomic, readonly, copy) NSString *count;
@property (nonatomic, readonly, assign) double fraction;
@property (nonatomic, readonly, assign) int64_t userId;
@property (nonatomic, readonly, assign) NSInteger rowIndex;
@property (nonatomic, readonly, assign) BOOL isChart;
@property (nonatomic, readonly, assign) BOOL isError;
@property (nonatomic, readonly, assign) BOOL isValue;
@property (nonatomic, readonly, assign) BOOL isRecent;
@property (nonatomic, readonly, assign) BOOL isPosterTap;
@property (nonatomic, readonly, assign) BOOL isPosterPlain;
@property (nonatomic, readonly, assign) BOOL isPersonTap;
@property (nonatomic, readonly, assign) BOOL isPersonPlain;

+ (instancetype)chartWithIdentifier:(NSString *)identifier section:(NSString *)section points:(NSArray *)points left:(NSString *)left right:(NSString *)right;
+ (instancetype)valueWithIdentifier:(NSString *)identifier section:(NSString *)section title:(NSString *)title detail:(NSString *)detail error:(BOOL)error;
+ (instancetype)recentWithIdentifier:(NSString *)identifier section:(NSString *)section title:(NSString *)title subtitle:(NSString *)subtitle index:(NSInteger)index;
+ (instancetype)posterWithIdentifier:(NSString *)identifier section:(NSString *)section name:(NSString *)name subtitle:(NSString *)subtitle count:(NSString *)count fraction:(double)fraction userId:(int64_t)userId tappable:(BOOL)tappable;
+ (instancetype)personWithIdentifier:(NSString *)identifier section:(NSString *)section title:(NSString *)title subtitle:(NSString *)subtitle userId:(int64_t)userId;

@end
