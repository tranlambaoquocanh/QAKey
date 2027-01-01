//
//  AppDelegate.m
//  ModernKey
//
//  Created by Tuyen on 1/18/19.
//  Copyright © 2019 Tuyen Mai. All rights reserved.
//

#import <AppKit/AppKit.h>
#import <Carbon/Carbon.h>
#import <Cocoa/Cocoa.h>
#import <ServiceManagement/ServiceManagement.h>
#include <libproc.h>
#include <sys/proc_info.h>
#import "AppDelegate.h"
#import "OpenKeyManager.h"
#import "MJAccessibilityUtils.h"
#import "QAKey-Swift.h"

AppDelegate* appDelegate;
extern void OpenKeyInit(void);
extern void OnTableCodeChange(void);
extern void OnInputMethodChanged(void);
extern void RequestNewSession(void);
extern void OnActiveAppChanged(void);

//see document in Engine.h
int vLanguage = 1;
int vInputType = 0;
int vFreeMark = 0;
int vCodeTable = 0;
int vCheckSpelling = 1;
int vUseModernOrthography = 1;
int vQuickTelex = 0;
#define DEFAULT_SWITCH_STATUS 0x7A000206 //default option + z
int vSwitchKeyStatus = DEFAULT_SWITCH_STATUS;
int vRestoreIfWrongSpelling = 0;
int vFixRecommendBrowser = 1;
int vUseMacro = 1;
int vUseMacroInEnglishMode = 1;
int vAutoCapsMacro = 0;
int vSendKeyStepByStep = 0;
int vUseSmartSwitchKey = 1;
int vUpperCaseFirstChar = 0;
int vTempOffSpelling = 0;
int vAllowConsonantZFWJ = 0;
int vQuickStartConsonant = 0;
int vQuickEndConsonant = 0;
int vRememberCode = 1; //new on version 2.0
int vOtherLanguage = 1; //new on version 2.0
int vTempOffOpenKey = 0; //new on version 2.0

int vShowIconOnDock = 0; //new on version 2.0

int vPerformLayoutCompat = 0;

int vFixChromiumBrowser = 1;

extern int convertToolHotKey;
extern BOOL UpdateExcludedApp(void);
extern bool convertToolDontAlertWhenCompleted;

@interface AppDelegate () <NSMenuDelegate>

@end


@implementation AppDelegate {
    NSStatusItem *statusItem;
    NSMenu *theMenu;
    NSMenuItem *mnuPermission, *mnuPermissionSeparator;
    NSMenuItem *mnuUpdate;
    NSMenuItem *mnuVietnamese;
    NSMenuItem *mnuInputType, *mnuCodeTable;
    NSMenuItem *mnuQuickConvert;
    NSTimer *permissionTimer;
}

- (void)applicationDidFinishLaunching:(NSNotification *)aNotification {
    appDelegate = self;
    
    [self registerSupportedNotification];
    
    //set quick tooltip
    [[NSUserDefaults standardUserDefaults] setObject: [NSNumber numberWithInt: 50]
                                              forKey: @"NSInitialToolTipDelay"];
    
    //check whether this app has been launched before that or not
    //Only check instances owned by current user (for multi-user/Fast User Switching support)
    uid_t currentUID = getuid();
    NSArray<NSRunningApplication *>* runningApps = [[NSWorkspace sharedWorkspace] runningApplications];
    pid_t myPID = [[NSProcessInfo processInfo] processIdentifier];
    BOOL alreadyRunning = NO;

    for (NSRunningApplication *app in runningApps) {
        if (([app.bundleIdentifier isEqualToString:OPENKEY_BUNDLE] || [app.bundleIdentifier isEqualToString:QAKEY_BUNDLE]) &&
            app.processIdentifier != myPID) {
            pid_t pid = app.processIdentifier;
            struct proc_bsdinfo proc;
            int size = proc_pidinfo(pid, PROC_PIDTBSDINFO, 0, &proc, sizeof(proc));
            if (size == sizeof(proc) && proc.pbi_uid == currentUID) {
                alreadyRunning = YES;
                break;
            }
        }
    }

    if (alreadyRunning) {
        NSAlert *alert = [[NSAlert alloc] init];
        [alert setMessageText:@"OpenKey hoặc QAKey đang chạy"];
        [alert setInformativeText:@"Hãy thoát bộ gõ đang chạy rồi mở lại QAKey."];
        [alert.window setLevel:NSStatusWindowLevel];
        [alert runModal];
        [NSApp terminate:nil];
        return;
    }
    
    [self loadSavedData];
    if (vShowIconOnDock)
        [NSApp setActivationPolicy: NSApplicationActivationPolicyRegular];
    [self createStatusBarMenu];
    [QAUpdater.shared startChecking];
    
    if ([self startTyping]) {
        if ([[NSUserDefaults standardUserDefaults] integerForKey:@"ShowUIOnStartup"] == 1)
            [self onControlPanelSelected];
    } else {
        //no need to open the app again: it starts as soon as the permission is given
        [QASettings showSetup];
        permissionTimer = [NSTimer scheduledTimerWithTimeInterval:1 repeats:YES block:^(NSTimer *timer) {
            if ([self startTyping])
                [timer invalidate];
            [QASettings refresh];
        }];
    }
}

