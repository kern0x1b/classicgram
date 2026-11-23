#import <Foundation/Foundation.h>

@interface TGForwardPickerRow : NSObject

@property (nonatomic, copy) NSString *identifier;
@property (nonatomic, copy) NSString *sectionKey;
@property (nonatomic, copy) NSString *sectionTitle;
@property (nonatomic, assign) BOOL sectionFirst;
@property (nonatomic, strong) id rowData;
@property (nonatomic, assign) NSInteger height;
@property (nonatomic, assign) BOOL isEmpty;
@property (nonatomic, assign) BOOL isChat;
@property (nonatomic, strong) id source;

+ (instancetype)emptyRowWithData:(id)data height:(NSInteger)height;
+ (instancetype)chatRowWithIdentifier:(NSString *)identifier
						   sectionKey:(NSString *)sectionKey
						 sectionTitle:(NSString *)sectionTitle
						 sectionFirst:(BOOL)sectionFirst
							  rowData:(id)data
							   height:(NSInteger)height
							   source:(id)source;

@end
