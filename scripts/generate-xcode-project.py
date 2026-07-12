#!/usr/bin/env python3
"""Generate the checked-in JohnnyJohnny.xcodeproj deterministically.

The project deliberately uses traditional PBX groups so it opens in Xcode 26
without depending on Xcode's newer synchronized-folder project format.
"""

from __future__ import annotations

import hashlib
import os
from pathlib import Path
from typing import Iterable

ROOT = Path(__file__).resolve().parents[1]
PROJECT_DIR = ROOT / "JohnnyJohnny.xcodeproj"
PBXPROJ = PROJECT_DIR / "project.pbxproj"


def uid(label: str) -> str:
    return hashlib.sha1(label.encode("utf-8")).hexdigest()[:24].upper()


def pbx_string(value: str) -> str:
    safe = all(ch.isalnum() or ch in "_./$()@+-" for ch in value)
    if safe and value:
        return value
    return '"' + value.replace("\\", "\\\\").replace('"', '\\"') + '"'


def item(object_id: str, comment: str) -> str:
    return f"{object_id} /* {comment} */"


APP_TARGET = uid("target.app")
TEST_TARGET = uid("target.tests")
PROJECT = uid("project")
MAIN_GROUP = uid("group.root")
PRODUCTS_GROUP = uid("group.products")
APP_PRODUCT = uid("product.app")
TEST_PRODUCT = uid("product.tests")

APP_SOURCES_PHASE = uid("phase.app.sources")
APP_FRAMEWORKS_PHASE = uid("phase.app.frameworks")
APP_RESOURCES_PHASE = uid("phase.app.resources")
TEST_SOURCES_PHASE = uid("phase.tests.sources")
TEST_FRAMEWORKS_PHASE = uid("phase.tests.frameworks")
TEST_RESOURCES_PHASE = uid("phase.tests.resources")

PROJECT_CONFIG_LIST = uid("configlist.project")
APP_CONFIG_LIST = uid("configlist.app")
TEST_CONFIG_LIST = uid("configlist.tests")
PROJECT_DEBUG = uid("config.project.debug")
PROJECT_RELEASE = uid("config.project.release")
APP_DEBUG = uid("config.app.debug")
APP_RELEASE = uid("config.app.release")
TEST_DEBUG = uid("config.tests.debug")
TEST_RELEASE = uid("config.tests.release")

PACKAGE_AUTH0 = uid("package.auth0.swift")
PRODUCT_AUTH0 = uid("package.product.auth0")
BUILD_AUTH0 = uid("build.package.auth0")

TEST_PROXY = uid("proxy.tests.app")
TEST_DEPENDENCY = uid("dependency.tests.app")


def sorted_files(base: Path, suffixes: tuple[str, ...]) -> list[Path]:
    return sorted(
        (path for path in base.rglob("*") if path.is_file() and path.suffix in suffixes),
        key=lambda path: path.as_posix().lower(),
    )


app_source_paths = sorted_files(ROOT / "JohnnyJohnny", (".swift",))
test_source_paths = sorted_files(ROOT / "JohnnyJohnnyTests", (".swift",))

# Only top-level asset catalog and plist resources are Xcode build resources.
resource_paths = [
    ROOT / "JohnnyJohnny/Resources/Assets.xcassets",
    ROOT / "JohnnyJohnny/Resources/Auth0.plist",
    ROOT / "JohnnyJohnny/Resources/PrivacyInfo.xcprivacy",
]

app_ref_ids = {path: uid(f"fileref:{path.relative_to(ROOT).as_posix()}") for path in app_source_paths}
test_ref_ids = {path: uid(f"fileref:{path.relative_to(ROOT).as_posix()}") for path in test_source_paths}
resource_ref_ids = {path: uid(f"fileref:{path.relative_to(ROOT).as_posix()}") for path in resource_paths}
info_plist = ROOT / "JohnnyJohnny/Resources/Info.plist"
info_plist_ref = uid(f"fileref:{info_plist.relative_to(ROOT).as_posix()}")

app_build_ids = {path: uid(f"build:app:{path.relative_to(ROOT).as_posix()}") for path in app_source_paths}
test_build_ids = {path: uid(f"build:test:{path.relative_to(ROOT).as_posix()}") for path in test_source_paths}
resource_build_ids = {path: uid(f"build:resource:{path.relative_to(ROOT).as_posix()}") for path in resource_paths}

# Documentation and scripts are visible in the navigator but are not target resources.
root_docs = [ROOT / ".gitignore", ROOT / "README.md", ROOT / "CHANGE_SUMMARY.md"]
doc_paths = sorted_files(ROOT / "docs", (".md",))
script_paths = sorted_files(ROOT / "scripts", (".sh", ".py"))
nav_ref_ids = {
    path: uid(f"fileref:{path.relative_to(ROOT).as_posix()}")
    for path in [*root_docs, *doc_paths, *script_paths]
}

