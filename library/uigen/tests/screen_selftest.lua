local ROOT = path.absolute(path.join(os.scriptdir(), "..", ".."))
local APP_ROOT = path.absolute(path.join(os.scriptdir(), "..", "..", ".."))
local reader = import("spec.reader", {rootdir = path.join(ROOT, "uigen")})
local checker = import("spec.checker", {rootdir = path.join(ROOT, "uigen")})
local screen = import("generator.screen", {rootdir = path.join(ROOT, "uigen")})

local checks, failures = 0, 0

local function expect(condition, label, detail)
    checks = checks + 1
    if not condition then
        failures = failures + 1
        io.write("FAIL " .. label .. (detail and (": " .. detail) or "") .. "\n")
    end
end

local function has(text, piece)
    return text:find(piece, 1, true) ~= nil
end

local function expect_has(text, piece, label)
    expect(has(text, piece), label, piece)
end

local function replace(source, old, new)
    local first, last = source:find(old, 1, true)
    expect(first ~= nil, "the fixture contains " .. old)
    if not first then
        return source
    end
    return source:sub(1, first - 1) .. new .. source:sub(last + 1)
end

local function refused(fn)
    local failure = nil
    try {
        function () fn() end,
        catch { function (errors) failure = errors or "refused" end }
    }
    return failure ~= nil
end

local catalog = checker.load_catalog(path.join(ROOT, "uigen", "schema", "catalog.json"))
local fixture = path.join(ROOT, "uigen", "tests", "fixtures", "business_location.tsx")
local source = io.readfile(fixture)
local options = {fidelity = {settings_grouped_reload = {separator = "system", alignment = "system", link_highlight = "system", appear = "reload", untitled_header = 8, untitled_footer = 1, row_height = 44}}}

local function check_and_emit(text)
    local module = reader.parse_module(text, "business_location.tsx")
    local report = checker.check_module(module, catalog, "business_location.tsx")
    return report, function ()
        return screen.emit_screen(module, report, "BusinessLocation", options)
    end
end