-(void)loadSavedData {
    NSUserDefaults *prefs = [NSUserDefaults standardUserDefaults];
    [prefs registerDefaults:@{@"FixChromiumAddressBar": @1, @"ShowSwitchPopup": @1, @"AutoCheckUpdates": @1}]; //a new name: OpenKey's unfinished version was saved as off
    if (![prefs boolForKey:@"NonFirstTime"])
        [self loadDefaultConfig];
    [prefs setInteger:1 forKey:@"NonFirstTime"];
    vShowIconOnDock = (int)[prefs integerForKey:@"vShowIconOnDock"];
    OpenKeyInit();
    [self applyAppearance];
    [self fillData];
}

-(BOOL)startTyping {
    BOOL running = MJAccessibilityIsEnabled() && [OpenKeyManager initEventTap];
    mnuPermission.hidden = mnuPermissionSeparator.hidden = running;
    return running;
}

- (BOOL)applicationShouldHandleReopen:(NSApplication *)sender hasVisibleWindows:(BOOL)flag {
    [self onControlPanelSelected];
    return YES;
}

- (void)applicationWillTerminate:(NSNotification *)aNotification {
    // Insert code here to tear down your application
}

#pragma mark -StatusBar menu

///The app icon in small: a key inside its frame, "V" for Vietnamese and "E" for English.
///One colour, black or white, picked by the menu bar.
NSImage *menuBarKey(BOOL vietnamese) {
    NSImage *image = [NSImage imageWithSize:NSMakeSize(18, 18) flipped:NO drawingHandler:^BOOL(NSRect rect) {
        CGContextRef context = NSGraphicsContext.currentContext.CGContext;
        NSBezierPath *key = [NSBezierPath bezierPathWithRoundedRect:NSInsetRect(rect, 2.5, 2.5) xRadius:3 yRadius:3];
        NSBezierPath *frame = [NSBezierPath bezierPathWithRoundedRect:NSInsetRect(rect, 0.5, 0.5) xRadius:4.75 yRadius:4.75];
        frame.lineWidth = 1;
        [NSColor.blackColor set];
        [frame stroke];
        [key fill];
        //centred by the shape of the letter, not by the line box, which has more room below than above
        NSFontDescriptor *rounded = [[NSFont systemFontOfSize:11 weight:NSFontWeightHeavy].fontDescriptor fontDescriptorWithDesign:NSFontDescriptorSystemDesignRounded];
        NSDictionary *style = @{NSFontAttributeName: [NSFont fontWithDescriptor:rounded size:11], NSForegroundColorAttributeName: NSColor.blackColor};
        CTLineRef line = CTLineCreateWithAttributedString((__bridge CFAttributedStringRef)[[NSAttributedString alloc] initWithString:vietnamese ? @"V" : @"E" attributes:style]);
        CGRect ink = CTLineGetBoundsWithOptions(line, kCTLineBoundsUseGlyphPathBounds);
        CGContextSetBlendMode(context, kCGBlendModeDestinationOut);
        CGContextSetTextPosition(context, NSMidX(rect) - CGRectGetMidX(ink), NSMidY(rect) - CGRectGetMidY(ink));
        CTLineDraw(line, context);
        CFRelease(line);
        return YES;
    }];
    image.template = YES;
    image.accessibilityDescription = vietnamese ? @"QAKey: tiếng Việt" : @"QAKey: tiếng Anh";
    return image;
}