# Group IDs mirror source folders.
source_group_paths = [
    ROOT / "JohnnyJohnny",
    *(path for path in sorted((ROOT / "JohnnyJohnny").iterdir()) if path.is_dir()),
    ROOT / "JohnnyJohnnyTests",
    ROOT / "docs",
    ROOT / "scripts",
]
group_ids = {
    path: uid(f"group:{path.relative_to(ROOT).as_posix()}") for path in source_group_paths
}

build_files: list[str] = []
for path in app_source_paths:
    build_files.append(
        f"\t\t{item(app_build_ids[path], path.name + ' in Sources')} = "
        f"{{isa = PBXBuildFile; fileRef = {item(app_ref_ids[path], path.name)}; }};"
    )
for path in test_source_paths:
    build_files.append(
        f"\t\t{item(test_build_ids[path], path.name + ' in Sources')} = "
        f"{{isa = PBXBuildFile; fileRef = {item(test_ref_ids[path], path.name)}; }};"
    )
for path in resource_paths:
    build_files.append(
        f"\t\t{item(resource_build_ids[path], path.name + ' in Resources')} = "
        f"{{isa = PBXBuildFile; fileRef = {item(resource_ref_ids[path], path.name)}; }};"
    )
build_files.append(
    f"\t\t{item(BUILD_AUTH0, 'Auth0 in Frameworks')} = "
    f"{{isa = PBXBuildFile; productRef = {item(PRODUCT_AUTH0, 'Auth0')}; }};"
)

file_refs: list[str] = [
    f"\t\t{item(APP_PRODUCT, 'JohnnyJohnny.app')} = {{isa = PBXFileReference; explicitFileType = wrapper.application; includeInIndex = 0; path = JohnnyJohnny.app; sourceTree = BUILT_PRODUCTS_DIR; }};",
    f"\t\t{item(TEST_PRODUCT, 'JohnnyJohnnyTests.xctest')} = {{isa = PBXFileReference; explicitFileType = wrapper.cfbundle; includeInIndex = 0; path = JohnnyJohnnyTests.xctest; sourceTree = BUILT_PRODUCTS_DIR; }};",
]
for path, ref_id in sorted(app_ref_ids.items(), key=lambda entry: entry[0].as_posix().lower()):
    file_refs.append(
        f"\t\t{item(ref_id, path.name)} = {{isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = {pbx_string(path.name)}; sourceTree = \"<group>\"; }};"
    )
for path, ref_id in sorted(test_ref_ids.items(), key=lambda entry: entry[0].as_posix().lower()):
    file_refs.append(
        f"\t\t{item(ref_id, path.name)} = {{isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = {pbx_string(path.name)}; sourceTree = \"<group>\"; }};"
    )
for path, ref_id in sorted(resource_ref_ids.items(), key=lambda entry: entry[0].as_posix().lower()):
    file_type = "folder.assetcatalog" if path.suffix == ".xcassets" else "text.plist.xml"
    file_refs.append(
        f"\t\t{item(ref_id, path.name)} = {{isa = PBXFileReference; lastKnownFileType = {file_type}; path = {pbx_string(path.name)}; sourceTree = \"<group>\"; }};"
    )
file_refs.append(
    f"\t\t{item(info_plist_ref, 'Info.plist')} = {{isa = PBXFileReference; lastKnownFileType = text.plist.xml; path = Info.plist; sourceTree = \"<group>\"; }};"
)
for path, ref_id in sorted(nav_ref_ids.items(), key=lambda entry: entry[0].as_posix().lower()):
    if path.suffix == ".md":
        file_type = "net.daringfireball.markdown"
    elif path.suffix == ".sh":
        file_type = "text.script.sh"
    elif path.suffix == ".py":
        file_type = "text.script.python"
    else:
        file_type = "text"
    file_refs.append(
        f"\t\t{item(ref_id, path.name)} = {{isa = PBXFileReference; lastKnownFileType = {file_type}; path = {pbx_string(path.name)}; sourceTree = \"<group>\"; }};"
    )


def group_block(group_id: str, name: str, path: str | None, children: Iterable[tuple[str, str]]) -> str:
    path_line = f"\n\t\t\tpath = {pbx_string(path)};" if path else ""
    child_lines = "\n".join(f"\t\t\t\t{item(child_id, comment)}," for child_id, comment in children)
    return (
        f"\t\t{item(group_id, name)} = {{\n"
        f"\t\t\tisa = PBXGroup;\n"
        f"\t\t\tchildren = (\n{child_lines}\n\t\t\t);"
        f"{path_line}\n"
        f"\t\t\tsourceTree = \"<group>\";\n"
        f"\t\t}};"
    )


groups: list[str] = []
app_root = ROOT / "JohnnyJohnny"
app_subdirs = sorted((path for path in app_root.iterdir() if path.is_dir()), key=lambda p: p.name.lower())
root_children: list[tuple[str, str]] = [
    (group_ids[app_root], "JohnnyJohnny"),
    (group_ids[ROOT / "JohnnyJohnnyTests"], "JohnnyJohnnyTests"),
    (group_ids[ROOT / "docs"], "docs"),
    (group_ids[ROOT / "scripts"], "scripts"),
]
for path in root_docs:
    root_children.append((nav_ref_ids[path], path.name))
