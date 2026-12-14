#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@protocol TGVisiblePanel <NSObject>
- (void)closeWithoutAction;
@end

void TGVisiblePanelRegister(id<TGVisiblePanel> panel);
void TGVisiblePanelUnregister(id<TGVisiblePanel> panel);
void TGVisiblePanelsCloseAll(void);

NS_ASSUME_NONNULL_END