-(NSMenuItem*)addItem:(NSString*)title action:(SEL)action symbol:(NSString*)symbol {
    NSMenuItem *item = [theMenu addItemWithTitle:title action:action keyEquivalent:@""];
    item.target = self;
    if (symbol)
        item.image = [NSImage imageWithSystemSymbolName:symbol accessibilityDescription:nil];
    return item;
}

-(NSMenuItem*)addSubmenu:(NSString*)title symbol:(NSString*)symbol names:(NSArray<NSString*>*)names action:(SEL)action {
    NSMenuItem *parent = [self addItem:title action:nil symbol:symbol];
    parent.submenu = [[NSMenu alloc] initWithTitle:title];
    [names enumerateObjectsUsingBlock:^(NSString *name, NSUInteger i, BOOL *stop) {
        NSMenuItem *item = [parent.submenu addItemWithTitle:name action:action keyEquivalent:@""];
        item.target = self;
        item.tag = i;
    }];
    return parent;
}

-(NSMenu*)createMenu {
    theMenu = [[NSMenu alloc] initWithTitle:@"QAKey"];
    mnuPermission = [self addItem:@"Cấp quyền Trợ năng…" action:@selector(onPermissionSelected) symbol:@"exclamationmark.triangle"];
    mnuPermissionSeparator = [NSMenuItem separatorItem];
    [theMenu addItem:mnuPermissionSeparator];
    mnuPermission.hidden = mnuPermissionSeparator.hidden = YES;
    
    mnuVietnamese = [self addItem:@"Gõ tiếng Việt" action:@selector(onInputMethodSelected) symbol:nil];
    [theMenu addItem:[NSMenuItem separatorItem]];
    mnuInputType = [self addSubmenu:@"Kiểu gõ" symbol:@"keyboard" names:[QASettings inputTypes] action:@selector(onInputTypeSelected:)];
    mnuCodeTable = [self addSubmenu:@"Bảng mã" symbol:@"textformat" names:[QASettings codeTables] action:@selector(onCodeSelected:)];
    [theMenu addItem:[NSMenuItem separatorItem]];
    mnuQuickConvert = [self addItem:@"Chuyển mã chữ vừa sao chép" action:@selector(onQuickConvert) symbol:@"arrow.left.arrow.right"];
    [self addItem:@"Gõ tắt…" action:@selector(onMacroSelected) symbol:@"text.append"];
    [theMenu addItem:[NSMenuItem separatorItem]];
    mnuUpdate = [self addItem:@"" action:@selector(onAboutSelected) symbol:@"arrow.down.circle"];
    theMenu.delegate = self;
    [self menuNeedsUpdate:theMenu];
    [self addItem:@"Cài đặt…" action:@selector(onControlPanelSelected) symbol:@"gearshape"].keyEquivalent = @",";
    [self addItem:@"Giới thiệu QAKey" action:@selector(onAboutSelected) symbol:@"info.circle"];
    [theMenu addItem:[NSMenuItem separatorItem]];
    [theMenu addItemWithTitle:@"Thoát QAKey" action:@selector(terminate:) keyEquivalent:@"q"];
    [self fillData];
    [self setQuickConvertString];
    return theMenu;
}

- (void)menuNeedsUpdate:(NSMenu *)menu {
    NSString *title = QAUpdater.shared.menuTitle;
    mnuUpdate.title = title ?: @"";
    mnuUpdate.hidden = title == nil;
}

-(void)createStatusBarMenu {
    statusItem = [[NSStatusBar systemStatusBar] statusItemWithLength:NSVariableStatusItemLength];
    statusItem.menu = [self createMenu];
    [self fillData];
    [self updateExcludedApp];
}