root_children.append((PRODUCTS_GROUP, "Products"))
groups.append(group_block(MAIN_GROUP, "Project", None, root_children))

groups.append(
    group_block(
        group_ids[app_root],
        "JohnnyJohnny",
        "JohnnyJohnny",
        [(group_ids[path], path.name) for path in app_subdirs],
    )
)

for directory in app_subdirs:
    children: list[tuple[str, str]] = []
    if directory.name == "Resources":
        for resource in sorted(resource_paths, key=lambda path: path.name.lower()):
            children.append((resource_ref_ids[resource], resource.name))
        children.append((info_plist_ref, "Info.plist"))
    else:
        for source in sorted((path for path in app_source_paths if path.parent == directory), key=lambda p: p.name.lower()):
            children.append((app_ref_ids[source], source.name))
    groups.append(group_block(group_ids[directory], directory.name, directory.name, children))

groups.append(
    group_block(
        group_ids[ROOT / "JohnnyJohnnyTests"],
        "JohnnyJohnnyTests",
        "JohnnyJohnnyTests",
        [(test_ref_ids[path], path.name) for path in test_source_paths],
    )
)
groups.append(
    group_block(
        group_ids[ROOT / "docs"],
        "docs",
        "docs",
        [(nav_ref_ids[path], path.name) for path in doc_paths],
    )
)
groups.append(
    group_block(
        group_ids[ROOT / "scripts"],
        "scripts",
        "scripts",
        [(nav_ref_ids[path], path.name) for path in script_paths],
    )
)
groups.append(
    group_block(
        PRODUCTS_GROUP,
        "Products",
        None,
        [(APP_PRODUCT, "JohnnyJohnny.app"), (TEST_PRODUCT, "JohnnyJohnnyTests.xctest")],
    )
)

app_source_build_items = "\n".join(
    f"\t\t\t\t{item(app_build_ids[path], path.name + ' in Sources')}," for path in app_source_paths
)
test_source_build_items = "\n".join(
    f"\t\t\t\t{item(test_build_ids[path], path.name + ' in Sources')}," for path in test_source_paths
)
resource_build_items = "\n".join(
    f"\t\t\t\t{item(resource_build_ids[path], path.name + ' in Resources')}," for path in resource_paths
)

