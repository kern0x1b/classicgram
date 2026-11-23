#import <Foundation/Foundation.h>

@interface TGBusinessBotToggleModel : NSObject

@property (nonatomic, readonly, copy) NSString *identifier;
@property (nonatomic, readonly, copy) NSString *title;

+ (instancetype)modelWithIdentifier:(NSString *)identifier title:(NSString *)title;

@end