///Shows a shortcut in the menu the way macOS does. Shortcuts made of modifier keys alone cannot be shown there.
static void showShortcut(NSMenuItem *item, int shortcut) {
    BOOL hasKey = (shortcut & 0xFF) != 0xFE;
    unichar key = (shortcut & 0xFF) == kVK_Space ? ' ' : (shortcut >> 24) & 0xFF;
    item.keyEquivalent = hasKey ? [NSString stringWithCharacters:&key length:1].lowercaseString : @"";
    item.keyEquivalentModifierMask = (shortcut & 0x100 ? NSEventModifierFlagControl : 0) | (shortcut & 0x200 ? NSEventModifierFlagOption : 0) |
                                     (shortcut & 0x400 ? NSEventModifierFlagCommand : 0) | (shortcut & 0x800 ? NSEventModifierFlagShift : 0);
}

-(void)setQuickConvertString {
    showShortcut(mnuQuickConvert, convertToolHotKey);
}

-(void)loadDefaultConfig {
    vLanguage = 1; [[NSUserDefaults standardUserDefaults] setInteger:vLanguage forKey:@"InputMethod"];
    vInputType = 0; [[NSUserDefaults standardUserDefaults] setInteger:vInputType forKey:@"InputType"];
    vFreeMark = 0; [[NSUserDefaults standardUserDefaults] setInteger:vFreeMark forKey:@"FreeMark"];
    vCheckSpelling = 1; [[NSUserDefaults standardUserDefaults] setInteger:vCheckSpelling forKey:@"Spelling"];
    vCodeTable = 0; [[NSUserDefaults standardUserDefaults] setInteger:vCodeTable forKey:@"CodeTable"];
    vSwitchKeyStatus = DEFAULT_SWITCH_STATUS; [[NSUserDefaults standardUserDefaults] setInteger:vCodeTable forKey:@"SwitchKeyStatus"];
    vQuickTelex = 0; [[NSUserDefaults standardUserDefaults] setInteger:vQuickTelex forKey:@"QuickTelex"];
    vUseModernOrthography = 0; [[NSUserDefaults standardUserDefaults] setInteger:vUseModernOrthography forKey:@"ModernOrthography"];
    vRestoreIfWrongSpelling = 0; [[NSUserDefaults standardUserDefaults] setInteger:vRestoreIfWrongSpelling forKey:@"RestoreIfInvalidWord"];
    vFixRecommendBrowser = 1; [[NSUserDefaults standardUserDefaults] setInteger:vFixRecommendBrowser forKey:@"FixRecommendBrowser"];
    vUseMacro = 1; [[NSUserDefaults standardUserDefaults] setInteger:vUseMacro forKey:@"UseMacro"];
    vUseMacroInEnglishMode = 0; [[NSUserDefaults standardUserDefaults] setInteger:vUseMacroInEnglishMode forKey:@"UseMacroInEnglishMode"];
    vSendKeyStepByStep = 0;[[NSUserDefaults standardUserDefaults] setInteger:vUseMacroInEnglishMode forKey:@"SendKeyStepByStep"];
    vUseSmartSwitchKey = 1;[[NSUserDefaults standardUserDefaults] setInteger:vUseSmartSwitchKey forKey:@"UseSmartSwitchKey"];
    vUpperCaseFirstChar = 0;[[NSUserDefaults standardUserDefaults] setInteger:vUpperCaseFirstChar forKey:@"UpperCaseFirstChar"];
    vTempOffSpelling = 0;[[NSUserDefaults standardUserDefaults] setInteger:vTempOffSpelling forKey:@"vTempOffSpelling"];
    vAllowConsonantZFWJ = 0;[[NSUserDefaults standardUserDefaults] setInteger:vAllowConsonantZFWJ forKey:@"vAllowConsonantZFWJ"];
    vQuickStartConsonant = 0;[[NSUserDefaults standardUserDefaults] setInteger:vQuickStartConsonant forKey:@"vQuickStartConsonant"];
    vQuickEndConsonant = 0;[[NSUserDefaults standardUserDefaults] setInteger:vQuickEndConsonant forKey:@"vQuickEndConsonant"];
    vRememberCode = 1;[[NSUserDefaults standardUserDefaults] setInteger:vRememberCode forKey:@"vRememberCode"];
    vOtherLanguage = 1;[[NSUserDefaults standardUserDefaults] setInteger:vOtherLanguage forKey:@"vOtherLanguage"];
    vTempOffOpenKey = 0;[[NSUserDefaults standardUserDefaults] setInteger:vTempOffOpenKey forKey:@"vTempOffOpenKey"];
    vShowIconOnDock = 0;[[NSUserDefaults standardUserDefaults] setInteger:vShowIconOnDock forKey:@"vShowIconOnDock"];
    vFixChromiumBrowser = 1;[[NSUserDefaults standardUserDefaults] setInteger:vFixChromiumBrowser forKey:@"FixChromiumAddressBar"];
    vPerformLayoutCompat = 0;[[NSUserDefaults standardUserDefaults] setInteger:vPerformLayoutCompat forKey:@"vPerformLayoutCompat"];

    vAutoCapsMacro = 0;[[NSUserDefaults standardUserDefaults] setInteger:vAutoCapsMacro forKey:@"vAutoCapsMacro"];
    [[NSUserDefaults standardUserDefaults] setInteger:0 forKey:@"ShowUIOnStartup"];
    [[NSUserDefaults standardUserDefaults] setInteger:0 forKey:@"Appearance"];
    [[NSUserDefaults standardUserDefaults] setInteger:1 forKey:@"ShowSwitchPopup"];
    [[NSUserDefaults standardUserDefaults] setInteger:1 forKey:@"AutoCheckUpdates"];
    [self applyAppearance];

    [self fillData];
}