project_debug_settings = """
\t\t\t\tALWAYS_SEARCH_USER_PATHS = NO;
\t\t\t\tASSETCATALOG_COMPILER_GENERATE_SWIFT_ASSET_SYMBOL_EXTENSIONS = YES;
\t\t\t\tCLANG_ANALYZER_NONNULL = YES;
\t\t\t\tCLANG_ANALYZER_NUMBER_OBJECT_CONVERSION = YES_AGGRESSIVE;
\t\t\t\tCLANG_CXX_LANGUAGE_STANDARD = \"gnu++20\";
\t\t\t\tCLANG_ENABLE_MODULES = YES;
\t\t\t\tCLANG_ENABLE_OBJC_ARC = YES;
\t\t\t\tCLANG_ENABLE_OBJC_WEAK = YES;
\t\t\t\tCLANG_WARN_BLOCK_CAPTURE_AUTORELEASING = YES;
\t\t\t\tCLANG_WARN_BOOL_CONVERSION = YES;
\t\t\t\tCLANG_WARN_COMMA = YES;
\t\t\t\tCLANG_WARN_CONSTANT_CONVERSION = YES;
\t\t\t\tCLANG_WARN_DEPRECATED_OBJC_IMPLEMENTATIONS = YES;
\t\t\t\tCLANG_WARN_DIRECT_OBJC_ISA_USAGE = YES_ERROR;
\t\t\t\tCLANG_WARN_DOCUMENTATION_COMMENTS = YES;
\t\t\t\tCLANG_WARN_EMPTY_BODY = YES;
\t\t\t\tCLANG_WARN_ENUM_CONVERSION = YES;
\t\t\t\tCLANG_WARN_INFINITE_RECURSION = YES;
\t\t\t\tCLANG_WARN_INT_CONVERSION = YES;
\t\t\t\tCLANG_WARN_NON_LITERAL_NULL_CONVERSION = YES;
\t\t\t\tCLANG_WARN_OBJC_IMPLICIT_RETAIN_SELF = YES;
\t\t\t\tCLANG_WARN_OBJC_LITERAL_CONVERSION = YES;
\t\t\t\tCLANG_WARN_OBJC_ROOT_CLASS = YES_ERROR;
\t\t\t\tCLANG_WARN_QUOTED_INCLUDE_IN_FRAMEWORK_HEADER = YES;
\t\t\t\tCLANG_WARN_RANGE_LOOP_ANALYSIS = YES;
\t\t\t\tCLANG_WARN_STRICT_PROTOTYPES = YES;
\t\t\t\tCLANG_WARN_SUSPICIOUS_MOVE = YES;
\t\t\t\tCLANG_WARN_UNGUARDED_AVAILABILITY = YES_AGGRESSIVE;
\t\t\t\tCLANG_WARN_UNREACHABLE_CODE = YES;
\t\t\t\tCLANG_WARN__DUPLICATE_METHOD_MATCH = YES;
\t\t\t\tCOPY_PHASE_STRIP = NO;
\t\t\t\tDEBUG_INFORMATION_FORMAT = dwarf;
\t\t\t\tENABLE_STRICT_OBJC_MSGSEND = YES;
\t\t\t\tENABLE_TESTABILITY = YES;
\t\t\t\tENABLE_USER_SCRIPT_SANDBOXING = YES;
\t\t\t\tGCC_C_LANGUAGE_STANDARD = gnu17;
\t\t\t\tGCC_DYNAMIC_NO_PIC = NO;
\t\t\t\tGCC_NO_COMMON_BLOCKS = YES;
\t\t\t\tGCC_OPTIMIZATION_LEVEL = 0;
\t\t\t\tGCC_PREPROCESSOR_DEFINITIONS = (\n\t\t\t\t\t\"DEBUG=1\",\n\t\t\t\t\t\"$(inherited)\",\n\t\t\t\t);
\t\t\t\tGCC_WARN_64_TO_32_BIT_CONVERSION = YES;
\t\t\t\tGCC_WARN_ABOUT_RETURN_TYPE = YES_ERROR;
\t\t\t\tGCC_WARN_UNDECLARED_SELECTOR = YES;
\t\t\t\tGCC_WARN_UNINITIALIZED_AUTOS = YES_AGGRESSIVE;
\t\t\t\tGCC_WARN_UNUSED_FUNCTION = YES;
\t\t\t\tGCC_WARN_UNUSED_VARIABLE = YES;
\t\t\t\tIPHONEOS_DEPLOYMENT_TARGET = 18.0;
\t\t\t\tLOCALIZATION_PREFERS_STRING_CATALOGS = YES;
\t\t\t\tMTL_ENABLE_DEBUG_INFO = INCLUDE_SOURCE;
\t\t\t\tMTL_FAST_MATH = YES;
\t\t\t\tONLY_ACTIVE_ARCH = YES;
\t\t\t\tSDKROOT = iphoneos;
\t\t\t\tSWIFT_ACTIVE_COMPILATION_CONDITIONS = \"DEBUG $(inherited)\";
\t\t\t\tSWIFT_OPTIMIZATION_LEVEL = \"-Onone\";
""".strip("\n")

project_release_settings = project_debug_settings.replace(
    "\t\t\t\tCOPY_PHASE_STRIP = NO;", "\t\t\t\tCOPY_PHASE_STRIP = YES;"
).replace(
    "\t\t\t\tDEBUG_INFORMATION_FORMAT = dwarf;", "\t\t\t\tDEBUG_INFORMATION_FORMAT = \"dwarf-with-dsym\";"
).replace(
    "\t\t\t\tENABLE_TESTABILITY = YES;\n", ""
).replace(
    "\t\t\t\tGCC_DYNAMIC_NO_PIC = NO;\n", ""
).replace(
    "\t\t\t\tGCC_OPTIMIZATION_LEVEL = 0;\n", ""
).replace(
    "\t\t\t\tGCC_PREPROCESSOR_DEFINITIONS = (\n\t\t\t\t\t\"DEBUG=1\",\n\t\t\t\t\t\"$(inherited)\",\n\t\t\t\t);\n", ""
).replace(
    "\t\t\t\tMTL_ENABLE_DEBUG_INFO = INCLUDE_SOURCE;", "\t\t\t\tMTL_ENABLE_DEBUG_INFO = NO;"
).replace(
    "\t\t\t\tONLY_ACTIVE_ARCH = YES;\n", ""
).replace(
    "\t\t\t\tSWIFT_ACTIVE_COMPILATION_CONDITIONS = \"DEBUG $(inherited)\";\n", ""
).replace(
    "\t\t\t\tSWIFT_OPTIMIZATION_LEVEL = \"-Onone\";", "\t\t\t\tSWIFT_COMPILATION_MODE = wholemodule;\n\t\t\t\tVALIDATE_PRODUCT = YES;"
)