local report, emit = check_and_emit(source)
expect(#report.errors == 0, "the fixture passes the checker", table.concat(report.errors, "; "))
local files = emit()

local content_h = files["UGBusinessLocationContent.h"]
local bridge_h = files["UGBusinessLocationBridge.h"]
local controller_h = files["UGBusinessLocationController.h"]
local controller_m = files["UGBusinessLocationController.m"]
expect(content_h ~= nil and bridge_h ~= nil and controller_h ~= nil and controller_m ~= nil, "the emitter writes the content, bridge and controller files")

expect_has(content_h, "@property (nonatomic, copy) NSString *addressText;", "the content holds the text field")
expect_has(content_h, "@property (nonatomic, assign) BOOL hasPoint;", "the content holds the bool field")
expect_has(content_h, "@property (nonatomic, assign) double latitude;", "the content holds the double field")
expect(not has(content_h, "deleteShown"), "the content leaves out the derived field")

expect_has(bridge_h, "- (UGBusinessLocationContent *)content;", "the bridge returns the content")
expect_has(bridge_h, "- (void)loadWithCompletion:(void (^)(NSError *error))completion;", "the bridge loads with a completion")
expect_has(bridge_h, "- (void)saveAddress:(NSString *)addressText latitude:(double)latitude longitude:(double)longitude hasPoint:(BOOL)hasPoint completion:(void (^)(NSError *error))completion;", "the save takes the args in contract order")
expect_has(bridge_h, "- (BOOL)deleteRowShownWithAddressText:(NSString *)addressText hasPoint:(BOOL)hasPoint;", "the derived value is a bridge getter")
expect_has(bridge_h, "- (void)setAddressText:(NSString *)value;", "the text delegate takes a string")
expect_has(bridge_h, "- (void)setPointOff;", "the off delegate takes no payload")
expect_has(bridge_h, "- (void)clearLocation;", "the destructive delegate takes no payload")
expect_has(bridge_h, "- (void)pickedLocation:(double)latitude longitude:(double)longitude;", "the navigation result is typed by the target's fields")

expect_has(controller_h, "@interface UGBusinessLocationController : UGTableScreenController", "the controller is a table screen controller")
expect_has(controller_h, "- (instancetype)initWithBridge:(id<UGBusinessLocationBridge>)bridge;", "the controller is built on the bridge")

expect_has(controller_m, '#import "AcmeLocationPickerViewController.h"', "the navigation target is imported")
expect_has(controller_m, "UGTableScreen *screen = [UGTableScreen screenWithTitle:UGStr_Business_Location() copiedText:nil fidelity:UGTableFidelityMake(UGTableSeparatorSystem, UGTableAlignmentSystem, UGTableLinkHighlightSystem, UGTableAppearReload, 8, 1, 44)];", "the screen takes the fidelity preset")
expect_has(controller_m, "style:UGTableStyleGrouped]", "the table style comes from the screen")
expect_has(controller_m, "rightBarItem.action = ^{ [weakSelf save]; };", "the right item calls save")
expect_has(controller_m, "rightBarItem.enabled = [self canSave];", "the right item is enabled by canSave")
expect_has(controller_m, "BOOL deleteShown = [self.bridge deleteRowShownWithAddressText:content.addressText hasPoint:content.hasPoint];", "the derived value is read from the bridge in the build")
expect_has(controller_m, '[UGTableRow textRowWithIdentifier:@"section1_row1" title:nil text:content.addressText placeholder:UGStr_BusinessLocationSetup_AddressPlaceholder() numeric:NO secure:NO changed:^(NSString *text) { [weakSelf.bridge setAddressText:text]; }]', "the text row is wired to the bridge")
expect_has(controller_m, "limitedToLength:96]", "the text row keeps its limit")
expect_has(controller_m, "fillingRow]", "the text row fills")
expect_has(controller_m, 'switchRowWithIdentifier:@"section2_row1" title:UGStr_BusinessLocationSetup_SetLocationOnMap() on:content.hasPoint changed:^(BOOL on) { if (on) { [weakSelf openLocationPicker]; } else { [weakSelf.bridge setPointOff]; [weakSelf refreshScreen]; } }]', "the switch opens the picker when on and clears the point when off")
expect_has(controller_m, 'componentRowWithIdentifier:@"section2_row2" height:160 data:[UGTableLocationMapData dataWithLatitude:content.latitude longitude:content.longitude]] tappedWith:^{ [weakSelf openLocationPicker]; }]', "the map row opens the picker")
expect_has(controller_m, "if (content.hasPoint) [section2 addRow:", "the map row is shown when there is a point")
expect_has(controller_m, "if (deleteShown) [screen addSection:section3];", "the delete section is shown when derived")
expect_has(controller_m, 'destructiveRowWithIdentifier:@"section3_row1" title:UGStr_BusinessLocationSetup_DeleteLocation() enabled:YES action:^{ [weakSelf.bridge clearLocation]; [weakSelf refreshScreen]; }]', "the destructive row clears the location")
expect_has(controller_m, "- (BOOL)canSave {\n\treturn !self.saving && self.loaded && !self.loadFailed;\n}", "canSave reads the load state and the saving flag")

expect_has(controller_m, "- (void)loadContent {", "the controller loads the content")
expect_has(controller_m, "[[UGTableKit environment] presentToastText:UGStr_Toast_CouldNotLoadBusinessSettings() inView:strongSelf.navigationController.view];", "a failed load shows its toast")
expect_has(controller_m, "NSString *trimmedAddressText = [content.addressText stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];", "the save trims the guarded text")
expect_has(controller_m, "if (!trimmedAddressText.length && content.hasPoint) {", "the guard checks the trimmed text and the flag")
expect_has(controller_m, "[[UGTableKit environment] presentAlertText:UGStr_BusinessLocationSetup_ErrorAddressEmpty_Text()];", "the guard alert is the alert text")
expect_has(controller_m, "[self.bridge saveAddress:trimmedAddressText latitude:content.latitude longitude:content.longitude hasPoint:content.hasPoint completion:^(NSError *error) {", "the save passes the trimmed text")
expect_has(controller_m, "[strongSelf.screen finishRequestWithSuccess:error == nil successPolicy:(UGTableRequestPolicyPop | UGTableRequestPolicyToast) failurePolicy:(UGTableRequestPolicyReload | UGTableRequestPolicyToast) errorText:(error == nil ? UGStr_Toast_BusinessLocationSaved() : UGStr_Toast_CouldNotSaveBusinessLocation())];", "the save result goes through the screen's policies")

expect_has(controller_m, "- (void)openLocationPicker {", "the picker opens from its own method")
expect_has(controller_m, "AcmeLocationPickerViewController *locationPicker = [[AcmeLocationPickerViewController alloc] initWithHasPoint:content.hasPoint latitude:content.latitude longitude:content.longitude];", "the picker is built from the contract init")
expect_has(controller_m, "locationPicker.onPicked = ^(double latitude, double longitude) {", "the picker result block takes the declared args")
expect_has(controller_m, '[weakSelf.bridge pickedLocation:latitude longitude:longitude];', "the picker result goes to the bridge")
expect_has(controller_m, "[self.navigationController pushViewController:locationPicker animated:YES];", "the picker is pushed")

for name, text in pairs(files) do
    expect(not has(text, "//") and not has(text, "/*"), "the generated " .. name .. " has no comments")
end

local function variant(old, new)
    local text = replace(source, old, new)
    local variant_report, variant_emit = check_and_emit(text)
    return variant_report, variant_emit
end

local _, style_emit = variant("maxLength={96} fill />", "maxLength={96} fill style={styles.field} />")
expect(refused(style_emit), "a style attribute is refused by the emitter")

local _, fidelity_emit = variant('fidelity="settings_grouped_reload"', "")
expect(refused(fidelity_emit), "a screen without fidelity is refused")

local _, preset_emit = variant('fidelity="settings_grouped_reload"', 'fidelity="no_such_preset"')
expect(refused(preset_emit), "an unknown fidelity preset is refused")

local _, table_emit = variant('tableStyle="grouped" ', "")
expect(refused(table_emit), "a screen without tableStyle is refused")

local missing_report = variant('to: "LocationPicker", params: {hasPoint: dto.hasPoint, latitude: dto.latitude, longitude: dto.longitude}, onResult: delegate.pickedLocation}, off', 'to: "Missing", params: {hasPoint: dto.hasPoint, latitude: dto.latitude, longitude: dto.longitude}, onResult: delegate.pickedLocation}, off')
expect(#missing_report.errors > 0, "an undeclared navigate target is a checker error")

local success_report, success_emit = variant('success: {pop: true, toast: {key: "Toast.BusinessLocationSaved"}}', 'success: "toast"')
expect(#success_report.errors == 0 and refused(success_emit), "a save success that is not pop is refused by the emitter")

local failure_report, failure_emit = variant('failure: {toast: {key: "Toast.CouldNotSaveBusinessLocation"}}', 'failure: "none"')
expect(#failure_report.errors == 0 and refused(failure_emit), "a save failure without a toast is refused by the emitter")

local image_report, image_emit = variant('<Section footer={{key: "BusinessLocationSetup.Text"}}>', '<Section footer={{key: "BusinessLocationSetup.Text"}}><Image source="x" />')
expect(#image_report.errors == 0 and refused(image_emit), "an element outside the table rows is refused by the emitter")

local returns_report, returns_emit = variant("maxLength={96} fill />", 'maxLength={96} fill returns="next" />')
expect(#returns_report.errors == 0, "a next return key passes the checker", table.concat(returns_report.errors, "; "))
expect_has(returns_emit()["UGBusinessLocationController.m"], "returningToNext]", "a next return key is a row property")

local bad_returns_report = variant("maxLength={96} fill />", 'maxLength={96} fill returns="later" />')
expect(#bad_returns_report.errors > 0, "an unknown return key is a checker error")

local start_page_text = io.readfile(path.join(APP_ROOT, "screens", "business", "business_start_page.tsx"))
local start_page_module = reader.parse_module(start_page_text, "business_start_page.tsx")
local start_page_report = checker.check_module(start_page_module, catalog, "business_start_page.tsx")
expect(#start_page_report.errors == 0, "the business start page spec passes the checker", table.concat(start_page_report.errors, "; "))
local start_page_options = {fidelity = {settings_grouped = {separator = "system", alignment = "system", link_highlight = "system", appear = "reload", untitled_header = 8, untitled_footer = 1, row_height = 44}}}
local start_page_files = screen.emit_screen(start_page_module, start_page_report, "BusinessStartPage", start_page_options)
expect_has(start_page_files["UGBusinessStartPageController.m"], 'disclosureRowWithIdentifier:@"section3_row1" title:UGStr_Message_Sticker() detail:stickerText action:^{ [weakSelf openStickerPicker]; }', "a disclosure row shows its detail and opens its target")
expect_has(start_page_files["UGBusinessStartPageController.m"], " alloc] init];", "a target with no keywords is initialised with init")
expect_has(start_page_files["UGBusinessStartPageController.m"], "stickerPicker.onPicked = ^(id sticker) {", "a picked sticker is typed by the target's result")
expect_has(start_page_files["UGBusinessStartPageController.m"], 'header:UGStr_Business_Intro_IntroTitlePlaceholder() footer:nil]', "a section header is a localized key")

local list_text = [[
import type { ScreenContract } from "uigen";
import { Screen, Section, Cell, FlatList } from "uigen";

export const contract: ScreenContract = {
  content: {rows: {list: "item"}},
  item: {key: "text", title: "text", userId: "int64", flag: "bool"},
  load: {bridge: "loadWithCompletion", failed: {toast: {key: "Toast.CouldNotLoadBusinessSettings"}}},
  save: {bridge: "saveRows", args: [], success: {pop: true}, failure: {toast: {key: "Toast.CouldNotSaveBusinessLocation"}}},
};

export default (
  <Screen title={{key: "Business.Location"}} tableStyle="grouped" fidelity="settings_grouped_reload">
    <Section>
      <FlatList data={dto.rows} keyExtractor="userId">
        <Cell title={item.title} detail={item.key} accessory="disclosure" onPress={delegate.tapRow} />
      </FlatList>
    </Section>
  </Screen>
);
]]
local list_report, list_emit = check_and_emit(list_text)
expect(#list_report.errors == 0, "a list spec passes the checker", table.concat(list_report.errors, "; "))
local list_files = list_emit()
expect_has(list_files["UGBusinessLocationBridge.h"], "@protocol UGBusinessLocationItem <NSObject>", "a list's items are a typed protocol in the bridge header")
expect_has(list_files["UGBusinessLocationBridge.h"], "@property (nonatomic, readonly, assign) long long userId;", "an int64 item field is a readonly property")
expect_has(list_files["UGBusinessLocationBridge.h"], "@property (nonatomic, readonly, copy) NSString *title;", "a text item field is a readonly copy property")
expect_has(list_files["UGBusinessLocationContent.h"], "@property (nonatomic, copy) NSArray *rows;", "a list content field is an NSArray")
expect_has(list_files["UGBusinessLocationController.m"], "for (id<UGBusinessLocationItem> item in content.rows) {", "a FlatList loops over the content list")
expect_has(list_files["UGBusinessLocationController.m"], '[NSString stringWithFormat:@"section1_%lld", (long long)item.userId]', "each row is identified by its item key")
expect_has(list_files["UGBusinessLocationController.m"], "title:item.title detail:item.key action:^{ [weakSelf.bridge tapRow]; [weakSelf refreshScreen]; }]];", "a list row reads its item fields")

local bad_key_report, bad_key_emit = check_and_emit(replace(list_text, 'keyExtractor="userId"', 'keyExtractor="flag"'))
expect(#bad_key_report.errors == 0 and refused(bad_key_emit), "a keyExtractor that is a bool is refused by the emitter")

local select_text = replace(list_text, '<Cell title={item.title} detail={item.key} accessory="disclosure" onPress={delegate.tapRow} />', '<Cell title={item.title} accessory="checkmark" value={item.selected} onPress={{select: true}} />')
local select_report, select_emit = check_and_emit(select_text)
expect(#select_report.errors == 0, "a select row passes the checker", table.concat(select_report.errors, "; "))
local select_files = select_emit()
expect_has(select_files["UGBusinessLocationBridge.h"], "- (void)selectItem:(id<UGBusinessLocationItem>)item;", "a select row sends its item to the bridge")
expect_has(select_files["UGBusinessLocationBridge.h"], "@property (nonatomic, readonly, assign) BOOL selected;", "every item has a selected state")
expect_has(select_files["UGBusinessLocationController.m"], [=[[[[UGTableRow valueRowWithIdentifier:[NSString stringWithFormat:@"section1_%lld", (long long)item.userId] title:item.title detail:nil copyable:NO] tappedWith:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] checkedWhen:item.selected]];]=], "a checkmark row is a plain value row, checked by its item and tapped to select it")
expect(not has(select_files["UGBusinessLocationController.m"], "UGTableRow actionRowWithIdentifier"), "a checkmark row is never a plate action row")

local status_report, status_emit = check_and_emit(replace(list_text, "<Section>", '<Section status={{loading: {key: "Common.Loading"}, empty: {key: "Common.Empty"}}}>'))
expect(#status_report.errors == 0, "a section status passes the checker", table.concat(status_report.errors, "; "))
local status_controller = status_emit()["UGBusinessLocationController.m"]
expect_has(status_controller, "section1.loading = !self.loaded && !self.loadFailed;", "a section with a status is loading until the load returns")
expect_has(status_controller, "section1.loadFailed = self.loadFailed;", "a section with a status shows a failed load")
expect_has(status_controller, "section1.loadingFooter = UGStr_Common_Loading();", "a loading status is a localized footer")
expect_has(status_controller, "section1.emptyFooter = UGStr_Common_Empty();", "an empty status is a localized footer")

local close_friends_text = io.readfile(path.join(APP_ROOT, "screens", "settings", "close_friends.tsx"))
local close_friends_module = reader.parse_module(close_friends_text, "close_friends.tsx")
local close_friends_report = checker.check_module(close_friends_module, catalog, "close_friends.tsx")
expect(#close_friends_report.errors == 0, "the close friends spec passes the checker", table.concat(close_friends_report.errors, "; "))
local close_friends_files = screen.emit_screen(close_friends_module, close_friends_report, "CloseFriends", start_page_options)
expect_has(close_friends_files["UGCloseFriendsController.m"], "UGTableSection *section1 = [UGTableSection sectionWithIdentifier:@\"section1\" header:nil footer:captionText];", "a section footer can be a derived text")
expect_has(close_friends_files["UGCloseFriendsController.m"], "section1.loadFailedFooter = UGStr_CloseFriends_LoadFailedFooter();", "a failed load shows its footer")
expect_has(close_friends_files["UGCloseFriendsController.m"], "for (id<UGCloseFriendsItem> item in content.items) {", "the close friends rows loop over the contact items")
expect_has(close_friends_files["UGCloseFriendsController.m"], "[UGTableRow valueRowWithIdentifier:", "a close friends row is a plain contact row, not a plate button")
expect_has(close_friends_files["UGCloseFriendsController.m"], "tappedWith:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] checkedWhen:item.selected]", "a close friends row shows its check mark from the item and toggles on tap")
expect_has(close_friends_files["UGCloseFriendsBridge.h"], "- (void)commit:(void (^)(NSError *error))completion;", "a save with no fields takes only its completion")
expect_has(close_friends_files["UGCloseFriendsController.m"], "[self.bridge commit:^(NSError *error) {", "a save with no fields calls its bridge method with the completion")

local avatar_row = '<Cell title={item.title} subtitle={item.key} accessory="avatar" userId={item.userId} onPress={{select: true}} />'
local avatar_report, avatar_emit = check_and_emit(replace(list_text, '<Cell title={item.title} detail={item.key} accessory="disclosure" onPress={delegate.tapRow} />', avatar_row))
expect(#avatar_report.errors == 0, "an avatar row passes the checker", table.concat(avatar_report.errors, "; "))
expect_has(avatar_emit()["UGBusinessLocationController.m"], [=[[section1 addRow:[UGTableRow avatarRowWithIdentifier:[NSString stringWithFormat:@"section1_%lld", (long long)item.userId] title:item.title subtitle:item.key userId:item.userId action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];]=], "an avatar row takes its subtitle and user id")
local chat_report, chat_emit = check_and_emit(replace(list_text, '<Cell title={item.title} detail={item.key} accessory="disclosure" onPress={delegate.tapRow} />', '<Cell title={item.title} accessory="avatar" chatId={item.userId} onPress={{select: true}} />'))
expect(#chat_report.errors == 0, "a chat avatar row passes the checker", table.concat(chat_report.errors, "; "))
expect_has(chat_emit()["UGBusinessLocationController.m"], "chatAvatarRowWithIdentifier:", "an avatar row bound to a chat id is a chat avatar row")
local both_report, both_emit = check_and_emit(replace(list_text, '<Cell title={item.title} detail={item.key} accessory="disclosure" onPress={delegate.tapRow} />', '<Cell title={item.title} accessory="avatar" userId={item.userId} chatId={item.userId} onPress={{select: true}} />'))
expect(#both_report.errors == 0 and refused(both_emit), "an avatar row with both a user and a chat id is refused by the emitter")
local stray_report, stray_emit = check_and_emit(replace(list_text, '<Cell title={item.title} detail={item.key} accessory="disclosure" onPress={delegate.tapRow} />', '<Cell title={item.title} subtitle={item.key} accessory="disclosure" onPress={delegate.tapRow} />'))
expect(#stray_report.errors == 0 and refused(stray_emit), "a subtitle on a cell that is not an avatar is refused by the emitter")

local pick_report, pick_emit = check_and_emit(replace(list_text, '<Cell title={item.title} detail={item.key} accessory="disclosure" onPress={delegate.tapRow} />', '<Cell title={item.title} detail={item.key} accessory="disclosure" onPress={{pick: true}} />'))
expect(#pick_report.errors == 0, "a pick row passes the checker", table.concat(pick_report.errors, "; "))
local pick_files = pick_emit()
expect_has(pick_files["UGBusinessLocationController.h"], "@property (nonatomic, copy) void (^onPick)(id<UGBusinessLocationItem> item);", "a controller with a pick exposes a typed onPick block")
expect_has(pick_files["UGBusinessLocationController.m"], "action:^{ [weakSelf pickItem:item]; }]];", "a pick row calls pickItem: with its item")
expect_has(pick_files["UGBusinessLocationController.m"], "- (void)pickItem:(id<UGBusinessLocationItem>)item {", "pickItem: is implemented with the item type")
expect_has(pick_files["UGBusinessLocationController.m"], "\t[self.navigationController popViewControllerAnimated:YES];\n\tif (pick)\n\t\tpick(item);", "a pick pops first and then calls onPick")
expect(not has(list_files["UGBusinessLocationController.h"], "onPick"), "a controller without a pick has no onPick block")

local similar_text = io.readfile(path.join(APP_ROOT, "screens", "chat", "similar_bots.tsx"))
local similar_module = reader.parse_module(similar_text, "similar_bots.tsx")
local similar_report = checker.check_module(similar_module, catalog, "similar_bots.tsx")
expect(#similar_report.errors == 0, "the similar bots spec passes the checker", table.concat(similar_report.errors, "; "))
local similar_files = screen.emit_screen(similar_module, similar_report, "SimilarBots", start_page_options)
expect_has(similar_files["UGSimilarBotsController.m"], "UGTableSection *section1 = [UGTableSection sectionWithIdentifier:@\"section1\" header:countText footer:nil];", "the similar bots count is the section header")
expect_has(similar_files["UGSimilarBotsController.m"], "action:^{ [weakSelf pickItem:item]; }]];", "a similar bot row picks its item")
expect_has(similar_files["UGSimilarBotsController.m"], "section1.loadingFooter = UGStr_Chat_SimilarBotsLoading();", "the similar bots loading footer is localized")
expect(not has(similar_files["UGSimilarBotsController.m"], "- (void)save {"), "a screen without a save emits no save")
expect(not has(similar_files["UGSimilarBotsBridge.h"], "BOOL selected;"), "an item without a selected read has no selected property")

local styled_report, styled_emit = check_and_emit(replace(list_text, '<Cell title={item.title} detail={item.key} accessory="disclosure" onPress={delegate.tapRow} />', '<Cell title={item.title} accessory="checkmark" value={item.selected} titleStyle="bold17" onPress={{select: true}} />'))
expect(#styled_report.errors == 0, "a bold checkmark row passes the checker", table.concat(styled_report.errors, "; "))
expect_has(styled_emit()["UGBusinessLocationController.m"], "[[[[UGTableRow valueRowWithIdentifier:[NSString stringWithFormat:@\"section1_%lld\", (long long)item.userId] title:item.title detail:nil copyable:NO] tappedWith:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] styledWithTitleStyle:UGTableTextStyleBold17 detailStyle:UGTableTextStyleSystem detailLines:1 disclosed:NO] checkedWhen:item.selected]];", "a bold title style is set on a checkmark value row before it is checked")
local styled_bad_report, styled_bad_emit = check_and_emit(replace(list_text, '<Cell title={item.title} detail={item.key} accessory="disclosure" onPress={delegate.tapRow} />', '<Cell title={item.title} accessory="disclosure" titleStyle="bold17" onPress={delegate.tapRow} />'))
expect(#styled_bad_report.errors == 0 and refused(styled_bad_emit), "a title style on a cell that is not a checkmark is refused by the emitter")

local layout_text = io.readfile(path.join(APP_ROOT, "screens", "settings", "chat_list_layout.tsx"))
local layout_module = reader.parse_module(layout_text, "chat_list_layout.tsx")
local layout_report = checker.check_module(layout_module, catalog, "chat_list_layout.tsx")
expect(#layout_report.errors == 0, "the chat list layout spec passes the checker", table.concat(layout_report.errors, "; "))
local layout_files = screen.emit_screen(layout_module, layout_report, "ChatListLayout", start_page_options)
expect_has(layout_files["UGChatListLayoutController.m"], "UGTableSection *section1 = [UGTableSection sectionWithIdentifier:@\"section1\" header:nil footer:UGStr_ChatSettings_ChatListLayoutFooter()];", "the chat list layout footer is localized")
expect_has(layout_files["UGChatListLayoutController.m"], "styledWithTitleStyle:UGTableTextStyleBold17 detailStyle:UGTableTextStyleSystem detailLines:1 disclosed:NO] checkedWhen:item.selected]];", "a chat list layout row is bold and checked by its item")
expect_has(layout_files["UGChatListLayoutController.m"], "[weakSelf.bridge selectItem:item]; [weakSelf refreshScreen];", "a chat list layout row selects its item")
expect_has(layout_files["UGChatListLayoutBridge.h"], "- (void)selectItem:(id<UGChatListLayoutItem>)item;", "the chat list layout bridge takes the selected item")
expect_has(layout_files["UGChatListLayoutBridge.h"], "@property (nonatomic, readonly, assign) BOOL selected;", "every chat list layout item has a selected state")
expect(not has(layout_files["UGChatListLayoutBridge.h"], "- (void)save"), "the chat list layout has no save")

local icon_text = io.readfile(path.join(APP_ROOT, "screens", "settings", "folder_icon.tsx"))
local icon_module = reader.parse_module(icon_text, "folder_icon.tsx")
local icon_report = checker.check_module(icon_module, catalog, "folder_icon.tsx")
expect(#icon_report.errors == 0, "the folder icon spec passes the checker", table.concat(icon_report.errors, "; "))
local icon_files = screen.emit_screen(icon_module, icon_report, "FolderIcon", start_page_options)
expect_has(icon_files["UGFolderIconController.m"], "- (void)pickItem:(id<UGFolderIconItem>)item {", "a folder icon row picks its item")
expect_has(icon_files["UGFolderIconController.h"], "@property (nonatomic, copy) void (^onPick)(id<UGFolderIconItem> item);", "the folder icon controller exposes a typed onPick block")
expect(not has(icon_files["UGFolderIconBridge.h"], "selectItem"), "a folder icon screen with only a pick has no select method")

local heading_text = replace(replace(list_text, 'content: {rows: {list: "item"}},', 'content: {rows: {list: "item"}, heading: "text"},\n  derived: {heading: {bridge: "heading", args: []}},'), '<Screen title={{key: "Business.Location"}}', '<Screen title={dto.heading}')
local heading_report, heading_emit = check_and_emit(heading_text)
expect(#heading_report.errors == 0, "a derived screen title passes the checker", table.concat(heading_report.errors, "; "))
expect_has(heading_emit()["UGBusinessLocationController.m"], "screenWithTitle:heading copiedText:nil", "a screen title can be a derived text")
expect_has(heading_emit()["UGBusinessLocationBridge.h"], "- (NSString *)heading;", "a derived screen title is a bridge method")

local channels_text = io.readfile(path.join(APP_ROOT, "screens", "profile", "similar_channels.tsx"))
local channels_module = reader.parse_module(channels_text, "similar_channels.tsx")
local channels_report = checker.check_module(channels_module, catalog, "similar_channels.tsx")
expect(#channels_report.errors == 0, "the similar channels spec passes the checker", table.concat(channels_report.errors, "; "))
local channels_files = screen.emit_screen(channels_module, channels_report, "SimilarChannels", start_page_options)
expect_has(channels_files["UGSimilarChannelsController.m"], "screenWithTitle:titleText copiedText:nil", "the similar channels title is the derived count")
expect_has(channels_files["UGSimilarChannelsController.m"], "[UGTableRow chatAvatarRowWithIdentifier:", "a chat avatar row takes its chat id")
expect_has(channels_files["UGSimilarChannelsController.m"], "- (void)pickItem:(id<UGSimilarChannelsItem>)item {", "a similar channel row picks its item")
expect_has(channels_files["UGSimilarChannelsBridge.h"], "- (NSString *)titleText;", "the similar channels title is a bridge method")

local bar_screen = '<Screen title={{key: "Business.Location"}} tableStyle="grouped" fidelity="settings_grouped_reload">'
local dismiss_report, dismiss_emit = check_and_emit(replace(list_text, bar_screen, '<Screen title={{key: "Business.Location"}} tableStyle="grouped" fidelity="settings_grouped_reload" leftItem={{title: {key: "Common.Cancel"}, onPress: {dismiss: true}}}>'))
expect(#dismiss_report.errors == 0, "a left item that dismisses passes the checker", table.concat(dismiss_report.errors, "; "))
expect_has(dismiss_emit()["UGBusinessLocationController.m"], "screen.leftBarItems = @[ leftBarItem ];", "a left item is a left bar item")
expect_has(dismiss_emit()["UGBusinessLocationController.m"], "leftBarItem.action = ^{ [weakSelf.navigationController.presentingViewController dismissViewControllerAnimated:YES completion:nil]; };", "a dismissing left item dismisses the presenting controller")
local left_call_report, left_call_emit = check_and_emit(replace(list_text, bar_screen, '<Screen title={{key: "Business.Location"}} tableStyle="grouped" fidelity="settings_grouped_reload" leftItem={{title: {key: "Common.Cancel"}, onPress: delegate.cancelTapped}}>'))
expect(#left_call_report.errors == 0, "a left item that calls the bridge passes the checker", table.concat(left_call_report.errors, "; "))
expect_has(left_call_emit()["UGBusinessLocationController.m"], "leftBarItem.action = ^{ [weakSelf.bridge cancelTapped]; [weakSelf refreshScreen]; };", "a left item calls its bridge method")
expect_has(left_call_emit()["UGBusinessLocationBridge.h"], "- (void)cancelTapped;", "the bridge method of a left item is declared")
local right_call_report, right_call_emit = check_and_emit(replace(list_text, bar_screen, '<Screen title={{key: "Business.Location"}} tableStyle="grouped" fidelity="settings_grouped_reload" rightItem={{title: {key: "Common.Done"}, onPress: delegate.donePicker, enabled: true}}>'))
expect(#right_call_report.errors == 0, "a right item that calls the bridge passes the checker", table.concat(right_call_report.errors, "; "))
expect_has(right_call_emit()["UGBusinessLocationController.m"], "rightBarItem.action = ^{ [weakSelf.bridge donePicker]; [weakSelf refreshScreen]; };", "a right item calls its bridge method")
local left_bad_report, left_bad_emit = check_and_emit(replace(list_text, bar_screen, '<Screen title={{key: "Business.Location"}} tableStyle="grouped" fidelity="settings_grouped_reload" leftItem={{title: {key: "Common.Cancel"}, onPress: {dismiss: true}, enabled: true}}>'))
expect(#left_bad_report.errors == 0 and refused(left_bad_emit), "a left item with an enabled flag is refused by the emitter")

local label_text = io.readfile(path.join(APP_ROOT, "screens", "contacts", "phone_label.tsx"))
local label_module = reader.parse_module(label_text, "phone_label.tsx")
local label_report = checker.check_module(label_module, catalog, "phone_label.tsx")
expect(#label_report.errors == 0, "the phone label spec passes the checker", table.concat(label_report.errors, "; "))
local label_files = screen.emit_screen(label_module, label_report, "PhoneLabel", start_page_options)
expect_has(label_files["UGPhoneLabelController.m"], "leftBarItem.action = ^{ [weakSelf.navigationController.presentingViewController dismissViewControllerAnimated:YES completion:nil]; };", "the phone label cancel dismisses the presenting controller")
expect_has(label_files["UGPhoneLabelController.m"], "- (void)pickItem:(id<UGPhoneLabelItem>)item {", "a phone label row picks its label")
expect_has(label_files["UGPhoneLabelController.h"], "@property (nonatomic, copy) void (^onPick)(id<UGPhoneLabelItem> item);", "the phone label controller exposes a typed onPick block")
expect(not has(label_files["UGPhoneLabelBridge.h"], "selectItem"), "a phone label screen with only a pick has no select method")

local tone_text = io.readfile(path.join(APP_ROOT, "screens", "settings", "notification_tone.tsx"))
local tone_module = reader.parse_module(tone_text, "notification_tone.tsx")
local tone_report = checker.check_module(tone_module, catalog, "notification_tone.tsx")
expect(#tone_report.errors == 0, "the notification tone spec passes the checker", table.concat(tone_report.errors, "; "))
local tone_files = screen.emit_screen(tone_module, tone_report, "NotificationTone", start_page_options)
expect_has(tone_files["UGNotificationToneController.m"], "UGTableSection *section1 = [UGTableSection sectionWithIdentifier:@\"section1\" header:nil footer:UGStr_Notifications_ToneSectionFooter()];", "the notification tone footer is localized")
expect_has(tone_files["UGNotificationToneController.m"], "styledWithTitleStyle:UGTableTextStyleBold17 detailStyle:UGTableTextStyleSystem detailLines:1 disclosed:NO] checkedWhen:item.selected]];", "a notification tone row is bold and checked by its item")
expect_has(tone_files["UGNotificationToneController.m"], "[weakSelf.bridge selectItem:item]; [weakSelf refreshScreen];", "a notification tone row selects its item")
expect_has(tone_files["UGNotificationToneBridge.h"], "- (void)selectItem:(id<UGNotificationToneItem>)item;", "the notification tone bridge takes the selected item")

io.write(string.format("screen self-test: %d checks, %d failures\n", checks, failures))
if failures > 0 then
    raise("screen self-test failed")
end
