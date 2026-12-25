#import <Cocoa/Cocoa.h>

@protocol SFQuickPanelDelegate <NSObject>
- (void)quickPanelToggleAscii:(id)sender;
- (void)quickPanelTogglePunctuation:(id)sender;
- (void)quickPanelToggleFullShape:(id)sender;
- (void)quickPanelToggleTrad:(id)sender;
- (void)quickPanelToggleCodeHint:(id)sender;
- (void)quickPanelOpenSettings:(id)sender;
- (void)quickPanelSettingsChanged;
@end

@interface SFQuickPanel : NSObject
- (instancetype)initWithDelegate:(id<SFQuickPanelDelegate>)delegate;
- (void)setToolbarVisible:(BOOL)visible;
- (BOOL)isToolbarVisible;
- (void)showSettings;
- (void)refreshSettings;
- (void)updateToolbarAscii:(BOOL)ascii punctuation:(BOOL)punct fullShape:(BOOL)fullShape
                      trad:(BOOL)trad codeHint:(BOOL)codeHint;
@end