app_settings = """
\t\t\t\tASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;
\t\t\t\tASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME = AccentColor;
\t\t\t\tCODE_SIGN_STYLE = Automatic;
\t\t\t\tCURRENT_PROJECT_VERSION = 1;
\t\t\t\tDEVELOPMENT_TEAM = \"\";
\t\t\t\tENABLE_APPINTENTS_METADATA_EXTRACTION = YES;
\t\t\t\tENABLE_PREVIEWS = YES;
\t\t\t\tGENERATE_INFOPLIST_FILE = NO;
\t\t\t\tINFOPLIST_FILE = JohnnyJohnny/Resources/Info.plist;
\t\t\t\tIPHONEOS_DEPLOYMENT_TARGET = 18.0;
\t\t\t\tLD_RUNPATH_SEARCH_PATHS = (\n\t\t\t\t\t\"$(inherited)\",\n\t\t\t\t\t\"@executable_path/Frameworks\",\n\t\t\t\t);
\t\t\t\tMARKETING_VERSION = 1.0.0;
\t\t\t\tPRODUCT_BUNDLE_IDENTIFIER = org.mycroftai.johnnyjohnny;
\t\t\t\tPRODUCT_NAME = \"$(TARGET_NAME)\";
\t\t\t\tSUPPORTED_PLATFORMS = \"iphoneos iphonesimulator\";
\t\t\t\tSUPPORTS_MACCATALYST = NO;
\t\t\t\tSWIFT_EMIT_LOC_STRINGS = YES;
\t\t\t\tSWIFT_STRICT_CONCURRENCY = minimal;
\t\t\t\tSWIFT_VERSION = 5.0;
\t\t\t\tTARGETED_DEVICE_FAMILY = 1;
""".strip("\n")

test_settings = """
\t\t\t\tBUNDLE_LOADER = \"$(TEST_HOST)\";
\t\t\t\tCODE_SIGN_STYLE = Automatic;
\t\t\t\tCURRENT_PROJECT_VERSION = 1;
\t\t\t\tDEVELOPMENT_TEAM = \"\";
\t\t\t\tGENERATE_INFOPLIST_FILE = YES;
\t\t\t\tIPHONEOS_DEPLOYMENT_TARGET = 18.0;
\t\t\t\tLD_RUNPATH_SEARCH_PATHS = (\n\t\t\t\t\t\"$(inherited)\",\n\t\t\t\t\t\"@executable_path/Frameworks\",\n\t\t\t\t\t\"@loader_path/Frameworks\",\n\t\t\t\t);
\t\t\t\tMARKETING_VERSION = 1.0;
\t\t\t\tPRODUCT_BUNDLE_IDENTIFIER = org.mycroftai.johnnyjohnny.tests;
\t\t\t\tPRODUCT_NAME = \"$(TARGET_NAME)\";
\t\t\t\tSUPPORTED_PLATFORMS = \"iphoneos iphonesimulator\";
\t\t\t\tSWIFT_EMIT_LOC_STRINGS = NO;
\t\t\t\tSWIFT_STRICT_CONCURRENCY = minimal;
\t\t\t\tSWIFT_VERSION = 5.0;
\t\t\t\tTARGETED_DEVICE_FAMILY = 1;
\t\t\t\tTEST_HOST = \"$(BUILT_PRODUCTS_DIR)/JohnnyJohnny.app/$(BUNDLE_EXECUTABLE_FOLDER_PATH)/JohnnyJohnny\";
\t\t\t\tTEST_TARGET_NAME = JohnnyJohnny;
""".strip("\n")

