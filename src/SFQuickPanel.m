#import "SFQuickPanel.h"
#import "SFCandidateTheme.h"

@interface SFQuickPanel () <NSWindowDelegate>
@property (nonatomic, weak) id<SFQuickPanelDelegate> delegate;
@property (nonatomic, strong) NSPanel *toolbar;
@property (nonatomic, strong) NSWindow *settings;
@property (nonatomic, strong) NSMutableDictionary<NSString *, NSButton *> *checks;
@property (nonatomic, strong) NSPopUpButton *themePicker;
@property (nonatomic, strong) NSMutableDictionary<NSString *, NSButton *> *toolbarButtons;
@end

@implementation SFQuickPanel

- (instancetype)initWithDelegate:(id<SFQuickPanelDelegate>)delegate
{
    if ((self = [super init])) {
        _delegate = delegate;
        _checks = [NSMutableDictionary dictionary];
        _toolbarButtons = [NSMutableDictionary dictionary];
        [self buildToolbar];
        [self buildSettings];
    }
    return self;
}

- (NSButton *)button:(NSString *)title action:(SEL)action
{
    NSButton *button = [NSButton buttonWithTitle:title target:self.delegate action:action];
    button.bezelStyle = NSBezelStyleRounded;
    button.controlSize = NSControlSizeSmall;
    return button;
}

- (void)buildToolbar
{
    NSView *content = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 390, 42)];
    NSStackView *stack = [[NSStackView alloc] initWithFrame:NSMakeRect(8, 5, 374, 32)];
    stack.orientation = NSUserInterfaceLayoutOrientationHorizontal;
    stack.spacing = 5;
    NSArray *items = @[
        @[@"中 / 英", NSStringFromSelector(@selector(quickPanelToggleAscii:))],
        @[@"标点", NSStringFromSelector(@selector(quickPanelTogglePunctuation:))],
        @[@"全角", NSStringFromSelector(@selector(quickPanelToggleFullShape:))],
        @[@"简 / 繁", NSStringFromSelector(@selector(quickPanelToggleTrad:))],
        @[@"编码", NSStringFromSelector(@selector(quickPanelToggleCodeHint:))],
        @[@"设置", NSStringFromSelector(@selector(quickPanelOpenSettings:))]
    ];
    for (NSArray *item in items) {
        NSButton *button = [self button:item[0] action:NSSelectorFromString(item[1])];
        [stack addArrangedSubview:button];
        [self.toolbarButtons setObject:button forKey:item[0]];
    }
    [content addSubview:stack];
    _toolbar = [[NSPanel alloc] initWithContentRect:NSMakeRect(0, 0, 390, 42)
                                          styleMask:NSWindowStyleMaskBorderless | NSWindowStyleMaskNonactivatingPanel
                                            backing:NSBackingStoreBuffered defer:NO];
    _toolbar.contentView = content;
    _toolbar.backgroundColor = [NSColor windowBackgroundColor];
    _toolbar.alphaValue = 0.96;
    _toolbar.hasShadow = YES;
    _toolbar.level = NSFloatingWindowLevel;
    _toolbar.movableByWindowBackground = YES;
    _toolbar.collectionBehavior = NSWindowCollectionBehaviorCanJoinAllSpaces | NSWindowCollectionBehaviorIgnoresCycle;
    _toolbar.delegate = self;

    NSString *saved = [[NSUserDefaults standardUserDefaults] stringForKey:@"FloatingToolbarFrame"];
    if (saved.length) [_toolbar setFrame:NSRectFromString(saved) display:NO];
    else {
        NSRect visible = NSApp.mainWindow.screen.visibleFrame;
        if (NSIsEmptyRect(visible)) visible = NSScreen.mainScreen.visibleFrame;
        [_toolbar setFrameOrigin:NSMakePoint(NSMaxX(visible) - 410, NSMaxY(visible) - 80)];
    }
}

