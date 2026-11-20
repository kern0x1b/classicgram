#import <Foundation/Foundation.h>

@interface TGStarsListContent : NSObject

@property (nonatomic, copy) NSString *commentText;
@property (nonatomic, copy) NSString *emptyText;
@property (nonatomic, assign) BOOL hasMoreRows;
@property (nonatomic, assign) BOOL isLoading;
@property (nonatomic, copy) NSArray *rows;
@property (nonatomic, copy) NSString *screenTitle;
@property (nonatomic, assign) NSInteger selectedTab;
@property (nonatomic, strong) id tabTitles;

@end
