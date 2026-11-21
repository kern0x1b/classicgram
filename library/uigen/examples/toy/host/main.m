#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "TYNoteEditorController.h"
#import "TYPickShelfController.h"
#import "TYNoteEditorContent.h"
#import "TYNoteEditorDelegate.h"
#import "TYPickShelfDelegate.h"
#import "TYToyEnvironment.h"
#import "TYTableKit.h"
#import "TYTableScreen.h"
#import "TYTableSection.h"
#import "TYTableRow.h"
#import "TYTableBarItem.h"

@interface TYNoteEditorContent (ToyOverride)
+ (NSString *)toyTemplateName;
@end

static NSInteger checks = 0;
static NSInteger failures = 0;

static void check(BOOL condition, const char *label) {
    checks++;
    if (!condition) {
        failures++;
        fprintf(stderr, "FAIL %s\n", label);
    }
}

static TYTableSection *sectionAt(TYTableScreen *screen, NSUInteger index) {
    return index < screen.sections.count ? screen.sections[index] : nil;
}

static TYTableRow *rowAt(TYTableScreen *screen, NSUInteger section, NSUInteger index) {
    TYTableSection *found = sectionAt(screen, section);
    return index < found.rows.count ? found.rows[index] : nil;
}

static TYTableBarItem *firstBarItem(TYTableScreen *screen) {
    return screen.rightBarItems.firstObject;
}

static UITableViewCell *cellAt(UITableViewController *controller, NSInteger section, NSInteger row) {
    return [controller.tableView cellForRowAtIndexPath:[NSIndexPath indexPathForRow:row inSection:section]];
}

static UIView *viewOfClass(UIView *root, Class cls) {
    if ([root isKindOfClass:cls])
        return root;
    for (UIView *view in root.subviews) {
        UIView *found = viewOfClass(view, cls);
        if (found)
            return found;
    }
    return nil;
}

static UIView *controlIn(UITableViewCell *cell, Class cls) {
    UIView *found = viewOfClass(cell.contentView, cls);
    if (!found)
        found = viewOfClass(cell.accessoryView, cls);
    return found;
}

static TYToyEnvironment *installEnvironment(void) {
    TYToyEnvironment *environment = [TYToyEnvironment new];
    [TYTableKit setEnvironment:environment];
    return environment;
}

static void testNoteEditor(void) {
    TYToyEnvironment *environment = installEnvironment();
    TYNoteEditorDelegate *delegate = [TYNoteEditorDelegate new];
    TYNoteEditorController *controller = [[TYNoteEditorController alloc] initWithBridge:delegate];
    UINavigationController *navigation = [[UINavigationController alloc] initWithRootViewController:controller];
    [controller view];

    TYTableScreen *screen = controller.screen;
    check(screen != nil, "the note editor builds a screen once it has loaded");
    check([screen.title isEqualToString:@"Note"], "the note editor takes its title from the strings");
    check(screen.sections.count == 2, "a blank note hides the delete section");
    check([sectionAt(screen, 0).footer isEqualToString:@"Notes stay on this device."], "the title section has its footer");
    check([rowAt(screen, 0, 0).placeholder isEqualToString:@"Title"], "the title field has its placeholder");
    UITextField *titleField = (UITextField *)controlIn(cellAt(controller, 0, 0), [UITextField class]);
    check(titleField != nil && [titleField.placeholder isEqualToString:@"Title"], "the title cell holds a field with the placeholder");
    check(screen.rightBarItems.count == 1, "the note editor has one bar item");
    TYTableBarItem *save = screen.rightBarItems.firstObject;
    check([save.title isEqualToString:@"Save"] && save.enabled, "Save is enabled once the note has loaded");

    void (^typeTitle)(NSString *) = rowAt(screen, 0, 0).textChanged;
    typeTitle(@"   ");
    check([delegate.draftTitle isEqualToString:@"   "], "typing in the title sets the delegate's title");

    UISwitch *pinnedSwitch = (UISwitch *)controlIn(cellAt(controller, 1, 0), [UISwitch class]);
    check(pinnedSwitch != nil && !pinnedSwitch.on, "the pinned cell holds a switch that starts off");
    [pinnedSwitch setOn:YES animated:NO];
    [pinnedSwitch sendActionsForControlEvents:UIControlEventValueChanged];
    check(delegate.draftPinned, "the switch sets the delegate's pinned flag");
    [controller refreshScreen];
    check(controller.screen.sections.count == 3, "a note with a title shows the delete section");
    check(rowAt(controller.screen, 1, 0).on, "the rebuilt screen shows the switch on");
    check([rowAt(controller.screen, 2, 0).title isEqualToString:@"Delete note"], "the delete row is titled from the strings");

    save.action();
    check(environment.alerts.count == 1 && [environment.alerts.firstObject isEqualToString:@"A pinned note needs a title."], "a pinned note with a blank title is refused with an alert");
    check(delegate.saveCount == 0, "a refused save never reaches the bridge");

    void (^retitle)(NSString *) = rowAt(controller.screen, 0, 0).textChanged;
    retitle(@"  Inbox  ");
    firstBarItem(controller.screen).action();
    check(delegate.saveCount == 1, "a valid save reaches the bridge once");
    check([delegate.savedTitle isEqualToString:@"Inbox"], "the saved title is trimmed");
    check(delegate.savedPinned, "the saved pinned flag is the switch's");
    check(environment.toasts.lastObject && [environment.toasts.lastObject isEqualToString:@"Note saved"], "a successful save shows the success toast");
    check(navigation.topViewController == nil, "a successful save leaves the editor");

    delegate.saveFails = YES;
    firstBarItem(controller.screen).action();
    check(delegate.saveCount == 2, "a failed save still reaches the bridge");
    check(environment.toasts.lastObject && [environment.toasts.lastObject isEqualToString:@"Could not save the note"], "a failed save shows the failure toast");
    delegate.saveFails = NO;

    UIButton *deleteButton = (UIButton *)controlIn(cellAt(controller, 2, 0), [UIButton class]);
    check([deleteButton.currentTitle isEqualToString:@"Delete note"], "the delete cell holds a button titled from the strings");
    [deleteButton sendActionsForControlEvents:UIControlEventTouchUpInside];
    check(delegate.clearCount == 1, "the delete button clears the note through the bridge");
    check(controller.screen.sections.count == 2, "a cleared note hides the delete section again");
}

