#import "UIKit.h"

#pragma clang diagnostic ignored "-Wincomplete-implementation"
#pragma clang diagnostic ignored "-Warc-performSelector-leaks"
#pragma clang diagnostic ignored "-Wprotocol"

const UIEdgeInsets UIEdgeInsetsZero = {0, 0, 0, 0};
NSString *const UITableViewIndexSearch = @"{search}";

@implementation NSString (UIKit)

- (CGSize)sizeWithFont:(UIFont *)font {
    return CGSizeMake([self length] * 7, font.lineHeight);
}

@end
NSString *const UITextFieldTextDidChangeNotification = @"UITextFieldTextDidChangeNotification";

@interface UIControl ()
@property (nonatomic, strong) NSMutableArray *targets;
@end

@interface UIButton ()
@property (nonatomic, strong) NSMutableDictionary *titles;
@property (nonatomic, strong) NSMutableDictionary *images;
@end

@interface UIGestureRecognizer ()
@property (nonatomic, strong) NSMutableArray *targetStore;
@end

@interface UITableView ()
@property (nonatomic, assign) UITableViewStyle style;
@property (nonatomic, strong) NSMutableDictionary *cellStore;
@end

@interface UIViewController ()
@property (nonatomic, weak, readwrite) UINavigationController *navigationController;
- (void)loadViewIfNeeded;
@end

@implementation NSIndexPath (UIKitAdditions)

+ (NSIndexPath *)indexPathForRow:(NSInteger)row inSection:(NSInteger)section {
    NSUInteger indexes[2] = {(NSUInteger)section, (NSUInteger)row};
    return [NSIndexPath indexPathWithIndexes:indexes length:2];
}

- (NSInteger)row {
    return (NSInteger)[self indexAtPosition:1];
}

- (NSInteger)section {
    return (NSInteger)[self indexAtPosition:0];
}

@end

@interface UIColor ()
@property (nonatomic, assign) CGFloat red, green, blue, alpha;
@end

@implementation UIColor

+ (UIColor *)colorWithRed:(CGFloat)red green:(CGFloat)green blue:(CGFloat)blue alpha:(CGFloat)alpha {
    UIColor *colour = [UIColor new];
    colour.red = red;
    colour.green = green;
    colour.blue = blue;
    colour.alpha = alpha;
    return colour;
}

+ (UIColor *)colorWithWhite:(CGFloat)white alpha:(CGFloat)alpha {
    return [self colorWithRed:white green:white blue:white alpha:alpha];
}

+ (UIColor *)whiteColor { return [self colorWithWhite:1 alpha:1]; }
+ (UIColor *)blackColor { return [self colorWithWhite:0 alpha:1]; }
+ (UIColor *)clearColor { return [self colorWithWhite:0 alpha:0]; }
+ (UIColor *)lightGrayColor { return [self colorWithWhite:(CGFloat)(2.0 / 3.0) alpha:1]; }
+ (UIColor *)darkGrayColor { return [self colorWithWhite:(CGFloat)(1.0 / 3.0) alpha:1]; }
+ (UIColor *)grayColor { return [self colorWithWhite:0.5 alpha:1]; }
+ (UIColor *)redColor { return [self colorWithRed:1 green:0 blue:0 alpha:1]; }
+ (UIColor *)greenColor { return [self colorWithRed:0 green:1 blue:0 alpha:1]; }
+ (UIColor *)blueColor { return [self colorWithRed:0 green:0 blue:1 alpha:1]; }
+ (UIColor *)orangeColor { return [self colorWithRed:1 green:0.5 blue:0 alpha:1]; }

- (BOOL)getRed:(CGFloat *)red green:(CGFloat *)green blue:(CGFloat *)blue alpha:(CGFloat *)alpha {
    *red = self.red;
    *green = self.green;
    *blue = self.blue;
    *alpha = self.alpha;
    return YES;
}

- (UIColor *)colorWithAlphaComponent:(CGFloat)alpha {
    return [UIColor colorWithRed:self.red green:self.green blue:self.blue alpha:alpha];
}

@end

@interface UIFont ()
@property (nonatomic, assign) CGFloat pointSize;
@end

@implementation UIFont

