#!/usr/bin/env python3
"""从源码目录生成 HoardyIOS.xcodeproj（project.pbxproj + 共享 Scheme）。

生成物入库，保证干净 runner 直接 xcodebuild 即可构建，不依赖 XcodeGen/Tuist。

用法：python tools/generate_xcodeproj.py
"""
import glob
import hashlib
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PROJECT = "HoardyIOS"
BUNDLE_ID = "io.github.a126800.hoardy"

APP_DIR = "HoardyIOS"
TEST_DIR = "HoardyIOSTests"
UI_DIR = "HoardyIOSUITests"


def uid(key):
    return hashlib.md5(key.encode("utf-8")).hexdigest()[:24].upper()


def collect(pattern):
    return sorted(os.path.basename(p) for p in glob.glob(os.path.join(ROOT, pattern)))


def main():
    app_sources = collect(APP_DIR + "/*.swift")
    test_sources = collect(TEST_DIR + "/*.swift")
    ui_sources = collect(UI_DIR + "/*.swift")
    if not app_sources:
        raise SystemExit("no app sources found")
    if not test_sources:
        raise SystemExit("no unit test sources found")
    if not ui_sources:
        raise SystemExit("no ui test sources found")

    app_resources = ["Assets.xcassets", "PrivacyInfo.xcprivacy"]
    app_plist = "Info.plist"

    # --- UUID -------------------------------------------------------------
    project_uid = uid("project")
    app_target = uid("target.app")
    test_target = uid("target.tests")
    ui_target = uid("target.uitests")
    app_product = uid("product.app")
    test_product = uid("product.tests")
    ui_product = uid("product.uitests")
    main_group = uid("group.main")
    app_group = uid("group.app")
    test_group = uid("group.tests")
    ui_group = uid("group.uitests")
    products_group = uid("group.products")
    app_sources_phase = uid("phase.app.sources")
    app_frameworks_phase = uid("phase.app.frameworks")
    app_resources_phase = uid("phase.app.resources")
    test_sources_phase = uid("phase.tests.sources")
    test_frameworks_phase = uid("phase.tests.frameworks")
    test_resources_phase = uid("phase.tests.resources")
    ui_sources_phase = uid("phase.uitests.sources")
    ui_frameworks_phase = uid("phase.uitests.frameworks")
    ui_resources_phase = uid("phase.uitests.resources")
    project_configs = uid("configlist.project")
    app_configs = uid("configlist.app")
    test_configs = uid("configlist.tests")
    ui_configs = uid("configlist.uitests")
    project_debug = uid("config.project.debug")
    project_release = uid("config.project.release")
    app_debug = uid("config.app.debug")
    app_release = uid("config.app.release")
    test_debug = uid("config.tests.debug")
    test_release = uid("config.tests.release")
    ui_debug = uid("config.uitests.debug")
    ui_release = uid("config.uitests.release")

    def file_ref(name):
        return uid("fileref." + name)

    def build_file(name, target):
        return uid("buildfile.%s.%s" % (target, name))

    lines = []
    add = lines.append

    add("// !$*UTF8*$!")
    add("{")
    add("\tarchiveVersion = 1;")
    add("\tclasses = {")
    add("\t};")
    add("\tobjectVersion = 56;")
    add("\tobjects = {")

    # PBXBuildFile
    add("")
    add("/* Begin PBXBuildFile section */")
    for name in app_sources:
        add("\t\t%s /* %s in Sources */ = {isa = PBXBuildFile; fileRef = %s /* %s */; };"
            % (build_file(name, "app"), name, file_ref(name), name))
    for name in app_resources:
        add("\t\t%s /* %s in Resources */ = {isa = PBXBuildFile; fileRef = %s /* %s */; };"
            % (build_file(name, "app"), name, file_ref(name), name))
    for name in test_sources:
        add("\t\t%s /* %s in Sources */ = {isa = PBXBuildFile; fileRef = %s /* %s */; };"
            % (build_file(name, "tests"), name, file_ref(name), name))
    for name in ui_sources:
        add("\t\t%s /* %s in Sources */ = {isa = PBXBuildFile; fileRef = %s /* %s */; };"
            % (build_file(name, "uitests"), name, file_ref(name), name))
    add("/* End PBXBuildFile section */")

    # PBXContainerItemProxy
    add("")
    add("/* Begin PBXContainerItemProxy section */")
    for target, key, label in ((test_target, "proxy.tests", "HoardyIOS"), (ui_target, "proxy.uitests", "HoardyIOS")):
        add("\t\t%s /* PBXContainerItemProxy */ = {" % uid(key))
        add("\t\t\tisa = PBXContainerItemProxy;")
        add("\t\t\tcontainerPortal = %s /* Project object */;" % project_uid)
        add("\t\t\tproxyType = 1;")
        add("\t\t\tremoteGlobalIDString = %s;" % app_target)
        add("\t\t\tremoteInfo = %s;" % label)
        add("\t\t};")
    add("/* End PBXContainerItemProxy section */")

    # PBXFileReference
    add("")
    add("/* Begin PBXFileReference section */")
    add('\t\t%s /* HoardyIOS.app */ = {isa = PBXFileReference; explicitFileType = wrapper.application; includeInIndex = 0; path = HoardyIOS.app; sourceTree = BUILT_PRODUCTS_DIR; };' % app_product)
    add('\t\t%s /* HoardyIOSTests.xctest */ = {isa = PBXFileReference; explicitFileType = wrapper.cfbundle; includeInIndex = 0; path = HoardyIOSTests.xctest; sourceTree = BUILT_PRODUCTS_DIR; };' % test_product)
    add('\t\t%s /* HoardyIOSUITests.xctest */ = {isa = PBXFileReference; explicitFileType = wrapper.cfbundle; includeInIndex = 0; path = HoardyIOSUITests.xctest; sourceTree = BUILT_PRODUCTS_DIR; };' % ui_product)
    for name in app_sources + test_sources + ui_sources:
        add('\t\t%s /* %s */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = %s; sourceTree = "<group>"; };'
            % (file_ref(name), name, name))
    add('\t\t%s /* Assets.xcassets */ = {isa = PBXFileReference; lastKnownFileType = folder.assetcatalog; path = Assets.xcassets; sourceTree = "<group>"; };' % file_ref("Assets.xcassets"))
    add('\t\t%s /* PrivacyInfo.xcprivacy */ = {isa = PBXFileReference; lastKnownFileType = text.xml; path = PrivacyInfo.xcprivacy; sourceTree = "<group>"; };' % file_ref("PrivacyInfo.xcprivacy"))
    add('\t\t%s /* Info.plist */ = {isa = PBXFileReference; lastKnownFileType = text.plist.xml; path = Info.plist; sourceTree = "<group>"; };' % file_ref("Info.plist"))
    add("/* End PBXFileReference section */")

    # PBXFrameworksBuildPhase
    add("")
    add("/* Begin PBXFrameworksBuildPhase section */")
    for phase in (app_frameworks_phase, test_frameworks_phase, ui_frameworks_phase):
        add("\t\t%s /* Frameworks */ = {" % phase)
        add("\t\t\tisa = PBXFrameworksBuildPhase;")
        add("\t\t\tbuildActionMask = 2147483647;")
        add("\t\t\tfiles = (")
        add("\t\t\t);")
        add("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
        add("\t\t};")
    add("/* End PBXFrameworksBuildPhase section */")

    # PBXGroup
    add("")
    add("/* Begin PBXGroup section */")
    add("\t\t%s = {" % main_group)
    add("\t\t\tisa = PBXGroup;")
    add("\t\t\tchildren = (")
    add("\t\t\t\t%s /* HoardyIOS */," % app_group)
    add("\t\t\t\t%s /* HoardyIOSTests */," % test_group)
    add("\t\t\t\t%s /* HoardyIOSUITests */," % ui_group)
    add("\t\t\t\t%s /* Products */," % products_group)
    add("\t\t\t);")
    add("\t\t\tsourceTree = \"<group>\";")
    add("\t\t};")

    add("\t\t%s /* HoardyIOS */ = {" % app_group)
    add("\t\t\tisa = PBXGroup;")
    add("\t\t\tchildren = (")
    for name in app_sources:
        add("\t\t\t\t%s /* %s */," % (file_ref(name), name))
    add("\t\t\t\t%s /* Assets.xcassets */," % file_ref("Assets.xcassets"))
    add("\t\t\t\t%s /* PrivacyInfo.xcprivacy */," % file_ref("PrivacyInfo.xcprivacy"))
    add("\t\t\t\t%s /* Info.plist */," % file_ref("Info.plist"))
    add("\t\t\t);")
    add("\t\t\tpath = HoardyIOS;")
    add("\t\t\tsourceTree = \"<group>\";")
    add("\t\t};")

    add("\t\t%s /* HoardyIOSTests */ = {" % test_group)
    add("\t\t\tisa = PBXGroup;")
    add("\t\t\tchildren = (")
    for name in test_sources:
        add("\t\t\t\t%s /* %s */," % (file_ref(name), name))
    add("\t\t\t);")
    add("\t\t\tpath = HoardyIOSTests;")
    add("\t\t\tsourceTree = \"<group>\";")
    add("\t\t};")

    add("\t\t%s /* HoardyIOSUITests */ = {" % ui_group)
    add("\t\t\tisa = PBXGroup;")
    add("\t\t\tchildren = (")
    for name in ui_sources:
        add("\t\t\t\t%s /* %s */," % (file_ref(name), name))
    add("\t\t\t);")
    add("\t\t\tpath = HoardyIOSUITests;")
    add("\t\t\tsourceTree = \"<group>\";")
    add("\t\t};")

    add("\t\t%s /* Products */ = {" % products_group)
    add("\t\t\tisa = PBXGroup;")
    add("\t\t\tchildren = (")
    add("\t\t\t\t%s /* HoardyIOS.app */," % app_product)
    add("\t\t\t\t%s /* HoardyIOSTests.xctest */," % test_product)
    add("\t\t\t\t%s /* HoardyIOSUITests.xctest */," % ui_product)
    add("\t\t\t);")
    add("\t\t\tname = Products;")
    add("\t\t\tsourceTree = \"<group>\";")
    add("\t\t};")
    add("/* End PBXGroup section */")

    # PBXNativeTarget
    add("")
    add("/* Begin PBXNativeTarget section */")
    add("\t\t%s /* HoardyIOS */ = {" % app_target)
    add("\t\t\tisa = PBXNativeTarget;")
    add("\t\t\tbuildConfigurationList = %s /* Build configuration list for PBXNativeTarget \"HoardyIOS\" */;" % app_configs)
    add("\t\t\tbuildPhases = (")
    add("\t\t\t\t%s /* Sources */," % app_sources_phase)
    add("\t\t\t\t%s /* Frameworks */," % app_frameworks_phase)
    add("\t\t\t\t%s /* Resources */," % app_resources_phase)
    add("\t\t\t);")
    add("\t\t\tbuildRules = (")
    add("\t\t\t);")
    add("\t\t\tdependencies = (")
    add("\t\t\t);")
    add("\t\t\tname = HoardyIOS;")
    add("\t\t\tproductName = HoardyIOS;")
    add("\t\t\tproductReference = %s /* HoardyIOS.app */;" % app_product)
    add("\t\t\tproductType = \"com.apple.product-type.application\";")
    add("\t\t};")

    add("\t\t%s /* HoardyIOSTests */ = {" % test_target)
    add("\t\t\tisa = PBXNativeTarget;")
    add("\t\t\tbuildConfigurationList = %s /* Build configuration list for PBXNativeTarget \"HoardyIOSTests\" */;" % test_configs)
    add("\t\t\tbuildPhases = (")
    add("\t\t\t\t%s /* Sources */," % test_sources_phase)
    add("\t\t\t\t%s /* Frameworks */," % test_frameworks_phase)
    add("\t\t\t\t%s /* Resources */," % test_resources_phase)
    add("\t\t\t);")
    add("\t\t\tbuildRules = (")
    add("\t\t\t);")
    add("\t\t\tdependencies = (")
    add("\t\t\t\t%s /* PBXTargetDependency */," % uid("dependency.tests"))
    add("\t\t\t);")
    add("\t\t\tname = HoardyIOSTests;")
    add("\t\t\tproductName = HoardyIOSTests;")
    add("\t\t\tproductReference = %s /* HoardyIOSTests.xctest */;" % test_product)
    add("\t\t\tproductType = \"com.apple.product-type.bundle.unit-test\";")
    add("\t\t};")

    add("\t\t%s /* HoardyIOSUITests */ = {" % ui_target)
    add("\t\t\tisa = PBXNativeTarget;")
    add("\t\t\tbuildConfigurationList = %s /* Build configuration list for PBXNativeTarget \"HoardyIOSUITests\" */;" % ui_configs)
    add("\t\t\tbuildPhases = (")
    add("\t\t\t\t%s /* Sources */," % ui_sources_phase)
    add("\t\t\t\t%s /* Frameworks */," % ui_frameworks_phase)
    add("\t\t\t\t%s /* Resources */," % ui_resources_phase)
    add("\t\t\t);")
    add("\t\t\tbuildRules = (")
    add("\t\t\t);")
    add("\t\t\tdependencies = (")
    add("\t\t\t\t%s /* PBXTargetDependency */," % uid("dependency.uitests"))
    add("\t\t\t);")
    add("\t\t\tname = HoardyIOSUITests;")
    add("\t\t\tproductName = HoardyIOSUITests;")
    add("\t\t\tproductReference = %s /* HoardyIOSUITests.xctest */;" % ui_product)
    add("\t\t\tproductType = \"com.apple.product-type.bundle.ui-testing\";")
    add("\t\t};")
    add("/* End PBXNativeTarget section */")

    # PBXProject
    add("")
    add("/* Begin PBXProject section */")
    add("\t\t%s /* Project object */ = {" % project_uid)
    add("\t\t\tisa = PBXProject;")
    add("\t\t\tattributes = {")
    add("\t\t\t\tBuildIndependentTargetsInParallel = 1;")
    add("\t\t\t\tLastUpgradeCheck = 1500;")
    add("\t\t\t\tTargetAttributes = {")
    add("\t\t\t\t\t%s = {" % app_target)
    add("\t\t\t\t\t\tCreatedOnToolsVersion = 15.0;")
    add("\t\t\t\t\t};")
    add("\t\t\t\t\t%s = {" % test_target)
    add("\t\t\t\t\t\tCreatedOnToolsVersion = 15.0;")
    add("\t\t\t\t\t\tTestTargetID = %s;" % app_target)
    add("\t\t\t\t\t};")
    add("\t\t\t\t\t%s = {" % ui_target)
    add("\t\t\t\t\t\tCreatedOnToolsVersion = 15.0;")
    add("\t\t\t\t\t\tTestTargetID = %s;" % app_target)
    add("\t\t\t\t\t};")
    add("\t\t\t\t};")
    add("\t\t\t};")
    add("\t\t\tbuildConfigurationList = %s /* Build configuration list for PBXProject \"HoardyIOS\" */;" % project_configs)
    add("\t\t\tcompatibilityVersion = \"Xcode 14.0\";")
    add("\t\t\tdevelopmentRegion = en;")
    add("\t\t\thasScannedForEncodings = 0;")
    add("\t\t\tknownRegions = (")
    add("\t\t\t\ten,")
    add("\t\t\t\tBase,")
    add("\t\t\t\t\"zh-Hans\",")
    add("\t\t\t);")
    add("\t\t\tmainGroup = %s;" % main_group)
    add("\t\t\tproductRefGroup = %s /* Products */;" % products_group)
    add("\t\t\tprojectDirPath = \"\";")
    add("\t\t\tprojectRoot = \"\";")
    add("\t\t\ttargets = (")
    add("\t\t\t\t%s /* HoardyIOS */," % app_target)
    add("\t\t\t\t%s /* HoardyIOSTests */," % test_target)
    add("\t\t\t\t%s /* HoardyIOSUITests */," % ui_target)
    add("\t\t\t);")
    add("\t\t};")
    add("/* End PBXProject section */")

    # PBXResourcesBuildPhase
    add("")
    add("/* Begin PBXResourcesBuildPhase section */")
    add("\t\t%s /* Resources */ = {" % app_resources_phase)
    add("\t\t\tisa = PBXResourcesBuildPhase;")
    add("\t\t\tbuildActionMask = 2147483647;")
    add("\t\t\tfiles = (")
    for name in app_resources:
        add("\t\t\t\t%s /* %s in Resources */," % (build_file(name, "app"), name))
    add("\t\t\t);")
    add("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
    add("\t\t};")
    for phase in (test_resources_phase, ui_resources_phase):
        add("\t\t%s /* Resources */ = {" % phase)
        add("\t\t\tisa = PBXResourcesBuildPhase;")
        add("\t\t\tbuildActionMask = 2147483647;")
        add("\t\t\tfiles = (")
        add("\t\t\t);")
        add("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
        add("\t\t};")
    add("/* End PBXResourcesBuildPhase section */")

    # PBXSourcesBuildPhase
    add("")
    add("/* Begin PBXSourcesBuildPhase section */")
    add("\t\t%s /* Sources */ = {" % app_sources_phase)
    add("\t\t\tisa = PBXSourcesBuildPhase;")
    add("\t\t\tbuildActionMask = 2147483647;")
    add("\t\t\tfiles = (")
    for name in app_sources:
        add("\t\t\t\t%s /* %s in Sources */," % (build_file(name, "app"), name))
    add("\t\t\t);")
    add("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
    add("\t\t};")
    add("\t\t%s /* Sources */ = {" % test_sources_phase)
    add("\t\t\tisa = PBXSourcesBuildPhase;")
    add("\t\t\tbuildActionMask = 2147483647;")
    add("\t\t\tfiles = (")
    for name in test_sources:
        add("\t\t\t\t%s /* %s in Sources */," % (build_file(name, "tests"), name))
    add("\t\t\t);")
    add("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
    add("\t\t};")
    add("\t\t%s /* Sources */ = {" % ui_sources_phase)
    add("\t\t\tisa = PBXSourcesBuildPhase;")
    add("\t\t\tbuildActionMask = 2147483647;")
    add("\t\t\tfiles = (")
    for name in ui_sources:
        add("\t\t\t\t%s /* %s in Sources */," % (build_file(name, "uitests"), name))
    add("\t\t\t);")
    add("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
    add("\t\t};")
    add("/* End PBXSourcesBuildPhase section */")

    # PBXTargetDependency
    add("")
    add("/* Begin PBXTargetDependency section */")
    add("\t\t%s /* PBXTargetDependency */ = {" % uid("dependency.tests"))
    add("\t\t\tisa = PBXTargetDependency;")
    add("\t\t\ttarget = %s /* HoardyIOS */;" % app_target)
    add("\t\t\ttargetProxy = %s /* PBXContainerItemProxy */;" % uid("proxy.tests"))
    add("\t\t};")
    add("\t\t%s /* PBXTargetDependency */ = {" % uid("dependency.uitests"))
    add("\t\t\tisa = PBXTargetDependency;")
    add("\t\t\ttarget = %s /* HoardyIOS */;" % app_target)
    add("\t\t\ttargetProxy = %s /* PBXContainerItemProxy */;" % uid("proxy.uitests"))
    add("\t\t};")
    add("/* End PBXTargetDependency section */")

    # XCBuildConfiguration
    project_common = [
        "ALWAYS_SEARCH_USER_PATHS = NO;",
        "CLANG_ANALYZER_NONNULL = YES;",
        "CLANG_ANALYZER_NUMBER_OBJECT_CONVERSION = YES_AGGRESSIVE;",
        "CLANG_ENABLE_MODULES = YES;",
        "CLANG_ENABLE_OBJC_ARC = YES;",
        "CLANG_ENABLE_OBJC_WEAK = YES;",
        "CLANG_WARN_BLOCK_CAPTURE_AUTORELEASING = YES;",
        "CLANG_WARN_BOOL_CONVERSION = YES;",
        "CLANG_WARN_COMMA = YES;",
        "CLANG_WARN_CONSTANT_CONVERSION = YES;",
        "CLANG_WARN_DEPRECATED_OBJC_IMPLEMENTATIONS = YES;",
        "CLANG_WARN_DIRECT_OBJC_ISA_USAGE = YES_ERROR;",
        "CLANG_WARN_DOCUMENTATION_COMMENTS = YES;",
        "CLANG_WARN_EMPTY_BODY = YES;",
        "CLANG_WARN_ENUM_CONVERSION = YES;",
        "CLANG_WARN_INFINITE_RECURSION = YES;",
        "CLANG_WARN_INT_CONVERSION = YES;",
        "CLANG_WARN_NON_LITERAL_NULL_CONVERSION = YES;",
        "CLANG_WARN_OBJC_IMPLICIT_RETAIN_SELF = YES;",
        "CLANG_WARN_OBJC_LITERAL_CONVERSION = YES;",
        "CLANG_WARN_OBJC_ROOT_CLASS = YES_ERROR;",
        "CLANG_WARN_QUOTED_INCLUDE_IN_FRAMEWORK_HEADER = YES;",
        "CLANG_WARN_RANGE_LOOP_ANALYSIS = YES;",
        "CLANG_WARN_STRICT_PROTOTYPES = YES;",
        "CLANG_WARN_SUSPICIOUS_MOVE = YES;",
        "CLANG_WARN_UNGUARDED_AVAILABILITY = YES_AGGRESSIVE;",
        "CLANG_WARN_UNREACHABLE_CODE = YES;",
        "CLANG_WARN__DUPLICATE_METHOD_MATCH = YES;",
        "COPY_PHASE_STRIP = NO;",
        "ENABLE_STRICT_OBJC_MSGSEND = YES;",
        "GCC_C_LANGUAGE_STANDARD = gnu17;",
        "GCC_NO_COMMON_BLOCKS = YES;",
        "GCC_WARN_64_TO_32_BIT_CONVERSION = YES;",
        "GCC_WARN_ABOUT_RETURN_TYPE = YES_ERROR;",
        "GCC_WARN_UNDECLARED_SELECTOR = YES;",
        "GCC_WARN_UNINITIALIZED_AUTOS = YES_AGGRESSIVE;",
        "GCC_WARN_UNUSED_FUNCTION = YES;",
        "GCC_WARN_UNUSED_VARIABLE = YES;",
        "IPHONEOS_DEPLOYMENT_TARGET = 15.0;",
        "LOCALIZATION_PREFERS_STRING_CATALOGS = YES;",
        "MTL_FAST_MATH = YES;",
        "SDKROOT = iphoneos;",
        "SWIFT_VERSION = 5.0;",
    ]

    add("")
    add("/* Begin XCBuildConfiguration section */")

    def emit_config(cfg_id, name, settings):
        add("\t\t%s /* %s */ = {" % (cfg_id, name))
        add("\t\t\tisa = XCBuildConfiguration;")
        add("\t\t\tbuildSettings = {")
        for setting in settings:
            add("\t\t\t\t" + setting)
        add("\t\t\t};")
        add("\t\t\tname = %s;" % name)
        add("\t\t};")

    emit_config(project_debug, "Debug", project_common + [
        "DEBUG_INFORMATION_FORMAT = dwarf;",
        "ENABLE_TESTABILITY = YES;",
        "GCC_DYNAMIC_NO_PIC = NO;",
        "GCC_OPTIMIZATION_LEVEL = 0;",
        "GCC_PREPROCESSOR_DEFINITIONS = (",
        "\t\"DEBUG=1\",",
        "\t\"$(inherited)\",",
        ");",
        "MTL_ENABLE_DEBUG_INFO = INCLUDE_SOURCE;",
        "ONLY_ACTIVE_ARCH = YES;",
        "SWIFT_ACTIVE_COMPILATION_CONDITIONS = DEBUG;",
        "SWIFT_OPTIMIZATION_LEVEL = \"-Onone\";",
    ])
    emit_config(project_release, "Release", project_common + [
        "DEBUG_INFORMATION_FORMAT = \"dwarf-with-dsym\";",
        "ENABLE_NS_ASSERTIONS = NO;",
        "MTL_ENABLE_DEBUG_INFO = NO;",
        "SWIFT_COMPILATION_MODE = wholemodule;",
        "VALIDATE_PRODUCT = YES;",
    ])

    app_settings = [
        "ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;",
        "ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME = AccentColor;",
        "CODE_SIGN_STYLE = Automatic;",
        "CURRENT_PROJECT_VERSION = 2;",
        "DEVELOPMENT_TEAM = \"\";",
        "ENABLE_PREVIEWS = YES;",
        "GENERATE_INFOPLIST_FILE = NO;",
        "INFOPLIST_FILE = HoardyIOS/Info.plist;",
        "IPHONEOS_DEPLOYMENT_TARGET = 15.0;",
        "MARKETING_VERSION = 1.0.1;",
        "PRODUCT_BUNDLE_IDENTIFIER = %s;" % BUNDLE_ID,
        "PRODUCT_NAME = \"$(TARGET_NAME)\";",
        "SWIFT_EMIT_LOC_STRINGS = NO;",
        "SWIFT_STRICT_CONCURRENCY = minimal;",
        "SWIFT_VERSION = 5.0;",
        "TARGETED_DEVICE_FAMILY = 1;",
    ]
    emit_config(app_debug, "Debug", app_settings)
    emit_config(app_release, "Release", app_settings)

    test_settings = [
        "BUNDLE_LOADER = \"$(TEST_HOST)\";",
        "CODE_SIGN_STYLE = Automatic;",
        "CURRENT_PROJECT_VERSION = 2;",
        "DEVELOPMENT_TEAM = \"\";",
        "GENERATE_INFOPLIST_FILE = YES;",
        "IPHONEOS_DEPLOYMENT_TARGET = 15.0;",
        "MARKETING_VERSION = 1.0.1;",
        "PRODUCT_BUNDLE_IDENTIFIER = %s.tests;" % BUNDLE_ID,
        "PRODUCT_NAME = \"$(TARGET_NAME)\";",
        "SWIFT_STRICT_CONCURRENCY = minimal;",
        "SWIFT_VERSION = 5.0;",
        "TARGETED_DEVICE_FAMILY = 1;",
        "TEST_HOST = \"$(BUILT_PRODUCTS_DIR)/HoardyIOS.app/HoardyIOS\";",
    ]
    emit_config(test_debug, "Debug", test_settings)
    emit_config(test_release, "Release", test_settings)

    ui_settings = [
        "CODE_SIGN_STYLE = Automatic;",
        "CURRENT_PROJECT_VERSION = 2;",
        "DEVELOPMENT_TEAM = \"\";",
        "GENERATE_INFOPLIST_FILE = YES;",
        "IPHONEOS_DEPLOYMENT_TARGET = 15.0;",
        "MARKETING_VERSION = 1.0.1;",
        "PRODUCT_BUNDLE_IDENTIFIER = %s.uitests;" % BUNDLE_ID,
        "PRODUCT_NAME = \"$(TARGET_NAME)\";",
        "SWIFT_STRICT_CONCURRENCY = minimal;",
        "SWIFT_VERSION = 5.0;",
        "TARGETED_DEVICE_FAMILY = 1;",
        "TEST_TARGET_NAME = HoardyIOS;",
    ]
    emit_config(ui_debug, "Debug", ui_settings)
    emit_config(ui_release, "Release", ui_settings)
    add("/* End XCBuildConfiguration section */")

    # XCConfigurationList
    add("")
    add("/* Begin XCConfigurationList section */")
    for list_id, label, debug_id, release_id in (
        (project_configs, "PBXProject \"HoardyIOS\"", project_debug, project_release),
        (app_configs, "PBXNativeTarget \"HoardyIOS\"", app_debug, app_release),
        (test_configs, "PBXNativeTarget \"HoardyIOSTests\"", test_debug, test_release),
        (ui_configs, "PBXNativeTarget \"HoardyIOSUITests\"", ui_debug, ui_release),
    ):
        add("\t\t%s /* Build configuration list for %s */ = {" % (list_id, label))
        add("\t\t\tisa = XCConfigurationList;")
        add("\t\t\tbuildConfigurations = (")
        add("\t\t\t\t%s /* Debug */," % debug_id)
        add("\t\t\t\t%s /* Release */," % release_id)
        add("\t\t\t);")
        add("\t\t\tdefaultConfigurationIsVisible = 0;")
        add("\t\t\tdefaultConfigurationName = Release;")
        add("\t\t};")
    add("/* End XCConfigurationList section */")

    add("\t};")
    add("\trootObject = %s /* Project object */;" % project_uid)
    add("}")
    add("")

    project_dir = os.path.join(ROOT, PROJECT + ".xcodeproj")
    os.makedirs(project_dir, exist_ok=True)
    with open(os.path.join(project_dir, "project.pbxproj"), "w", encoding="utf-8", newline="\n") as handle:
        handle.write("\n".join(lines))

    scheme_dir = os.path.join(project_dir, "xcshareddata", "xcschemes")
    os.makedirs(scheme_dir, exist_ok=True)
    scheme = """<?xml version="1.0" encoding="UTF-8"?>
<Scheme
   LastUpgradeVersion = "1500"
   version = "1.7">
   <BuildAction
      parallelizeBuildables = "YES"
      buildImplicitDependencies = "YES">
      <BuildActionEntries>
         <BuildActionEntry
            buildForTesting = "YES"
            buildForRunning = "YES"
            buildForProfiling = "YES"
            buildForArchiving = "YES"
            buildForAnalyzing = "YES">
            <BuildableReference
               BuildableIdentifier = "primary"
               BlueprintIdentifier = "{app_target}"
               BuildableName = "HoardyIOS.app"
               BlueprintName = "HoardyIOS"
               ReferencedContainer = "container:{project}.xcodeproj">
            </BuildableReference>
         </BuildActionEntry>
      </BuildActionEntries>
   </BuildAction>
   <TestAction
      buildConfiguration = "Debug"
      selectedDebuggerIdentifier = "Xcode.DebuggerFoundation.Debugger.LLDB"
      selectedLauncherIdentifier = "Xcode.DebuggerFoundation.Launcher.LLDB"
      shouldUseLaunchSchemeArgsEnv = "YES">
      <Testables>
         <TestableReference
            skipped = "NO">
            <BuildableReference
               BuildableIdentifier = "primary"
               BlueprintIdentifier = "{test_target}"
               BuildableName = "HoardyIOSTests.xctest"
               BlueprintName = "HoardyIOSTests"
               ReferencedContainer = "container:{project}.xcodeproj">
            </BuildableReference>
         </TestableReference>
         <TestableReference
            skipped = "NO">
            <BuildableReference
               BuildableIdentifier = "primary"
               BlueprintIdentifier = "{ui_target}"
               BuildableName = "HoardyIOSUITests.xctest"
               BlueprintName = "HoardyIOSUITests"
               ReferencedContainer = "container:{project}.xcodeproj">
            </BuildableReference>
         </TestableReference>
      </Testables>
   </TestAction>
   <LaunchAction
      buildConfiguration = "Debug"
      selectedDebuggerIdentifier = "Xcode.DebuggerFoundation.Debugger.LLDB"
      selectedLauncherIdentifier = "Xcode.DebuggerFoundation.Launcher.LLDB"
      launchStyle = "0"
      useCustomWorkingDirectory = "NO"
      ignoresPersistentStateOnLaunch = "NO"
      debugDocumentVersioning = "YES"
      debugServiceExtension = "internal"
      allowLocationSimulation = "YES">
      <BuildableProductRunnable
         runnableDebuggingMode = "0">
         <BuildableReference
            BuildableIdentifier = "primary"
            BlueprintIdentifier = "{app_target}"
            BuildableName = "HoardyIOS.app"
            BlueprintName = "HoardyIOS"
            ReferencedContainer = "container:{project}.xcodeproj">
         </BuildableReference>
      </BuildableProductRunnable>
   </LaunchAction>
   <ProfileAction
      buildConfiguration = "Release"
      shouldUseLaunchSchemeArgsEnv = "YES"
      savedToolIdentifier = ""
      useCustomWorkingDirectory = "NO"
      debugDocumentVersioning = "YES">
      <BuildableProductRunnable
         runnableDebuggingMode = "0">
         <BuildableReference
            BuildableIdentifier = "primary"
            BlueprintIdentifier = "{app_target}"
            BuildableName = "HoardyIOS.app"
            BlueprintName = "HoardyIOS"
            ReferencedContainer = "container:{project}.xcodeproj">
         </BuildableReference>
      </BuildableProductRunnable>
   </ProfileAction>
   <AnalyzeAction
      buildConfiguration = "Debug">
   </AnalyzeAction>
   <ArchiveAction
      buildConfiguration = "Release"
      revealArchiveInOrganizer = "YES">
   </ArchiveAction>
</Scheme>
""".format(app_target=app_target, test_target=test_target, ui_target=ui_target, project=PROJECT)

    with open(os.path.join(scheme_dir, PROJECT + ".xcscheme"), "w", encoding="utf-8", newline="\n") as handle:
        handle.write(scheme)

    print("wrote %s.xcodeproj/project.pbxproj" % PROJECT)
    print("  app sources: %d" % len(app_sources))
    print("  test sources: %d" % len(test_sources))
    print("  ui test sources: %d" % len(ui_sources))


if __name__ == "__main__":
    main()
