#import <Foundation/Foundation.h>

@interface TGLocalization : NSObject

+ (instancetype)shared;
- (void)installPackId:(NSString *)packId
			  strings:(NSDictionary *)strings
		   pluralCode:(NSString *)pluralCode
				  rtl:(BOOL)rtl;

@end

@implementation TGLocalization

+ (instancetype)shared {
	return [[self alloc] init];
}

- (void)installPackId:(NSString *)packId
			  strings:(NSDictionary *)strings
		   pluralCode:(NSString *)pluralCode
				  rtl:(BOOL)rtl {
}

@end
