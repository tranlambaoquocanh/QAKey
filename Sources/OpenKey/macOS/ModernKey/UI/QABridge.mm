//
//  QABridge.mm
//  QAKey
//  Copyright © 2027 TLBQA. GPL-3.0, with the attribution terms in NOTICE-QAKey.md.
//

#import "QABridge.h"
#import <ServiceManagement/ServiceManagement.h>
#import "../AppDelegate.h"
#import "../OpenKeyManager.h"
extern "C" {
#import "../MJAccessibilityUtils.h"
}
#include "Engine.h"

extern AppDelegate *appDelegate;
extern int vSendKeyStepByStep, vFixChromiumBrowser, vPerformLayoutCompat, vShowIconOnDock;
extern "C" void OnSpellCheckingChanged(void);

static const uint32_t kNoShortcut = 0xFE0000FE;
static BOOL suspended = NO;
static uint32_t savedSwitch, savedConvert;

static int *engineVariable(NSString *key) {
    static NSDictionary<NSString *, NSValue *> *table;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        #define VAR(KEY, NAME) KEY: [NSValue valueWithPointer:&NAME]
        table = @{
            VAR(@"ModernOrthography", vUseModernOrthography), VAR(@"Spelling", vCheckSpelling),
            VAR(@"RestoreIfInvalidWord", vRestoreIfWrongSpelling), VAR(@"vTempOffSpelling", vTempOffSpelling),
            VAR(@"vAllowConsonantZFWJ", vAllowConsonantZFWJ), VAR(@"UpperCaseFirstChar", vUpperCaseFirstChar),
            VAR(@"QuickTelex", vQuickTelex), VAR(@"vQuickStartConsonant", vQuickStartConsonant),
            VAR(@"vQuickEndConsonant", vQuickEndConsonant), VAR(@"UseMacro", vUseMacro),
            VAR(@"UseMacroInEnglishMode", vUseMacroInEnglishMode), VAR(@"vAutoCapsMacro", vAutoCapsMacro),
            VAR(@"UseSmartSwitchKey", vUseSmartSwitchKey), VAR(@"vRememberCode", vRememberCode),
            VAR(@"vOtherLanguage", vOtherLanguage), VAR(@"vTempOffOpenKey", vTempOffOpenKey),
            VAR(@"FixRecommendBrowser", vFixRecommendBrowser), VAR(@"FixChromiumAddressBar", vFixChromiumBrowser),
            VAR(@"SendKeyStepByStep", vSendKeyStepByStep), VAR(@"vPerformLayoutCompat", vPerformLayoutCompat),
            VAR(@"vShowIconOnDock", vShowIconOnDock),
        };
        #undef VAR
    });
    return (int *)table[key].pointerValue;
}

static void storeMacros() {
    vector<Byte> bytes;
    getMacroSaveData(bytes);
    [NSUserDefaults.standardUserDefaults setObject:[NSData dataWithBytes:bytes.data() length:bytes.size()] forKey:@"macroData"];
}

extern "C" NSImage *menuBarKey(BOOL vietnamese);

@implementation QABridge

+ (NSInteger)option:(NSString *)key {
    if ([key isEqualToString:@"RunOnStartup"])
        return SMAppService.mainAppService.status == SMAppServiceStatusEnabled;
    if ([key isEqualToString:@"ConvertCase"])
        return convertToolToAllCaps ? 1 : convertToolToAllNonCaps ? 2 : convertToolToCapsFirstLetter ? 3 : convertToolToCapsEachWord ? 4 : 0;
    return [NSUserDefaults.standardUserDefaults integerForKey:key];
}

+ (void)setOption:(NSString *)key value:(NSInteger)value {
    NSUserDefaults *prefs = NSUserDefaults.standardUserDefaults;
    if ([key isEqualToString:@"InputMethod"]) {
        if ([prefs integerForKey:key] != value)
            [appDelegate onImputMethodChanged:YES];
        return;
    }
    if ([key isEqualToString:@"InputType"]) {
        [appDelegate onInputTypeSelectedIndex:(int)value];
        return;
    }
    if ([key isEqualToString:@"CodeTable"]) {
        [appDelegate onCodeTableChanged:(int)value];
        return;
    }
    if ([key isEqualToString:@"RunOnStartup"]) {
        [appDelegate setRunOnStartup:value != 0];
        return;
    }
    if ([key isEqualToString:@"ConvertCase"]) {
        [prefs setBool:(convertToolToAllCaps = value == 1) forKey:@"convertToolToAllCaps"];
        [prefs setBool:(convertToolToAllNonCaps = value == 2) forKey:@"convertToolToAllNonCaps"];
        [prefs setBool:(convertToolToCapsFirstLetter = value == 3) forKey:@"convertToolToCapsFirstLetter"];
        [prefs setBool:(convertToolToCapsEachWord = value == 4) forKey:@"convertToolToCapsEachWord"];
        return;
    }
    
    [prefs setInteger:value forKey:key];
    if (int *variable = engineVariable(key))
        *variable = (int)value;
    
    if ([key isEqualToString:@"Spelling"])
        OnSpellCheckingChanged();
    else if ([key isEqualToString:@"Appearance"])
        [appDelegate applyAppearance];
    else if ([key isEqualToString:@"vShowIconOnDock"])
        [appDelegate showIconOnDock:value != 0];
    else if ([key isEqualToString:@"convertToolFromCode"])
        convertToolFromCode = (Uint8)value;
    else if ([key isEqualToString:@"convertToolToCode"])
        convertToolToCode = (Uint8)value;
    else if ([key isEqualToString:@"convertToolRemoveMark"])
        convertToolRemoveMark = value != 0;
    else if ([key isEqualToString:@"convertToolDontAlertWhenCompleted"]) //despite its name, the saved value means "do alert"
        convertToolDontAlertWhenCompleted = value == 0;
}

