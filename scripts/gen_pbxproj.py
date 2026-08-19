#!/usr/bin/env python3
"""Generate BugShot.xcodeproj/project.pbxproj."""
from pathlib import Path

ROOT = Path("/Users/luochen/Documents/Project_Baize_PM_Workspace/08_工具/BugShot")
SOURCES = [
    "AlbumRules.swift",
    "BugShotApp.swift",
    "CacheStore.swift",
    "ContentView.swift",
    "CrashReporting.swift",
    "DeviceService.swift",
    "Models.swift",
    "PanelController.swift",
    "ShotStore.swift",
    "Theme.swift",
]

def fid(n: int) -> str:
    return f"A1B2C3D4E5F60718293A{n:04d}"

project = fid(1)
target = fid(2)
product = fid(3)
sources_phase = fid(4)
resources_phase = fid(5)
frameworks_phase = fid(6)
group_root = fid(7)
group_src = fid(8)
group_products = fid(9)
group_fw = fid(10)
conf_list_proj = fid(11)
conf_list_tgt = fid(12)
conf_proj_d = fid(13)
conf_proj_r = fid(14)
conf_tgt_d = fid(15)
conf_tgt_r = fid(16)
assets_ref = fid(17)
assets_build = fid(18)
ic_ref = fid(19)
ic_build = fid(20)
plist_ref = fid(21)
ent_ref = fid(22)

src_refs = {name: fid(100 + i) for i, name in enumerate(SOURCES)}
src_builds = {name: fid(200 + i) for i, name in enumerate(SOURCES)}

build_files = []
for name in SOURCES:
    build_files.append(
        f"\t\t{src_builds[name]} /* {name} in Sources */ = {{isa = PBXBuildFile; fileRef = {src_refs[name]} /* {name} */; }};"
    )
build_files.append(
    f"\t\t{assets_build} /* Assets.xcassets in Resources */ = {{isa = PBXBuildFile; fileRef = {assets_ref} /* Assets.xcassets */; }};"
)
build_files.append(
    f"\t\t{ic_build} /* ImageCaptureCore.framework in Frameworks */ = {{isa = PBXBuildFile; fileRef = {ic_ref} /* ImageCaptureCore.framework */; }};"
)

file_refs = []
for name in SOURCES:
    file_refs.append(
        f'\t\t{src_refs[name]} /* {name} */ = {{isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = {name}; sourceTree = "<group>"; }};'
    )
file_refs += [
    f'\t\t{product} /* BugShot.app */ = {{isa = PBXFileReference; explicitFileType = wrapper.application; includeInIndex = 0; path = BugShot.app; sourceTree = BUILT_PRODUCTS_DIR; }};',
    f'\t\t{assets_ref} /* Assets.xcassets */ = {{isa = PBXFileReference; lastKnownFileType = folder.assetcatalog; path = Assets.xcassets; sourceTree = "<group>"; }};',
    f'\t\t{plist_ref} /* Info.plist */ = {{isa = PBXFileReference; lastKnownFileType = text.plist.xml; path = Info.plist; sourceTree = "<group>"; }};',
    f'\t\t{ent_ref} /* BugShot.entitlements */ = {{isa = PBXFileReference; lastKnownFileType = text.plist.entitlements; path = BugShot.entitlements; sourceTree = "<group>"; }};',
    f'\t\t{ic_ref} /* ImageCaptureCore.framework */ = {{isa = PBXFileReference; lastKnownFileType = wrapper.framework; name = ImageCaptureCore.framework; path = System/Library/Frameworks/ImageCaptureCore.framework; sourceTree = SDKROOT; }};',
]

src_children = "\n".join(f"\t\t\t\t{src_refs[n]} /* {n} */," for n in SOURCES)
src_build_list = "\n".join(f"\t\t\t\t{src_builds[n]} /* {n} in Sources */," for n in SOURCES)

