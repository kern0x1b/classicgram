#import <Foundation/Foundation.h>

@interface TGStarsDetailRowModel : NSObject

@property (nonatomic, readonly, copy) NSString *identifier;
@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, copy) NSString *detail;
@property (nonatomic, readonly, assign) BOOL muted;
@property (nonatomic, readonly, assign) BOOL destructive;
@property (nonatomic, readonly, assign) BOOL accent;
@property (nonatomic, readonly, assign) NSInteger index;

+ (instancetype)modelWithIdentifier:(NSString *)identifier
	title:(NSString *)title
	detail:(NSString *)detail
	muted:(BOOL)muted
	destructive:(BOOL)destructive
	accent:(BOOL)accent
	index:(NSInteger)index;

@end