+ (void)resetDefaults {
    [appDelegate loadDefaultConfig];
    [appDelegate setRunOnStartup:NO];
    [appDelegate showIconOnDock:NO];
    OnSpellCheckingChanged();
}

+ (uint32_t)switchShortcut {
    return suspended ? savedSwitch : (uint32_t)vSwitchKeyStatus;
}

+ (void)setSwitchShortcut:(uint32_t)value {
    if (suspended) savedSwitch = value; else vSwitchKeyStatus = (int)value;
    [NSUserDefaults.standardUserDefaults setInteger:(int)value forKey:@"SwitchKeyStatus"];
    [appDelegate fillData];
}

+ (uint32_t)convertShortcut {
    return suspended ? savedConvert : (uint32_t)convertToolHotKey;
}

+ (void)setConvertShortcut:(uint32_t)value {
    if (suspended) savedConvert = value; else convertToolHotKey = (int)value;
    [NSUserDefaults.standardUserDefaults setInteger:(int)value forKey:@"convertToolHotKey"];
    [appDelegate setQuickConvertString];
}

+ (void)suspendShortcuts:(BOOL)suspend {
    if (suspend == suspended)
        return;
    if (suspend) {
        savedSwitch = (uint32_t)vSwitchKeyStatus;
        savedConvert = (uint32_t)convertToolHotKey;
        vSwitchKeyStatus = convertToolHotKey = (int)kNoShortcut;
        suspended = YES;
    } else {
        suspended = NO;
        vSwitchKeyStatus = (int)savedSwitch;
        convertToolHotKey = (int)savedConvert;
        [appDelegate fillData];
        [appDelegate setQuickConvertString];
    }
}

+ (BOOL)isTrusted {
#ifdef EXPORT_UI
    return YES;
#else
    return MJAccessibilityIsEnabled();
#endif
}

+ (BOOL)isRunning {
#ifdef EXPORT_UI
    return YES;
#else
    return [OpenKeyManager isInited];
#endif
}

+ (void)openAccessibilitySettings {
    MJAccessibilityOpenPanel(); //also adds the app to the list
    [NSWorkspace.sharedWorkspace openURL:[NSURL URLWithString:@"x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"]];
}

+ (void)relaunch {
    NSTask *task = [NSTask new];
    task.executableURL = [NSURL fileURLWithPath:@"/bin/sh"];
    task.arguments = @[@"-c", @"sleep 1; /usr/bin/open \"$0\"", NSBundle.mainBundle.bundlePath];
    if ([task launchAndReturnError:nil])
        [NSApp terminate:nil];
}

+ (NSArray<NSArray<NSString *> *> *)macros {
    vector<vector<Uint32>> keys;
    vector<string> names, contents;
    getAllMacro(keys, names, contents);
    NSMutableArray *result = [NSMutableArray array];
    for (size_t i = 0; i < names.size(); i++)
        [result addObject:@[@(names[i].c_str()) ?: @"", @(contents[i].c_str()) ?: @""]];
    return result;
}

+ (BOOL)hasMacro:(NSString *)name {
    return hasMacro(name.UTF8String);
}

+ (void)setMacro:(NSString *)name content:(NSString *)content replacing:(NSString *)oldName {
    if (oldName != nil && ![oldName isEqualToString:name])
        deleteMacro(oldName.UTF8String);
    addMacro(name.UTF8String, content.UTF8String);
    storeMacros();
}

+ (void)deleteMacro:(NSString *)name {
    deleteMacro(name.UTF8String);
    storeMacros();
}

+ (void)importMacros:(NSString *)path keepCurrent:(BOOL)keep {
    readFromFile(path.UTF8String, keep);
    storeMacros();
}

+ (void)exportMacros:(NSString *)path {
    saveToFile(path.UTF8String);
}

+ (NSArray<NSString *> *)excludedApps {
    return [NSUserDefaults.standardUserDefaults stringArrayForKey:@"ExcludedApps"] ?: @[];
}

+ (void)setExcludedApps:(NSArray<NSString *> *)apps {
    [NSUserDefaults.standardUserDefaults setObject:apps forKey:@"ExcludedApps"];
    [appDelegate updateExcludedApp];
}

+ (NSImage *)menuBarKey:(BOOL)vietnamese { return menuBarKey(vietnamese); }

+ (BOOL)convertClipboard {
    return [OpenKeyManager quickConvert];
}

#ifdef EXPORT_UI
+ (void)loadSavedData { [appDelegate loadSavedData]; }
+ (NSMenu *)previewMenu { return [appDelegate createMenu]; }
#endif

@end
