#import <Foundation/Foundation.h>

@interface TGStoryListRowModel : NSObject

@property (nonatomic, readonly, copy) NSString *identifier;
@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, copy) NSString *detail;
@property (nonatomic, readonly, assign) BOOL disclosureWithLongPress;
@property (nonatomic, readonly, assign) BOOL disclosureOnly;
@property (nonatomic, readonly, assign) BOOL plainWithLongPress;
@property (nonatomic, readonly, assign) BOOL plainOnly;
@property (nonatomic, readonly, assign) NSInteger index;
@property (nonatomic, readonly, assign) NSInteger storyId;
@property (nonatomic, readonly, assign) int64_t chatId;

+ (instancetype)modelWithIdentifier:(NSString *)identifier
	title:(NSString *)title
	detail:(NSString *)detail
	disclosureWithLongPress:(BOOL)disclosureWithLongPress
	disclosureOnly:(BOOL)disclosureOnly
	plainWithLongPress:(BOOL)plainWithLongPress
	plainOnly:(BOOL)plainOnly
	index:(NSInteger)index
	storyId:(NSInteger)storyId
	chatId:(int64_t)chatId;

@end
