#import <Foundation/Foundation.h>

NSArray<NSString *> *TGDemoScenarioLines(NSString *name);

@interface TGDemoIndex : NSObject
+ (instancetype)shared;
- (NSArray<NSDictionary *> *)objectsOfType:(NSString *)type;
- (NSArray<NSDictionary *> *)entitiesOfType:(NSString *)type;
- (NSDictionary *)entityOfType:(NSString *)type keys:(NSDictionary *)keys;
- (NSArray<NSDictionary *> *)groupOfType:(NSString *)type key:(id)key;
- (NSDictionary *)tableValue:(NSString *)table key:(id)key;
- (NSArray<NSDictionary *> *)membersOfChat:(id)chatID;
@end