static void testNoteEditorLoadFailure(void) {
    TYToyEnvironment *environment = installEnvironment();
    TYNoteEditorDelegate *delegate = [TYNoteEditorDelegate new];
    delegate.loadFails = YES;
    TYNoteEditorController *controller = [[TYNoteEditorController alloc] initWithBridge:delegate];
    [controller view];

    check(environment.toasts.count == 1 && [environment.toasts.firstObject isEqualToString:@"Could not load the note"], "a failed load shows the load toast");
    check(firstBarItem(controller.screen).enabled == NO, "Save stays disabled after a failed load");
}

static void testPickShelf(void) {
    installEnvironment();
    TYPickShelfDelegate *delegate = [TYPickShelfDelegate new];
    delegate.shelves = @[
        [[TYShelfItem alloc] initWithShelfId:@"inbox" title:@"Inbox" selected:NO],
        [[TYShelfItem alloc] initWithShelfId:@"archive" title:@"Archive" selected:YES],
        [[TYShelfItem alloc] initWithShelfId:@"work" title:@"Work" selected:NO],
    ];
    TYPickShelfController *controller = [[TYPickShelfController alloc] initWithBridge:delegate];
    __block NSString *picked = nil;
    controller.onPick = ^(id<TYPickShelfItem> item) {
        picked = item.shelfId;
    };
    [controller view];

    TYTableScreen *screen = controller.screen;
    check([screen.title isEqualToString:@"Shelf"], "the picker takes its title from the strings");
    check(sectionAt(screen, 0).rows.count == 3, "the picker lists every shelf");
    check([rowAt(screen, 0, 1).title isEqualToString:@"Archive"], "the picker shows the shelf title");
    check(rowAt(screen, 0, 1).checked && !rowAt(screen, 0, 0).checked, "the picker checks the selected shelf only");
    check(cellAt(controller, 0, 1).accessoryType == UITableViewCellAccessoryCheckmark, "the selected shelf's cell shows a checkmark");
    [controller tableView:controller.tableView didSelectRowAtIndexPath:[NSIndexPath indexPathForRow:2 inSection:0]];
    check([picked isEqualToString:@"work"], "tapping a shelf calls onPick with that shelf");
}

static void testPickShelfLoadFailure(void) {
    TYToyEnvironment *environment = installEnvironment();
    TYPickShelfDelegate *delegate = [TYPickShelfDelegate new];
    delegate.loadFails = YES;
    TYPickShelfController *controller = [[TYPickShelfController alloc] initWithBridge:delegate];
    [controller view];

    check(environment.toasts.count == 1 && [environment.toasts.firstObject isEqualToString:@"Could not load the shelves"], "a failed shelf load shows the load toast");
}

static void testTemplateOverride(void) {
    check([[TYNoteEditorContent toyTemplateName] isEqualToString:@"TYNoteEditor"], "the content template override reaches the generated file");
}

int main(int argc, const char *argv[]) {
    @autoreleasepool {
        testNoteEditor();
        testNoteEditorLoadFailure();
        testPickShelf();
        testPickShelfLoadFailure();
        testTemplateOverride();
        printf("toy objc host test: %ld check(s), %ld failure(s)\n", (long)checks, (long)failures);
        return failures > 0 ? 1 : 0;
    }
}