content = f"""// !$*UTF8*$!
{{
\tarchiveVersion = 1;
\tclasses = {{
\t}};
\tobjectVersion = 60;
\tobjects = {{

/* Begin PBXBuildFile section */
{os.linesep.join(sorted(build_files))}
/* End PBXBuildFile section */

/* Begin PBXContainerItemProxy section */
\t\t{item(TEST_PROXY, 'PBXContainerItemProxy')} = {{
\t\t\tisa = PBXContainerItemProxy;
\t\t\tcontainerPortal = {item(PROJECT, 'Project object')};
\t\t\tproxyType = 1;
\t\t\tremoteGlobalIDString = {APP_TARGET};
\t\t\tremoteInfo = JohnnyJohnny;
\t\t}};
/* End PBXContainerItemProxy section */

/* Begin PBXFileReference section */
{os.linesep.join(sorted(file_refs))}
/* End PBXFileReference section */

/* Begin PBXFrameworksBuildPhase section */
\t\t{item(APP_FRAMEWORKS_PHASE, 'Frameworks')} = {{
\t\t\tisa = PBXFrameworksBuildPhase;
\t\t\tbuildActionMask = 2147483647;
\t\t\tfiles = (
\t\t\t\t{item(BUILD_AUTH0, 'Auth0 in Frameworks')},
\t\t\t);
\t\t\trunOnlyForDeploymentPostprocessing = 0;
\t\t}};
\t\t{item(TEST_FRAMEWORKS_PHASE, 'Frameworks')} = {{
\t\t\tisa = PBXFrameworksBuildPhase;
\t\t\tbuildActionMask = 2147483647;
\t\t\tfiles = (
\t\t\t);
\t\t\trunOnlyForDeploymentPostprocessing = 0;
\t\t}};
/* End PBXFrameworksBuildPhase section */

/* Begin PBXGroup section */
{os.linesep.join(groups)}
/* End PBXGroup section */

/* Begin PBXNativeTarget section */
\t\t{item(APP_TARGET, 'JohnnyJohnny')} = {{
\t\t\tisa = PBXNativeTarget;
\t\t\tbuildConfigurationList = {item(APP_CONFIG_LIST, 'Build configuration list for PBXNativeTarget JohnnyJohnny')};
\t\t\tbuildPhases = (
\t\t\t\t{item(APP_SOURCES_PHASE, 'Sources')},
\t\t\t\t{item(APP_FRAMEWORKS_PHASE, 'Frameworks')},
\t\t\t\t{item(APP_RESOURCES_PHASE, 'Resources')},
\t\t\t);
\t\t\tbuildRules = (
\t\t\t);
\t\t\tdependencies = (
\t\t\t);
\t\t\tname = JohnnyJohnny;
\t\t\tpackageProductDependencies = (
\t\t\t\t{item(PRODUCT_AUTH0, 'Auth0')},
\t\t\t);
\t\t\tproductName = JohnnyJohnny;
\t\t\tproductReference = {item(APP_PRODUCT, 'JohnnyJohnny.app')};
\t\t\tproductType = \"com.apple.product-type.application\";
\t\t}};
\t\t{item(TEST_TARGET, 'JohnnyJohnnyTests')} = {{
\t\t\tisa = PBXNativeTarget;
\t\t\tbuildConfigurationList = {item(TEST_CONFIG_LIST, 'Build configuration list for PBXNativeTarget JohnnyJohnnyTests')};
\t\t\tbuildPhases = (
\t\t\t\t{item(TEST_SOURCES_PHASE, 'Sources')},
\t\t\t\t{item(TEST_FRAMEWORKS_PHASE, 'Frameworks')},
\t\t\t\t{item(TEST_RESOURCES_PHASE, 'Resources')},
\t\t\t);
\t\t\tbuildRules = (
\t\t\t);
\t\t\tdependencies = (
\t\t\t\t{item(TEST_DEPENDENCY, 'PBXTargetDependency')},
\t\t\t);
\t\t\tname = JohnnyJohnnyTests;
\t\t\tpackageProductDependencies = (
\t\t\t);
\t\t\tproductName = JohnnyJohnnyTests;
\t\t\tproductReference = {item(TEST_PRODUCT, 'JohnnyJohnnyTests.xctest')};
\t\t\tproductType = \"com.apple.product-type.bundle.unit-test\";
\t\t}};
/* End PBXNativeTarget section */

/* Begin PBXProject section */
\t\t{item(PROJECT, 'Project object')} = {{
\t\t\tisa = PBXProject;
\t\t\tattributes = {{
\t\t\t\tBuildIndependentTargetsInParallel = YES;
\t\t\t\tLastSwiftUpdateCheck = 2660;
\t\t\t\tLastUpgradeCheck = 2660;
\t\t\t\tTargetAttributes = {{
\t\t\t\t\t{APP_TARGET} = {{
\t\t\t\t\t\tCreatedOnToolsVersion = 26.6;
\t\t\t\t\t}};
\t\t\t\t\t{TEST_TARGET} = {{
\t\t\t\t\t\tCreatedOnToolsVersion = 26.6;
\t\t\t\t\t\tTestTargetID = {APP_TARGET};
\t\t\t\t\t}};
\t\t\t\t}};
\t\t\t}};
\t\t\tbuildConfigurationList = {item(PROJECT_CONFIG_LIST, 'Build configuration list for PBXProject JohnnyJohnny')};
\t\t\tcompatibilityVersion = \"Xcode 15.0\";
\t\t\tdevelopmentRegion = en;
\t\t\thasScannedForEncodings = 0;
\t\t\tknownRegions = (
\t\t\t\ten,
\t\t\t\tBase,
\t\t\t);
\t\t\tmainGroup = {item(MAIN_GROUP, 'Project')};
\t\t\tpackageReferences = (
\t\t\t\t{item(PACKAGE_AUTH0, 'XCRemoteSwiftPackageReference Auth0.swift')},
\t\t\t);
\t\t\tproductRefGroup = {item(PRODUCTS_GROUP, 'Products')};
\t\t\tprojectDirPath = \"\";
\t\t\tprojectRoot = \"\";
\t\t\ttargets = (
\t\t\t\t{item(APP_TARGET, 'JohnnyJohnny')},
\t\t\t\t{item(TEST_TARGET, 'JohnnyJohnnyTests')},
\t\t\t);
\t\t}};
/* End PBXProject section */

/* Begin PBXResourcesBuildPhase section */
\t\t{item(APP_RESOURCES_PHASE, 'Resources')} = {{
\t\t\tisa = PBXResourcesBuildPhase;
\t\t\tbuildActionMask = 2147483647;
\t\t\tfiles = (
{resource_build_items}
\t\t\t);
\t\t\trunOnlyForDeploymentPostprocessing = 0;
\t\t}};
\t\t{item(TEST_RESOURCES_PHASE, 'Resources')} = {{
\t\t\tisa = PBXResourcesBuildPhase;
\t\t\tbuildActionMask = 2147483647;
\t\t\tfiles = (
\t\t\t);
\t\t\trunOnlyForDeploymentPostprocessing = 0;
\t\t}};
/* End PBXResourcesBuildPhase section */

/* Begin PBXSourcesBuildPhase section */
\t\t{item(APP_SOURCES_PHASE, 'Sources')} = {{
\t\t\tisa = PBXSourcesBuildPhase;
\t\t\tbuildActionMask = 2147483647;
\t\t\tfiles = (
{app_source_build_items}
\t\t\t);
\t\t\trunOnlyForDeploymentPostprocessing = 0;
\t\t}};
\t\t{item(TEST_SOURCES_PHASE, 'Sources')} = {{
\t\t\tisa = PBXSourcesBuildPhase;
\t\t\tbuildActionMask = 2147483647;
\t\t\tfiles = (
{test_source_build_items}
\t\t\t);
\t\t\trunOnlyForDeploymentPostprocessing = 0;
\t\t}};
/* End PBXSourcesBuildPhase section */

/* Begin PBXTargetDependency section */
\t\t{item(TEST_DEPENDENCY, 'PBXTargetDependency')} = {{
\t\t\tisa = PBXTargetDependency;
\t\t\ttarget = {item(APP_TARGET, 'JohnnyJohnny')};
\t\t\ttargetProxy = {item(TEST_PROXY, 'PBXContainerItemProxy')};
\t\t}};
/* End PBXTargetDependency section */

/* Begin XCBuildConfiguration section */
\t\t{item(PROJECT_DEBUG, 'Debug')} = {{
\t\t\tisa = XCBuildConfiguration;
\t\t\tbuildSettings = {{
{project_debug_settings}
\t\t\t}};
\t\t\tname = Debug;
\t\t}};
\t\t{item(PROJECT_RELEASE, 'Release')} = {{
\t\t\tisa = XCBuildConfiguration;
\t\t\tbuildSettings = {{
{project_release_settings}
\t\t\t}};
\t\t\tname = Release;
\t\t}};
\t\t{item(APP_DEBUG, 'Debug')} = {{
\t\t\tisa = XCBuildConfiguration;
\t\t\tbuildSettings = {{
{app_settings}
\t\t\t}};
\t\t\tname = Debug;
\t\t}};
\t\t{item(APP_RELEASE, 'Release')} = {{
\t\t\tisa = XCBuildConfiguration;
\t\t\tbuildSettings = {{
{app_settings}
\t\t\t}};
\t\t\tname = Release;
\t\t}};
\t\t{item(TEST_DEBUG, 'Debug')} = {{
\t\t\tisa = XCBuildConfiguration;
\t\t\tbuildSettings = {{
{test_settings}
\t\t\t}};
\t\t\tname = Debug;
\t\t}};
\t\t{item(TEST_RELEASE, 'Release')} = {{
\t\t\tisa = XCBuildConfiguration;
\t\t\tbuildSettings = {{
{test_settings}
\t\t\t}};
\t\t\tname = Release;
\t\t}};
/* End XCBuildConfiguration section */

/* Begin XCConfigurationList section */
\t\t{item(PROJECT_CONFIG_LIST, 'Build configuration list for PBXProject JohnnyJohnny')} = {{
\t\t\tisa = XCConfigurationList;
\t\t\tbuildConfigurations = (
\t\t\t\t{item(PROJECT_DEBUG, 'Debug')},
\t\t\t\t{item(PROJECT_RELEASE, 'Release')},
\t\t\t);
\t\t\tdefaultConfigurationIsVisible = 0;
\t\t\tdefaultConfigurationName = Release;
\t\t}};
\t\t{item(APP_CONFIG_LIST, 'Build configuration list for PBXNativeTarget JohnnyJohnny')} = {{
\t\t\tisa = XCConfigurationList;
\t\t\tbuildConfigurations = (
\t\t\t\t{item(APP_DEBUG, 'Debug')},
\t\t\t\t{item(APP_RELEASE, 'Release')},
\t\t\t);
\t\t\tdefaultConfigurationIsVisible = 0;
\t\t\tdefaultConfigurationName = Release;
\t\t}};
\t\t{item(TEST_CONFIG_LIST, 'Build configuration list for PBXNativeTarget JohnnyJohnnyTests')} = {{
\t\t\tisa = XCConfigurationList;
\t\t\tbuildConfigurations = (
\t\t\t\t{item(TEST_DEBUG, 'Debug')},
\t\t\t\t{item(TEST_RELEASE, 'Release')},
\t\t\t);
\t\t\tdefaultConfigurationIsVisible = 0;
\t\t\tdefaultConfigurationName = Release;
\t\t}};
/* End XCConfigurationList section */

/* Begin XCRemoteSwiftPackageReference section */
\t\t{item(PACKAGE_AUTH0, 'XCRemoteSwiftPackageReference Auth0.swift')} = {{
\t\t\tisa = XCRemoteSwiftPackageReference;
\t\t\trepositoryURL = \"https://github.com/auth0/Auth0.swift\";
\t\t\trequirement = {{
\t\t\t\tkind = exactVersion;
\t\t\t\tversion = 2.25.0;
\t\t\t}};
\t\t}};
/* End XCRemoteSwiftPackageReference section */

/* Begin XCSwiftPackageProductDependency section */
\t\t{item(PRODUCT_AUTH0, 'Auth0')} = {{
\t\t\tisa = XCSwiftPackageProductDependency;
\t\t\tpackage = {item(PACKAGE_AUTH0, 'XCRemoteSwiftPackageReference Auth0.swift')};
\t\t\tproductName = Auth0;
\t\t}};
/* End XCSwiftPackageProductDependency section */
\t}};
\trootObject = {item(PROJECT, 'Project object')};
}}
"""

