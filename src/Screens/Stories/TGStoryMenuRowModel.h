#import <Foundation/Foundation.h>

@interface TGStoryMenuRowModel : NSObject

@property (nonatomic, readonly, copy) NSString *identifier;
@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, copy) NSString *detail;

+ (instancetype)modelWithIdentifier:(NSString *)identifier
	title:(NSString *)title
	detail:(NSString *)detail;

@end
