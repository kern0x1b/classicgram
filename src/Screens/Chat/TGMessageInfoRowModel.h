#import <Foundation/Foundation.h>

@interface TGMessageInfoRowModel : NSObject

@property (nonatomic, readonly, copy) NSString *identifier;
@property (nonatomic, readonly, copy) NSString *sectionTitle;
@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, copy) NSString *detail;
@property (nonatomic, readonly, copy) NSString *action;
@property (nonatomic, readonly, assign) BOOL isRating;
@property (nonatomic, readonly, assign) BOOL isDestructive;
@property (nonatomic, readonly, assign) BOOL isDisclosure;
@property (nonatomic, readonly, assign) BOOL isAction;
@property (nonatomic, readonly, assign) BOOL isValue;

+ (instancetype)modelWithSection:(NSString *)section identifier:(NSString *)identifier title:(NSString *)title detail:(NSString *)detail action:(NSString *)action;

@end
