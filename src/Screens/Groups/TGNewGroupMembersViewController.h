#import "TGNewGroupMembersScreenController.h"

@interface TGNewGroupMembersViewController : TGNewGroupMembersScreenController

@property (nonatomic, strong) NSArray *contacts;
@property (nonatomic, strong) NSMutableArray *selected;
@property (nonatomic, strong) UIButton *nextButton;
@property (nonatomic, strong) UILabel *nextLabel;
@property (nonatomic, assign) BOOL creatingGroup;

@end