-(void)setRunOnStartup:(BOOL)val {
    if (@available(macOS 13.0, *)) {
        SMAppService* service = [SMAppService mainAppService];
        BOOL enabled = service.status == SMAppServiceStatusEnabled;
        NSError* error = nil;
        if (val && !enabled) {
            [service registerAndReturnError:&error];
        } else if (!val && enabled) {
            [service unregisterAndReturnError:&error];
        }
        if (error != nil)
            NSLog(@"QAKey: cannot change login item: %@", error);
    }
}

-(void)applyAppearance {
    NSInteger choice = [[NSUserDefaults standardUserDefaults] integerForKey:@"Appearance"];
    NSApp.appearance = choice == 1 ? [NSAppearance appearanceNamed:NSAppearanceNameAqua] :
                       choice == 2 ? [NSAppearance appearanceNamed:NSAppearanceNameDarkAqua] : nil;
}

-(void)showIconOnDock:(BOOL)val {
    [NSApp setActivationPolicy: val ? NSApplicationActivationPolicyRegular : NSApplicationActivationPolicyAccessory];
    dispatch_async(dispatch_get_main_queue(), ^{ [NSApp activate]; }); //macOS puts the windows behind when the icon goes away
}

- (void) fillData {
    NSUserDefaults *prefs = [NSUserDefaults standardUserDefaults];
    vLanguage = (int)[prefs integerForKey:@"InputMethod"];
    vInputType = (int)[prefs integerForKey:@"InputType"];
    vCodeTable = (int)[prefs integerForKey:@"CodeTable"];
    vSwitchKeyStatus = (int)[prefs integerForKey:@"SwitchKeyStatus"];
    if (vSwitchKeyStatus == 0)
        vSwitchKeyStatus = DEFAULT_SWITCH_STATUS;
    
    statusItem.button.image = menuBarKey(vLanguage);
    mnuVietnamese.state = vLanguage ? NSControlStateValueOn : NSControlStateValueOff;
    showShortcut(mnuVietnamese, vSwitchKeyStatus);
    for (NSMenuItem *item in mnuInputType.submenu.itemArray)
        item.state = item.tag == vInputType ? NSControlStateValueOn : NSControlStateValueOff;
    for (NSMenuItem *item in mnuCodeTable.submenu.itemArray)
        item.state = item.tag == vCodeTable ? NSControlStateValueOn : NSControlStateValueOff;
    [QASettings refresh];
}

-(void)onImputMethodChanged:(BOOL)willNotify {
    NSInteger intInputMethod = [[NSUserDefaults standardUserDefaults] integerForKey:@"InputMethod"];
    if (intInputMethod == 0)
        intInputMethod = 1;
    else
        intInputMethod = 0;
    vLanguage = (int)intInputMethod;
    [[NSUserDefaults standardUserDefaults] setInteger:intInputMethod forKey:@"InputMethod"];

    [self fillData];
    
    if (willNotify)
        OnInputMethodChanged();
}