+ (UIFont *)systemFontOfSize:(CGFloat)size {
    UIFont *font = [UIFont new];
    font.pointSize = size;
    return font;
}

+ (UIFont *)boldSystemFontOfSize:(CGFloat)size {
    return [self systemFontOfSize:size];
}

+ (UIFont *)italicSystemFontOfSize:(CGFloat)size {
    return [self systemFontOfSize:size];
}

+ (UIFont *)fontWithName:(NSString *)name size:(CGFloat)size {
    return [self systemFontOfSize:size];
}

@end

@implementation UIImage

+ (UIImage *)imageNamed:(NSString *)name {
    return nil;
}

+ (UIImage *)imageWithContentsOfFile:(NSString *)path {
    return nil;
}

@end

@implementation UIResponder

- (BOOL)becomeFirstResponder {
    return YES;
}

- (BOOL)resignFirstResponder {
    return YES;
}

- (BOOL)isFirstResponder {
    return NO;
}

@end

@interface UIView ()
@property (nonatomic, weak, readwrite) UIView *superview;
@property (nonatomic, strong) NSMutableArray *subviewStore;
@property (nonatomic, strong) NSMutableArray *gestureStore;
@end

@implementation UIView

- (instancetype)init {
    return [self initWithFrame:CGRectZero];
}

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super init];
    if (!self)
        return nil;
    _frame = frame;
    _bounds = CGRectMake(0, 0, frame.size.width, frame.size.height);
    _alpha = 1;
    _userInteractionEnabled = YES;
    _subviewStore = [NSMutableArray array];
    _gestureStore = [NSMutableArray array];
    return self;
}

- (NSArray *)subviews {
    return [self.subviewStore copy];
}

- (void)addSubview:(UIView *)view {
    [view removeFromSuperview];
    view.superview = self;
    [self.subviewStore addObject:view];
}

- (void)insertSubview:(UIView *)view atIndex:(NSInteger)index {
    [view removeFromSuperview];
    view.superview = self;
    [self.subviewStore insertObject:view atIndex:(NSUInteger)index];
}

- (void)insertSubview:(UIView *)view aboveSubview:(UIView *)sibling {
    [view removeFromSuperview];
    view.superview = self;
    NSUInteger index = [self.subviewStore indexOfObjectIdenticalTo:sibling];
    [self.subviewStore insertObject:view atIndex:index == NSNotFound ? self.subviewStore.count : index + 1];
}

- (void)bringSubviewToFront:(UIView *)view {
    [self.subviewStore removeObjectIdenticalTo:view];
    [self.subviewStore addObject:view];
}

- (void)removeFromSuperview {
    [self.superview.subviewStore removeObjectIdenticalTo:self];
    self.superview = nil;
}

- (UIView *)viewWithTag:(NSInteger)tag {
    if (self.tag == tag)
        return self;
    for (UIView *view in self.subviewStore) {
        UIView *found = [view viewWithTag:tag];
        if (found)
            return found;
    }
    return nil;
}

- (BOOL)isDescendantOfView:(UIView *)view {
    for (UIView *ancestor = self; ancestor; ancestor = ancestor.superview) {
        if (ancestor == view)
            return YES;
    }
    return NO;
}

- (BOOL)endEditing:(BOOL)force {
    return NO;
}

- (void)addGestureRecognizer:(UIGestureRecognizer *)recognizer {
    [self.gestureStore addObject:recognizer];
}

- (void)removeGestureRecognizer:(UIGestureRecognizer *)recognizer {
    [self.gestureStore removeObjectIdenticalTo:recognizer];
}

- (void)setNeedsLayout {
}

- (void)setNeedsDisplay {
}

- (void)layoutSubviews {
}

- (void)layoutIfNeeded {
}

@end

@implementation UIWindow
@end

@implementation UIControl

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (!self)
        return nil;
    self.enabled = YES;
    _targets = [NSMutableArray array];
    return self;
}

- (void)addTarget:(id)target action:(SEL)action forControlEvents:(UIControlEvents)controlEvents {
    [self.targets addObject:@[target ?: [NSNull null], [NSValue valueWithPointer:action], @(controlEvents)]];
}

