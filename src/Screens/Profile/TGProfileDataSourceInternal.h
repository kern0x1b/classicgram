#import "TGProfileDataSource.h"
#import "TGTableRow.h"
#import "TGTableSection.h"

@interface TGProfileDataSource (Sections)

- (void)sizeSection:(TGTableSection *)section first:(BOOL)first;

@end

@interface TGProfileDataSource (Details)

- (TGTableSection *)detailsSection;

@end

@interface TGProfileDataSource (Actions)

- (TGTableSection *)storySection;
- (TGTableSection *)actionsSection;
- (TGTableSection *)deleteSection;

@end

@interface TGProfileDataSource (Members)

- (TGTableSection *)membersSection;

@end

@interface TGProfileDataSource (Media)

- (TGTableSection *)mediaSection;

@end

@interface TGProfileDataSource (Manage)

- (TGTableSection *)personalSection;
- (TGTableSection *)manageSection;

@end