#pragma mark -StatusBar menu action
- (void)onInputMethodSelected {
    [self onImputMethodChanged:YES];
}

- (void)onInputTypeSelected:(id)sender {
    NSMenuItem *menuItem = (NSMenuItem*) sender;
    [self onInputTypeSelectedIndex:(int)menuItem.tag];
}

- (void)onInputTypeSelectedIndex:(int)index {
    [[NSUserDefaults standardUserDefaults] setInteger:index forKey:@"InputType"];
    vInputType = index;
    [self fillData];
}

- (void)onCodeTableChanged:(int)index {
    [[NSUserDefaults standardUserDefaults] setInteger:index forKey:@"CodeTable"];
    vCodeTable = index;
    [self fillData];
    OnTableCodeChange();
}

- (void)onCodeSelected:(id)sender {
    NSMenuItem *menuItem = (NSMenuItem*) sender;
    [self onCodeTableChanged:(int)menuItem.tag];
}

-(void)onQuickConvert {
    dispatch_async(dispatch_get_main_queue(), ^{ //also called by the keyboard hook, which must not wait for an alert
        BOOL done = [OpenKeyManager quickConvert];
        if (done && convertToolDontAlertWhenCompleted)
            return;
        [NSApp activate];
        if (done)
            [OpenKeyManager showMessage:nil message:@"Đã chuyển mã" subMsg:@"Bạn có thể dán ra ngay."];
        else
            [OpenKeyManager showMessage:nil message:@"Chưa có chữ nào được sao chép" subMsg:@"Hãy sao chép đoạn chữ cần chuyển rồi thử lại."];
    });
}

-(void)onControlPanelSelected {
    [QASettings show:@"general"];
}

-(void)onMacroSelected {
    [QASettings show:@"macros"];
}

-(void)onAboutSelected {
    [QASettings show:@"about"];
}

-(void)onPermissionSelected {
    [QASettings showSetup];
}

#pragma mark Reset OpenKey after mac computer awake
-(void)receiveWakeNote: (NSNotification*)note {
    [OpenKeyManager initEventTap];
}

-(void)receiveSleepNote: (NSNotification*)note {
    [OpenKeyManager stopEventTap];
}

-(void)receiveActiveSpaceChanged: (NSNotification*)note {
    RequestNewSession();
}

///Only for the shortcut: nothing is shown for the menu, or when an app gets its remembered language back
-(void)showSwitchPopup {
    if (![[NSUserDefaults standardUserDefaults] boolForKey:@"ShowSwitchPopup"])
        return;
    BOOL vietnamese = vLanguage != 0;
    dispatch_async(dispatch_get_main_queue(), ^{ [QASwitchPopup show:vietnamese]; }); //the keyboard hook must not wait
}

///Turns QAKey off in excluded apps; the menu bar picture is dimmed there
-(BOOL)updateExcludedApp {
    BOOL isExcluded = UpdateExcludedApp();
    statusItem.button.appearsDisabled = isExcluded;
    statusItem.button.toolTip = isExcluded ? @"QAKey đang tắt trong ứng dụng này" : nil;
    return isExcluded;
}

-(void)activeAppChanged: (NSNotification*)note {
    if (![self updateExcludedApp] && vUseSmartSwitchKey && [OpenKeyManager isInited]) {
        OnActiveAppChanged();
    }
}

-(void)registerSupportedNotification {
    [[[NSWorkspace sharedWorkspace] notificationCenter] addObserver: self
                                                           selector: @selector(receiveWakeNote:)
                                                               name: NSWorkspaceDidWakeNotification object: NULL];
    
    [[[NSWorkspace sharedWorkspace] notificationCenter] addObserver: self
                                                           selector: @selector(receiveSleepNote:)
                                                               name: NSWorkspaceWillSleepNotification object: NULL];
    
    [[[NSWorkspace sharedWorkspace] notificationCenter] addObserver: self
                                                           selector: @selector(receiveActiveSpaceChanged:)
                                                               name: NSWorkspaceActiveSpaceDidChangeNotification object: NULL];
    
    [[[NSWorkspace sharedWorkspace] notificationCenter] addObserver: self
                                                           selector: @selector(activeAppChanged:)
                                                               name: NSWorkspaceDidActivateApplicationNotification object: NULL];
}
@end