pbx = f"""// !$*UTF8*$!
{{
	archiveVersion = 1;
	classes = {{
	}};
	objectVersion = 56;
	objects = {{

/* Begin PBXBuildFile section */
{chr(10).join(build_files)}
/* End PBXBuildFile section */

/* Begin PBXFileReference section */
{chr(10).join(file_refs)}
/* End PBXFileReference section */

/* Begin PBXFrameworksBuildPhase section */
		{frameworks_phase} /* Frameworks */ = {{
			isa = PBXFrameworksBuildPhase;
			buildActionMask = 2147483647;
			files = (
				{ic_build} /* ImageCaptureCore.framework in Frameworks */,
			);
			runOnlyForDeploymentPostprocessing = 0;
		}};
/* End PBXFrameworksBuildPhase section */

/* Begin PBXGroup section */
		{group_root} = {{
			isa = PBXGroup;
			children = (
				{group_src} /* BugShot */,
				{group_fw} /* Frameworks */,
				{group_products} /* Products */,
			);
			sourceTree = "<group>";
		}};
		{group_src} /* BugShot */ = {{
			isa = PBXGroup;
			children = (
{src_children}
				{assets_ref} /* Assets.xcassets */,
				{plist_ref} /* Info.plist */,
				{ent_ref} /* BugShot.entitlements */,
			);
			path = BugShot;
			sourceTree = "<group>";
		}};
		{group_products} /* Products */ = {{
			isa = PBXGroup;
			children = (
				{product} /* BugShot.app */,
			);
			name = Products;
			sourceTree = "<group>";
		}};
		{group_fw} /* Frameworks */ = {{
			isa = PBXGroup;
			children = (
				{ic_ref} /* ImageCaptureCore.framework */,
			);
			name = Frameworks;
			sourceTree = "<group>";
		}};
/* End PBXGroup section */

/* Begin PBXNativeTarget section */
		{target} /* BugShot */ = {{
			isa = PBXNativeTarget;
			buildConfigurationList = {conf_list_tgt} /* Build configuration list for PBXNativeTarget "BugShot" */;
			buildPhases = (
				{sources_phase} /* Sources */,
				{frameworks_phase} /* Frameworks */,
				{resources_phase} /* Resources */,
			);
			buildRules = (
			);
			dependencies = (
			);
			name = BugShot;
			productName = BugShot;
			productReference = {product} /* BugShot.app */;
			productType = "com.apple.product-type.application";
		}};
/* End PBXNativeTarget section */

/* Begin PBXProject section */
		{project} /* Project object */ = {{
			isa = PBXProject;
			attributes = {{
				BuildIndependentTargetsInParallel = 1;
				LastSwiftUpdateCheck = 2600;
				LastUpgradeCheck = 2600;
				TargetAttributes = {{
					{target} = {{
						CreatedOnToolsVersion = 26.0;
					}};
				}};
			}};
			buildConfigurationList = {conf_list_proj} /* Build configuration list for PBXProject "BugShot" */;
			compatibilityVersion = "Xcode 14.0";
			developmentRegion = "zh-Hans";
			hasScannedForEncodings = 0;
			knownRegions = (
				en,
				"zh-Hans",
				Base,
			);
			mainGroup = {group_root};
			productRefGroup = {group_products} /* Products */;
			projectDirPath = "";
			projectRoot = "";
			targets = (
				{target} /* BugShot */,
			);
		}};
/* End PBXProject section */

/* Begin PBXResourcesBuildPhase section */
		{resources_phase} /* Resources */ = {{
			isa = PBXResourcesBuildPhase;
			buildActionMask = 2147483647;
			files = (
				{assets_build} /* Assets.xcassets in Resources */,
			);
			runOnlyForDeploymentPostprocessing = 0;
		}};
/* End PBXResourcesBuildPhase section */

/* Begin PBXSourcesBuildPhase section */
		{sources_phase} /* Sources */ = {{
			isa = PBXSourcesBuildPhase;
			buildActionMask = 2147483647;
			files = (
{src_build_list}
			);
			runOnlyForDeploymentPostprocessing = 0;
		}};
/* End PBXSourcesBuildPhase section */

/* Begin XCBuildConfiguration section */
		{conf_proj_d} /* Debug */ = {{
			isa = XCBuildConfiguration;
			buildSettings = {{
				ALWAYS_SEARCH_USER_PATHS = NO;
				CLANG_ENABLE_MODULES = YES;
				CLANG_ENABLE_OBJC_ARC = YES;
				COPY_PHASE_STRIP = NO;
				DEBUG_INFORMATION_FORMAT = dwarf;
				ENABLE_TESTABILITY = YES;
				GCC_DYNAMIC_NO_PIC = NO;
				GCC_OPTIMIZATION_LEVEL = 0;
				MACOSX_DEPLOYMENT_TARGET = 14.0;
				ONLY_ACTIVE_ARCH = YES;
				SDKROOT = macosx;
				SWIFT_ACTIVE_COMPILATION_CONDITIONS = DEBUG;
				SWIFT_OPTIMIZATION_LEVEL = "-Onone";
				SWIFT_VERSION = 5.0;
			}};
			name = Debug;
		}};
		{conf_proj_r} /* Release */ = {{
			isa = XCBuildConfiguration;
			buildSettings = {{
				ALWAYS_SEARCH_USER_PATHS = NO;
				CLANG_ENABLE_MODULES = YES;
				CLANG_ENABLE_OBJC_ARC = YES;
				COPY_PHASE_STRIP = NO;
				DEBUG_INFORMATION_FORMAT = "dwarf-with-dsym";
				MACOSX_DEPLOYMENT_TARGET = 14.0;
				SDKROOT = macosx;
				SWIFT_COMPILATION_MODE = wholemodule;
				SWIFT_OPTIMIZATION_LEVEL = "-O";
				SWIFT_VERSION = 5.0;
			}};
			name = Release;
		}};
		{conf_tgt_d} /* Debug */ = {{
			isa = XCBuildConfiguration;
			buildSettings = {{
				ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;
				ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME = AccentColor;
				CODE_SIGN_ENTITLEMENTS = BugShot/BugShot.entitlements;
				CODE_SIGN_IDENTITY = "-";
				CODE_SIGN_STYLE = Automatic;
				COMBINE_HIDPI_IMAGES = YES;
				CURRENT_PROJECT_VERSION = 1;
				ENABLE_HARDENED_RUNTIME = NO;
				GENERATE_INFOPLIST_FILE = NO;
				INFOPLIST_FILE = BugShot/Info.plist;
				LD_RUNPATH_SEARCH_PATHS = (
					"$(inherited)",
					"@executable_path/../Frameworks",
				);
				MACOSX_DEPLOYMENT_TARGET = 14.0;
				MARKETING_VERSION = 1.0;
				PRODUCT_BUNDLE_IDENTIFIER = app.bugshot.mac;
				PRODUCT_NAME = BugShot;
				SWIFT_EMIT_LOC_STRINGS = NO;
				SWIFT_STRICT_CONCURRENCY = targeted;
				SWIFT_VERSION = 5.0;
			}};
			name = Debug;
		}};
		{conf_tgt_r} /* Release */ = {{
			isa = XCBuildConfiguration;
			buildSettings = {{
				ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;
				ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME = AccentColor;
				CODE_SIGN_ENTITLEMENTS = BugShot/BugShot.entitlements;
				CODE_SIGN_IDENTITY = "-";
				CODE_SIGN_STYLE = Automatic;
				COMBINE_HIDPI_IMAGES = YES;
				CURRENT_PROJECT_VERSION = 1;
				ENABLE_HARDENED_RUNTIME = NO;
				GENERATE_INFOPLIST_FILE = NO;
				INFOPLIST_FILE = BugShot/Info.plist;
				LD_RUNPATH_SEARCH_PATHS = (
					"$(inherited)",
					"@executable_path/../Frameworks",
				);
				MACOSX_DEPLOYMENT_TARGET = 14.0;
				MARKETING_VERSION = 1.0;
				PRODUCT_BUNDLE_IDENTIFIER = app.bugshot.mac;
				PRODUCT_NAME = BugShot;
				SWIFT_EMIT_LOC_STRINGS = NO;
				SWIFT_STRICT_CONCURRENCY = targeted;
				SWIFT_VERSION = 5.0;
			}};
			name = Release;
		}};
/* End XCBuildConfiguration section */

/* Begin XCConfigurationList section */
		{conf_list_proj} /* Build configuration list for PBXProject "BugShot" */ = {{
			isa = XCConfigurationList;
			buildConfigurations = (
				{conf_proj_d} /* Debug */,
				{conf_proj_r} /* Release */,
			);
			defaultConfigurationIsVisible = 0;
			defaultConfigurationName = Release;
		}};
		{conf_list_tgt} /* Build configuration list for PBXNativeTarget "BugShot" */ = {{
			isa = XCConfigurationList;
			buildConfigurations = (
				{conf_tgt_d} /* Debug */,
				{conf_tgt_r} /* Release */,
			);
			defaultConfigurationIsVisible = 0;
			defaultConfigurationName = Release;
		}};
/* End XCConfigurationList section */
	}};
	rootObject = {project} /* Project object */;
}}
"""

out = ROOT / "BugShot.xcodeproj" / "project.pbxproj"
out.parent.mkdir(parents=True, exist_ok=True)
out.write_text(pbx)
print(f"wrote {out}")