PROJECT_DIR.mkdir(parents=True, exist_ok=True)
PBXPROJ.write_text(content, encoding="utf-8")

workspace_dir = PROJECT_DIR / "project.xcworkspace"
workspace_dir.mkdir(parents=True, exist_ok=True)
(workspace_dir / "contents.xcworkspacedata").write_text(
    '<?xml version="1.0" encoding="UTF-8"?>\n'
    '<Workspace version="1.0">\n'
    '   <FileRef location="self:"></FileRef>\n'
    '</Workspace>\n',
    encoding="utf-8",
)

scheme_dir = PROJECT_DIR / "xcshareddata/xcschemes"
scheme_dir.mkdir(parents=True, exist_ok=True)
scheme = f'''<?xml version="1.0" encoding="UTF-8"?>
<Scheme
   LastUpgradeVersion = "2660"
   version = "1.7">
   <BuildAction
      parallelizeBuildables = "YES"
      buildImplicitDependencies = "YES"
      buildArchitectures = "Automatic">
      <BuildActionEntries>
         <BuildActionEntry
            buildForTesting = "YES"
            buildForRunning = "YES"
            buildForProfiling = "YES"
            buildForArchiving = "YES"
            buildForAnalyzing = "YES">
            <BuildableReference
               BuildableIdentifier = "primary"
               BlueprintIdentifier = "{APP_TARGET}"
               BuildableName = "JohnnyJohnny.app"
               BlueprintName = "JohnnyJohnny"
               ReferencedContainer = "container:JohnnyJohnny.xcodeproj">
            </BuildableReference>
         </BuildActionEntry>
      </BuildActionEntries>
   </BuildAction>
   <TestAction
      buildConfiguration = "Debug"
      selectedDebuggerIdentifier = "Xcode.DebuggerFoundation.Debugger.LLDB"
      selectedLauncherIdentifier = "Xcode.DebuggerFoundation.Launcher.LLDB"
      shouldUseLaunchSchemeArgsEnv = "YES"
      shouldAutocreateTestPlan = "YES">
      <Testables>
         <TestableReference
            skipped = "NO"
            parallelizable = "YES">
            <BuildableReference
               BuildableIdentifier = "primary"
               BlueprintIdentifier = "{TEST_TARGET}"
               BuildableName = "JohnnyJohnnyTests.xctest"
               BlueprintName = "JohnnyJohnnyTests"
               ReferencedContainer = "container:JohnnyJohnny.xcodeproj">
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
      <BuildableProductRunnable runnableDebuggingMode = "0">
         <BuildableReference
            BuildableIdentifier = "primary"
            BlueprintIdentifier = "{APP_TARGET}"
            BuildableName = "JohnnyJohnny.app"
            BlueprintName = "JohnnyJohnny"
            ReferencedContainer = "container:JohnnyJohnny.xcodeproj">
         </BuildableReference>
      </BuildableProductRunnable>
   </LaunchAction>
   <ProfileAction
      buildConfiguration = "Release"
      shouldUseLaunchSchemeArgsEnv = "YES"
      savedToolIdentifier = ""
      useCustomWorkingDirectory = "NO"
      debugDocumentVersioning = "YES">
      <BuildableProductRunnable runnableDebuggingMode = "0">
         <BuildableReference
            BuildableIdentifier = "primary"
            BlueprintIdentifier = "{APP_TARGET}"
            BuildableName = "JohnnyJohnny.app"
            BlueprintName = "JohnnyJohnny"
            ReferencedContainer = "container:JohnnyJohnny.xcodeproj">
         </BuildableReference>
      </BuildableProductRunnable>
   </ProfileAction>
   <AnalyzeAction buildConfiguration = "Debug"></AnalyzeAction>
   <ArchiveAction
      buildConfiguration = "Release"
      revealArchiveInOrganizer = "YES">
   </ArchiveAction>
</Scheme>
'''
(scheme_dir / "JohnnyJohnny.xcscheme").write_text(scheme, encoding="utf-8")

print(f"Generated {PBXPROJ.relative_to(ROOT)}")
print(f"App sources: {len(app_source_paths)}")
print(f"Test sources: {len(test_source_paths)}")
print(f"Resources: {len(resource_paths)}")