- (void)removeTarget:(id)target action:(SEL)action forControlEvents:(UIControlEvents)controlEvents {
    NSMutableArray *kept = [NSMutableArray array];
    for (NSArray *entry in self.targets) {
        BOOL same = (entry[0] == target || target == nil) && [entry[1] pointerValue] == action;
        if (!same)
            [kept addObject:entry];
    }
    self.targets = kept;
}

- (void)sendActionsForControlEvents:(UIControlEvents)controlEvents {
    if (!self.enabled)
        return;
    for (NSArray *entry in [self.targets copy]) {
        if (!(([entry[2] unsignedIntegerValue]) & controlEvents))
            continue;
        id target = entry[0] == [NSNull null] ? nil : entry[0];
        SEL action = [entry[1] pointerValue];
        [target performSelector:action withObject:self];
    }
}

@end

@implementation UISwitch

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    return self;
}

- (void)setOn:(BOOL)on animated:(BOOL)animated {
    self.on = on;
}

@end

@implementation UIButton

+ (UIButton *)buttonWithType:(UIButtonType)buttonType {
    return [[UIButton alloc] initWithFrame:CGRectZero];
}

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (!self)
        return nil;
    _titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _imageView = [[UIImageView alloc] initWithFrame:CGRectZero];
    _titles = [NSMutableDictionary dictionary];
    _images = [NSMutableDictionary dictionary];
    return self;
}

- (void)setImage:(UIImage *)image forState:(UIControlState)state {
    if (image)
        self.images[@(state)] = image;
    else
        [self.images removeObjectForKey:@(state)];
}

- (UIImage *)imageForState:(UIControlState)state {
    return self.images[@(state)];
}

- (void)setTitle:(NSString *)title forState:(UIControlState)state {
    self.titles[@(state)] = title ?: @"";
    if (state == UIControlStateNormal)
        self.titleLabel.text = title;
}

- (NSString *)titleForState:(UIControlState)state {
    return self.titles[@(state)];
}

- (NSString *)currentTitle {
    return [self titleForState:UIControlStateNormal];
}

@end

@implementation UILabel

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (!self)
        return nil;
    self.enabled = YES;
    return self;
}

@end

@implementation UIImageView

- (instancetype)initWithImage:(UIImage *)image {
    self = [super init];
    if (!self)
        return nil;
    self.image = image;
    return self;
}

@end

@implementation UITextField

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (!self)
        return nil;
    self.enabled = YES;
    return self;
}

- (BOOL)becomeFirstResponder {
    _editing = YES;
    return YES;
}

- (BOOL)resignFirstResponder {
    _editing = NO;
    return YES;
}

+ (void)animateWithDuration:(NSTimeInterval)duration animations:(void (^)(void))animations {
    if (animations)
        animations();
}

+ (void)animateWithDuration:(NSTimeInterval)duration animations:(void (^)(void))animations completion:(void (^)(BOOL finished))completion {
    if (animations)
        animations();
    if (completion)
        completion(YES);
}

@end

@implementation UITextView

- (BOOL)becomeFirstResponder {
    _editing = YES;
    return YES;
}

- (BOOL)resignFirstResponder {
    _editing = NO;
    return YES;
}

@end

@implementation UIActivityIndicatorView

- (instancetype)initWithActivityIndicatorStyle:(UIActivityIndicatorViewStyle)style {
    return [super initWithFrame:CGRectZero];
}

- (void)startAnimating {
    _animating = YES;
}

- (void)stopAnimating {
    _animating = NO;
}

@end

@implementation UISearchBar
@end

@implementation UIGestureRecognizer

- (instancetype)initWithTarget:(id)target action:(SEL)action {
    self = [super init];
    if (!self)
        return nil;
    self.enabled = YES;
    _targetStore = [NSMutableArray arrayWithObject:@[target ?: [NSNull null], [NSValue valueWithPointer:action]]];
    return self;
}

- (void)addTarget:(id)target action:(SEL)action {
    [self.targetStore addObject:@[target ?: [NSNull null], [NSValue valueWithPointer:action]]];
}

@end

@implementation UILongPressGestureRecognizer
@end

@implementation UIBarButtonItem

- (instancetype)initWithTitle:(NSString *)title style:(UIBarButtonItemStyle)style target:(id)target action:(SEL)action {
    self = [super init];
    if (!self)
        return nil;
    _title = title;
    _style = style;
    _target = target;
    _action = action;
    self.enabled = YES;
    return self;
}

