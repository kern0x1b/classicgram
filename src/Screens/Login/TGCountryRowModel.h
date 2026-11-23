#import <Foundation/Foundation.h>

@interface TGCountryRowModel : NSObject

@property (nonatomic, readonly, copy) NSString *identifier;
@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, copy) NSString *code;
@property (nonatomic, readonly, copy) NSString *sectionTitle;
@property (nonatomic, readonly, assign) BOOL reservesIndex;
@property (nonatomic, readonly, copy) NSArray *country;

+ (instancetype)modelWithCountry:(NSArray *)country sectionTitle:(NSString *)sectionTitle;

@end
