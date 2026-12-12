-- Self-test for the table screen gate: a new hand-written table screen is refused,
-- and the documented exceptions pass.

import("table_screen", {rootdir = os.scriptdir()})

local checks = 0

local function expect(condition, message)
    checks = checks + 1
    if not condition then
        raise("table screen self-test failed: " .. message)
    end
end

-- A new table screen that creates its own table, subclassing UIViewController.
local new_screen = [[
@interface TGNewListViewController : UIViewController <UITableViewDataSource>
@end
@implementation TGNewListViewController
- (void)loadView {
	_table = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
}
@end
]]

-- A class that only reads another controller's table in a local variable.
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

-- A generated subclass that declares its own table property: allowed by the spec.
local generated_sub = [[
@interface TGFooListViewController : TGFooController
@property (nonatomic, strong) UITableView *table;
@end
]]

-- A table screen that is documented as hand-made.
local listed = [[
@interface TGChatViewController : UIViewController
@end
@implementation TGChatViewController
- (void)loadView {
	_table = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
}
@end
]]

-- A UITableViewController subclass is a table screen by its superclass.
local table_controller = [[
@interface TGQuickListViewController : UITableViewController
@end
]]

local found = {}
table_screen.scan_text(found, "src/Screens/New/TGNewListViewController.m", new_screen)
table_screen.scan_text(found, "src/App/RootViewController.m", reader)
table_screen.scan_text(found, "src/Screens/Foo/TGFooListViewController.h", generated_sub)
table_screen.scan_text(found, "src/Screens/Chat/TGChatViewController.m", listed)
table_screen.scan_text(found, "src/Screens/Quick/TGQuickListViewController.h", table_controller)

local tables = table_screen.table_screens(found)
expect(tables.TGNewListViewController ~= nil, "a table created in its own block is a table screen")
expect(tables.TGRootHostViewController == nil, "a local variable that reads a table is not a table screen")
expect(tables.TGFooListViewController ~= nil, "a declared UITableView property is a table screen")
expect(tables.TGChatViewController ~= nil, "a listed screen is still found as a table screen")
expect(tables.TGQuickListViewController ~= nil, "a UITableViewController subclass is a table screen")

local generated = {TGFooController = true}
local hand_made = {TGChatViewController = true}
local specced, listed_count, violations = table_screen.judge(tables, generated, hand_made)

expect(#violations == 2, "two table screens are refused: " .. #violations)
expect(string.find(violations[1], "TGNewListViewController", 1, true) ~= nil, "the new screen is named in the refusal")
expect(string.find(violations[2], "TGQuickListViewController", 1, true) ~= nil, "the table controller is named in the refusal")
expect(specced == 1, "the generated subclass passes: " .. specced)
expect(listed_count == 1, "the documented screen passes: " .. listed_count)

local docs = [[
## Hand-made screens

- `TGChatViewController`: the chat transcript.

## Chat event text
`TGNotAScreenViewController` is outside the section.
]]
local names = table_screen.hand_made_names(docs)
expect(names ~= nil and names.TGChatViewController == true, "a listed screen is read from the section")
expect(names.TGNotAScreenViewController == nil, "a name after the section is not read")
expect(table_screen.hand_made_names("# no section") == nil, "a missing section is reported")

print(string.format("table screen self-test: %d checks, 0 failures", checks))