- (instancetype)initWithBarButtonSystemItem:(UIBarButtonSystemItem)systemItem target:(id)target action:(SEL)action {
    self = [super init];
    if (!self)
        return nil;
    _target = target;
    _action = action;
    self.enabled = YES;
    return self;
}

- (instancetype)initWithCustomView:(UIView *)customView {
    self = [super init];
    if (!self)
        return nil;
    _customView = customView;
    self.enabled = YES;
    return self;
}

@end

@implementation UINavigationItem

- (instancetype)initWithTitle:(NSString *)title {
    self = [super init];
    if (!self)
        return nil;
    _title = title;
    return self;
}

- (void)setRightBarButtonItems:(NSArray *)items animated:(BOOL)animated {
    self.rightBarButtonItems = items;
}

- (void)setLeftBarButtonItems:(NSArray *)items animated:(BOOL)animated {
    self.leftBarButtonItems = items;
}

@end

@implementation UINavigationBar
@end

@implementation UIViewController

@synthesize view = _view;
@synthesize viewLoaded = _viewLoaded;

- (instancetype)initWithNibName:(NSString *)nibName bundle:(NSBundle *)bundle {
    self = [super init];
    if (!self)
        return nil;
    _navigationItem = [UINavigationItem new];
    _edgesForExtendedLayout = UIRectEdgeAll;
    return self;
}

- (UIView *)view {
    [self loadViewIfNeeded];
    return _view;
}

- (void)loadViewIfNeeded {
    if (_viewLoaded)
        return;
    _viewLoaded = YES;
    _view = [[UIView alloc] initWithFrame:CGRectZero];
    [self viewDidLoad];
}

- (void)viewDidLoad {
}

- (void)viewWillAppear:(BOOL)animated {
}

- (void)viewDidAppear:(BOOL)animated {
}

- (void)viewDidLayoutSubviews {
}

- (void)presentViewController:(UIViewController *)controller animated:(BOOL)animated completion:(void (^)(void))completion {
}

- (void)dismissViewControllerAnimated:(BOOL)animated completion:(void (^)(void))completion {
}

@end

@implementation UINavigationController

- (instancetype)initWithRootViewController:(UIViewController *)rootViewController {
    self = [super initWithNibName:nil bundle:nil];
    if (!self)
        return nil;
    _navigationBar = [UINavigationBar new];
    _viewControllers = @[];
    [self pushViewController:rootViewController animated:NO];
    return self;
}

- (UIViewController *)topViewController {
    return self.viewControllers.lastObject;
}

- (void)pushViewController:(UIViewController *)controller animated:(BOOL)animated {
    controller.navigationController = self;
    self.viewControllers = [self.viewControllers arrayByAddingObject:controller];
}

- (UIViewController *)popViewControllerAnimated:(BOOL)animated {
    UIViewController *top = self.viewControllers.lastObject;
    if (!top)
        return nil;
    top.navigationController = nil;
    self.viewControllers = [self.viewControllers subarrayWithRange:NSMakeRange(0, self.viewControllers.count - 1)];
    return top;
}

- (void)setNavigationBarHidden:(BOOL)hidden animated:(BOOL)animated {
}

@end

@implementation UITapGestureRecognizer
@end

@implementation UIPageControl
@end

@implementation UIScrollView
@end

@implementation UITableView

- (instancetype)initWithFrame:(CGRect)frame style:(UITableViewStyle)style {
    self = [super initWithFrame:frame];
    if (!self)
        return nil;
    _style = style;
    _cellStore = [NSMutableDictionary dictionary];
    _rowHeight = 44;
    return self;
}

- (void)reloadData {
    [self.cellStore removeAllObjects];
    NSInteger sections = [self numberOfSections];
    for (NSInteger section = 0; section < sections; section++) {
        NSInteger rows = [self numberOfRowsInSection:section];
        for (NSInteger row = 0; row < rows; row++) {
            NSIndexPath *path = [NSIndexPath indexPathForRow:row inSection:section];
            self.cellStore[path] = [self.dataSource tableView:self cellForRowAtIndexPath:path];
        }
    }
}

