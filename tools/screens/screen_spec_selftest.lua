import("screen_spec", {rootdir = os.scriptdir()})

local checks = 0

local function expect(condition, message)
    checks = checks + 1
    if not condition then
        raise("screen spec self-test failed: " .. message)
    end
end

local new_screen = [[
@interface TGNewListViewController : UIViewController <UITableViewDataSource>
@end
@implementation TGNewListViewController
- (void)loadView {
	_table = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
}
@end
]]

local reader = [[
@interface TGRootHostViewController : UITabBarController
@end
@implementation TGRootHostViewController
- (void)scroll {
	UITableView *tableView = ((UITableViewController *)self.top).tableView;
	[tableView setContentOffset:CGPointZero];
}
@end
]]

local generated_sub = [[
@interface TGFooListViewController : TGFooController
@property (nonatomic, strong) UITableView *table;
@end
]]

local listed = [[
@interface TGChatViewController : UIViewController
@end
@implementation TGChatViewController
- (void)loadView {
	_table = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
}
@end
]]

local table_controller = [[
@interface TGQuickListViewController : UITableViewController
@end
]]

local plain = [[
@interface TGPickerSheet : UIViewController
@end
]]

local helper = [[
@interface TGRowHelper : NSObject
@property (nonatomic, strong) UITableView *table;
@end
]]

local found = {}
screen_spec.scan_text(found, "src/Screens/New/TGNewListViewController.m", new_screen)
screen_spec.scan_text(found, "src/App/RootViewController.m", reader)
screen_spec.scan_text(found, "src/Screens/Foo/TGFooListViewController.h", generated_sub)
screen_spec.scan_text(found, "src/Screens/Chat/TGChatViewController.m", listed)
screen_spec.scan_text(found, "src/Screens/Quick/TGQuickListViewController.h", table_controller)
screen_spec.scan_text(found, "src/Views/TGPickerSheet.h", plain)
screen_spec.scan_text(found, "src/Views/TGRowHelper.h", helper)

local found_screens = screen_spec.screens(found)
expect(found_screens.TGNewListViewController ~= nil, "a table created in its own block is a screen")
expect(found_screens.TGRootHostViewController ~= nil, "a tab bar controller subclass is a screen")
expect(found_screens.TGFooListViewController ~= nil, "a declared UITableView property is a screen")
expect(found_screens.TGChatViewController ~= nil, "a listed screen is still found as a screen")
expect(found_screens.TGQuickListViewController ~= nil, "a UITableViewController subclass is a screen")
expect(found_screens.TGPickerSheet ~= nil, "a UIViewController subclass of any name is a screen")
expect(found_screens.TGRowHelper == nil, "a class that is not a view controller is not a screen")

local generated = {TGFooController = true}
local hand_made = {TGChatViewController = true, TGRootHostViewController = true}
local specced, listed_count, violations = screen_spec.judge(found_screens, generated, hand_made)

expect(#violations == 3, "three screens are refused: " .. #violations)
expect(string.find(violations[1], "TGNewListViewController", 1, true) ~= nil, "the new screen is named in the refusal")
expect(string.find(violations[2], "TGPickerSheet", 1, true) ~= nil, "the plain view controller is named in the refusal")
expect(string.find(violations[2], "is a view controller", 1, true) ~= nil, "a screen without a table is refused as a view controller")
expect(string.find(violations[3], "TGQuickListViewController", 1, true) ~= nil, "the table controller is named in the refusal")
expect(specced == 1, "the generated subclass passes: " .. specced)
expect(listed_count == 2, "the documented screens pass: " .. listed_count)

local docs = [[
## Hand-made screens

- `TGChatViewController`: the chat transcript.
- `RootViewController`: the tab bar.

## Chat event text
`TGNotAScreenViewController` is outside the section.
]]
local names = screen_spec.hand_made_names(docs)
expect(names ~= nil and names.TGChatViewController == true, "a listed screen is read from the section")
expect(names.RootViewController == true, "a listed screen of any name is read from the section")
expect(names.TGNotAScreenViewController == nil, "a name after the section is not read")
expect(screen_spec.hand_made_names("# no section") == nil, "a missing section is reported")

print(string.format("table screen self-test: %d checks, 0 failures", checks))