- (void)buildSettings
{
    NSView *content = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 430, 430)];
    NSStackView *stack = [[NSStackView alloc] initWithFrame:NSMakeRect(24, 20, 382, 390)];
    stack.orientation = NSUserInterfaceLayoutOrientationVertical;
    stack.alignment = NSLayoutAttributeLeading;
    stack.spacing = 12;
    [content addSubview:stack];

    NSTextField *title = [NSTextField labelWithString:@"SimpleFly 设置"];
    title.font = [NSFont boldSystemFontOfSize:22];
    [stack addArrangedSubview:title];

    [stack addArrangedSubview:[NSTextField labelWithString:@"输入"]];
    [self addCheck:@"四码唯一时自动上屏" key:@"AutoCommit4" to:stack];
    [self addCheck:@"显示前缀补全候选" key:@"EnableCompletion" to:stack];
    [self addCheck:@"启动时使用英文模式" key:@"InitialAsciiMode" to:stack];
    [self addCheck:@"使用英文标点" key:@"PunctAscii" to:stack];
    [self addCheck:@"使用全角" key:@"FullShape" to:stack];
    [self addCheck:@"启动时输出繁体" key:@"OutputTrad" to:stack];
    [self addCheck:@"拼音查编码选字后退出" key:@"ReverseModeAutoExit" to:stack];

    [stack addArrangedSubview:[NSTextField labelWithString:@"候选窗"]];
    [self addCheck:@"候选下方显示音形编码" key:@"CodeHint" to:stack];
    [self addCheck:@"候选窗跟随系统亮暗" key:@"ThemeAuto" to:stack];
    [self addCheck:@"显示悬浮工具栏" key:@"FloatingToolbarEnabled" to:stack];

    NSStackView *themeRow = [[NSStackView alloc] initWithFrame:NSZeroRect];
    themeRow.orientation = NSUserInterfaceLayoutOrientationHorizontal;
    themeRow.spacing = 8;
    [themeRow addArrangedSubview:[NSTextField labelWithString:@"候选窗主题"]];
    _themePicker = [[NSPopUpButton alloc] initWithFrame:NSZeroRect pullsDown:NO];
    for (NSString *name in [SFCandidateTheme allThemeNames]) [_themePicker addItemWithTitle:name];
    [_themePicker setTarget:self];
    [_themePicker setAction:@selector(themeChanged:)];
    [themeRow addArrangedSubview:_themePicker];
    [stack addArrangedSubview:themeRow];

    _settings = [[NSWindow alloc] initWithContentRect:NSMakeRect(0, 0, 430, 430)
                                            styleMask:NSWindowStyleMaskTitled | NSWindowStyleMaskClosable
                                              backing:NSBackingStoreBuffered defer:NO];
    _settings.title = @"SimpleFly 设置";
    _settings.contentView = content;
    _settings.releasedWhenClosed = NO;
}

- (void)addCheck:(NSString *)title key:(NSString *)key to:(NSStackView *)stack
{
    NSButton *button = [NSButton checkboxWithTitle:title target:self action:@selector(checkChanged:)];
    button.identifier = key;
    [_checks setObject:button forKey:key];
    [stack addArrangedSubview:button];
}

- (void)refreshSettings
{
    NSUserDefaults *d = NSUserDefaults.standardUserDefaults;
    for (NSString *key in _checks) _checks[key].state = [d boolForKey:key] ? NSControlStateValueOn : NSControlStateValueOff;
    NSString *theme = [d stringForKey:@"Theme"] ?: @"metro";
    if ([_themePicker itemWithTitle:theme]) [_themePicker selectItemWithTitle:theme];
}

- (void)setToolbarVisible:(BOOL)visible
{
    if (visible) [_toolbar orderFrontRegardless];
    else [_toolbar orderOut:nil];
}

- (BOOL)isToolbarVisible { return _toolbar.isVisible; }

- (void)updateToolbarAscii:(BOOL)ascii punctuation:(BOOL)punct fullShape:(BOOL)fullShape
                      trad:(BOOL)trad codeHint:(BOOL)codeHint
{
    _toolbarButtons[@"中 / 英"].title = ascii ? @"英文" : @"中文";
    _toolbarButtons[@"标点"].title = punct ? @"英文标点" : @"中文标点";
    _toolbarButtons[@"全角"].title = fullShape ? @"全角" : @"半角";
    _toolbarButtons[@"简 / 繁"].title = trad ? @"繁体输出" : @"简体输出";
    _toolbarButtons[@"编码"].title = codeHint ? @"编码提示开" : @"编码提示关";
}

- (void)showSettings
{
    [self refreshSettings];
    [NSApp activateIgnoringOtherApps:YES];
    [_settings center];
    [_settings makeKeyAndOrderFront:nil];
}

- (void)checkChanged:(NSButton *)sender
{
    NSString *key = sender.identifier;
    if (key) [NSUserDefaults.standardUserDefaults setBool:(sender.state == NSControlStateValueOn) forKey:key];
    [self.delegate quickPanelSettingsChanged];
    if ([key isEqualToString:@"FloatingToolbarEnabled"])
        [self setToolbarVisible:(sender.state == NSControlStateValueOn)];
}

- (void)themeChanged:(id)sender
{
    [NSUserDefaults.standardUserDefaults setObject:_themePicker.titleOfSelectedItem forKey:@"Theme"];
    [NSUserDefaults.standardUserDefaults setBool:NO forKey:@"ThemeAuto"];
    [self refreshSettings];
    [self.delegate quickPanelSettingsChanged];
}

- (void)windowDidMove:(NSNotification *)notification
{
    if (notification.object == _toolbar)
        [NSUserDefaults.standardUserDefaults setObject:NSStringFromRect(_toolbar.frame) forKey:@"FloatingToolbarFrame"];
}

@end