- (NSInteger)numberOfSections {
    if ([self.dataSource respondsToSelector:@selector(numberOfSectionsInTableView:)])
        return [self.dataSource numberOfSectionsInTableView:self];
    return 1;
}

- (NSInteger)numberOfRowsInSection:(NSInteger)section {
    return [self.dataSource tableView:self numberOfRowsInSection:section];
}

- (UITableViewCell *)cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    return self.cellStore[indexPath];
}

- (NSIndexPath *)indexPathForCell:(UITableViewCell *)cell {
    for (NSIndexPath *path in self.cellStore) {
        if (self.cellStore[path] == cell)
            return path;
    }
    return nil;
}

- (UITableViewCell *)dequeueReusableCellWithIdentifier:(NSString *)identifier {
    return nil;
}

- (void)deselectRowAtIndexPath:(NSIndexPath *)indexPath animated:(BOOL)animated {
}

- (void)beginUpdates {
}

- (void)endUpdates {
}

- (void)insertRowsAtIndexPaths:(NSArray *)indexPaths withRowAnimation:(UITableViewRowAnimation)animation {
    [self reloadData];
}

- (void)deleteRowsAtIndexPaths:(NSArray *)indexPaths withRowAnimation:(UITableViewRowAnimation)animation {
    [self reloadData];
}

- (void)reloadRowsAtIndexPaths:(NSArray *)indexPaths withRowAnimation:(UITableViewRowAnimation)animation {
    [self reloadData];
}

- (UIView *)headerViewForSection:(NSInteger)section {
    id<UITableViewDelegate> delegate = (id<UITableViewDelegate>)self.delegate;
    return [delegate respondsToSelector:@selector(tableView:viewForHeaderInSection:)] ? [delegate tableView:self viewForHeaderInSection:section] : nil;
}

- (UIView *)footerViewForSection:(NSInteger)section {
    id<UITableViewDelegate> delegate = (id<UITableViewDelegate>)self.delegate;
    return [delegate respondsToSelector:@selector(tableView:viewForFooterInSection:)] ? [delegate tableView:self viewForFooterInSection:section] : nil;
}

@end

@implementation UITableViewCell

@synthesize accessoryView = _accessoryView;

- (void)setAccessoryView:(UIView *)accessoryView {
    [_accessoryView removeFromSuperview];
    _accessoryView = accessoryView;
    if (accessoryView)
        [self addSubview:accessoryView];
}

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
    self = [super initWithFrame:CGRectZero];
    if (!self)
        return nil;
    _reuseIdentifier = reuseIdentifier;
    _contentView = [[UIView alloc] initWithFrame:CGRectZero];
    _textLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _detailTextLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _imageView = [[UIImageView alloc] initWithFrame:CGRectZero];
    [self addSubview:_contentView];
    return self;
}

- (void)prepareForReuse {
}

- (void)setSelected:(BOOL)selected animated:(BOOL)animated {
    self.selected = selected;
}

- (void)setEditing:(BOOL)editing animated:(BOOL)animated {
}

@end

@implementation UITableViewController

- (instancetype)initWithStyle:(UITableViewStyle)style {
    self = [super initWithNibName:nil bundle:nil];
    if (!self)
        return nil;
    _tableView = [[UITableView alloc] initWithFrame:CGRectZero style:style];
    _tableView.dataSource = self;
    _tableView.delegate = self;
    return self;
}

- (UITableView *)tableView {
    [self loadViewIfNeeded];
    return _tableView;
}

- (UIView *)view {
    return self.tableView;
}

@end

@implementation UIRefreshControl

- (void)beginRefreshing {
    _refreshing = YES;
}

- (void)endRefreshing {
    _refreshing = NO;
}

@end

@implementation UIApplication

+ (UIApplication *)sharedApplication {
    static UIApplication *application;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        application = [UIApplication new];
    });
    return application;
}

@end

@implementation UIPasteboard

+ (UIPasteboard *)generalPasteboard {
    static UIPasteboard *pasteboard;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        pasteboard = [UIPasteboard new];
    });
    return pasteboard;
}

@end

@implementation UIScreen

+ (UIScreen *)mainScreen {
    static UIScreen *screen;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        screen = [UIScreen new];
        screen->_bounds = CGRectMake(0, 0, 320, 480);
        screen->_scale = 1;
    });
    return screen;
}

@end
