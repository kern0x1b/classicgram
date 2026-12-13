set_project("itglegacy")
set_version("1.1.0")
set_policy("package.requires_lock", true)
set_policy("package.librarydeps.strict_compatibility", true)

local revenant = os.getenv("REVENANT_PATH") or ""
if revenant == "" or not os.isfile(path.join(revenant, "toolchain", "addon.lua")) then
    printf("REVENANT_PATH must name a revenant checkout, the directory that holds toolchain/addon.lua and xmakew; it is %s\n", revenant == "" and "unset" or revenant)
end
-- The pin of revenant is the commit xmake-requires.lock records for this repository; REVENANT_PATH is a checkout of it.
add_repositories("revenant https://github.com/kern0x1b/revenant.git main")
add_addons("revenant", {sourcedir = path.join(revenant, "toolchain")})
set_config("apple_minimum", "6.0")
includes("@addon/revenant/apple-ios")
on_config(function () import("@addon.revenant.binding", {anonymous = true}).check() end)

set_allowedplats("iphoneos")
set_allowedarchs("iphoneos|armv7", "iphoneos|arm64")
set_defaultplat("iphoneos")
set_defaultarchs("iphoneos|armv7")

local function revision(value)
    add_configs("revision", {description = "Raised whenever this package script changes, so the change rebuilds it.", default = value, type = "string", readonly = true})
end

package("ogg")
    set_homepage("https://github.com/xiph/ogg")
    set_description("libogg, the Ogg container format library, built by its own CMake project")
    set_license("BSD-3-Clause")
    revision("2")
    add_urls("https://github.com/xiph/ogg.git")
    add_versions("1.3.6+7.g06a5e02", "06a5e0262cdc28aa4ae6797627a783b5010440f0")
    add_deps("cmake", "ninja", {kind = "binary"})
    on_install("iphoneos", function (package)
        import("@addon.revenant.apple.cmake").install(package, {
            "-DBUILD_TESTING=OFF",
            "-DINSTALL_DOCS=OFF",
            "-DINSTALL_PKG_CONFIG_MODULE=ON",
            "-DINSTALL_CMAKE_PACKAGE_MODULE=ON",
        }, {prune = {"share"}, licenses = {"COPYING"}})
    end)
    on_test(function (package)
        assert(package:has_cfuncs("ogg_sync_init", {includes = "ogg/ogg.h"}))
    end)
package_end()

package("opus")
    set_homepage("https://opus-codec.org")
    set_description("libopus, the Opus audio codec, built by its own CMake project")
    set_license("BSD-3-Clause")
    revision("2")
    add_urls("https://github.com/xiph/opus.git")
    add_versions("1.6.1+68.g503d81b", "503d81b138d76621aae4b12786e90de48aa8db3a")
    add_deps("cmake", "ninja", {kind = "binary"})
    add_includedirs("include", "include/opus")
    on_install("iphoneos", function (package)
        import("@addon.revenant.apple.cmake").install(package, {
            "-DBUILD_TESTING=OFF",
            "-DOPUS_BUILD_SHARED_LIBRARY=OFF",
            "-DOPUS_BUILD_TESTING=OFF",
            "-DOPUS_BUILD_PROGRAMS=OFF",
            "-DOPUS_INSTALL_PKG_CONFIG_MODULE=ON",
            "-DOPUS_INSTALL_CMAKE_CONFIG_MODULE=ON",
        }, {prune = {"share"}, licenses = {"COPYING"}})
    end)
    on_test(function (package)
        assert(package:has_cfuncs("opus_encoder_create", {includes = "opus.h"}))
    end)
package_end()

package("opusfile")
    set_homepage("https://opus-codec.org")
    set_description("libopusfile, reading Ogg Opus files, built by its own CMake project without HTTP")
    set_license("BSD-3-Clause")
    revision("2")
    add_urls("https://github.com/xiph/opusfile.git")
    add_versions("0.12+59.g6dfd29e", "6dfd29e7adb87f2e193575fc3fa88cbf1a0b27df")
    add_deps("cmake", "ninja", {kind = "binary"})
    add_deps("ogg", "opus")
    add_includedirs("include", "include/opus")
    on_install("iphoneos", function (package)
        import("@addon.revenant.apple.cmake").install(package, {
            "-DBUILD_TESTING=OFF",
            "-DOP_DISABLE_HTTP=ON",
            "-DOP_DISABLE_EXAMPLES=ON",
            "-DOP_DISABLE_DOCS=ON",
        }, {prune = {"share", "lib/cmake", "lib/pkgconfig"}, licenses = {"COPYING"}})
    end)
    on_test(function (package)
        assert(package:has_cfuncs("op_open_memory", {includes = "opusfile.h"}))
    end)
package_end()

package("webp")
    set_homepage("https://developers.google.com/speed/webp")
    set_description("libwebp's decoding and encoding libraries, built by its own CMake project without its tools")
    set_license("BSD-3-Clause")
    revision("2")
    add_urls("https://chromium.googlesource.com/webm/libwebp.git")
    add_versions("1.6.0+258.g6ff2f43", "6ff2f43acb05d4c78b3eebe4956e4afd22f14452")
    add_deps("cmake", "ninja", {kind = "binary"})
    add_links("webpdemux", "webpdecoder", "webp", "sharpyuv")
    on_install("iphoneos", function (package)
        local configs = {"-DWEBP_LINK_STATIC=ON"}
        for _, tool in ipairs({"ANIM_UTILS", "CWEBP", "DWEBP", "GIF2WEBP", "IMG2WEBP", "VWEBP", "WEBPINFO", "LIBWEBPMUX", "WEBPMUX", "EXTRAS", "FUZZTEST"}) do
            table.insert(configs, "-DWEBP_BUILD_" .. tool .. "=OFF")
        end
        import("@addon.revenant.apple.cmake").install(package, configs, {prune = {"share", "lib/cmake", "lib/pkgconfig"}, licenses = {"COPYING"}})
    end)
    on_test(function (package)
        assert(package:has_cfuncs("WebPDecodeRGBA", {includes = "webp/decode.h"}))
    end)
package_end()

package("libvpx")
    set_homepage("https://chromium.googlesource.com/webm/libvpx")
    set_description("libvpx through its own configure: VP8 both ways for calls, and the VP9 decoder video stickers need")
    set_license("BSD-3-Clause")
    revision("6")
    add_urls("https://github.com/webmproject/libvpx.git")
    add_versions("1.17.0+60.gfcc9ba8", "fcc9ba864d5540a94c6dceb859c35d42dfddf50b")
    add_deps("revenant@apple-compat", {alias = "apple-compat"})
    add_links("vpx")
    local targets = {armv7 = "armv7-darwin-gcc", arm64 = "arm64-darwin-gcc"}
    on_install("iphoneos", function (package)
        local target = targets[package:arch()]
        if not target then
            raise("libvpx has no configure target for %s", package:arch())
        end
        local envs = import("@addon.revenant.apple.envs").build(package, import("package.tools.autoconf").buildenvs(package))
        local toolchain = package:toolchains()[1]
        toolchain:load()
        local extra = table.join({"-miphoneos-version-min=" .. toolchain:config("deployment")},
            import("@addon.revenant.apple.compat").force_includes(package:dep("apple-compat"), {"clock_gettime"}))
        os.tryrm("build_revenant")
        os.mkdir("build_revenant")
        os.cd("build_revenant")
        os.vrunv("../configure", {"--target=" .. target, "--extra-cflags=" .. table.concat(extra, " "),
            "--enable-neon", "--enable-static", "--disable-shared",
            "--disable-examples", "--disable-tools", "--disable-docs", "--disable-unit-tests",
            "--enable-vp8", "--enable-vp9-decoder", "--disable-vp9-encoder", "--enable-realtime-only", "--disable-runtime-cpu-detect"}, {envs = envs})
        os.vrunv("make", {"-j" .. os.cpuinfo("ncpu"), "libvpx.a"}, {envs = envs})
        os.cp("libvpx.a", package:installdir("lib") .. "/")
        os.cp("vpx_version.h", package:installdir("include/vpx") .. "/")
        os.cd("..")
        os.cp("vpx/*.h", package:installdir("include/vpx") .. "/")
        import("@addon.revenant.apple.install").finish(package, {licenses = {"LICENSE", "PATENTS"}})
    end)
    on_test(function (package)
        assert(package:has_cfuncs("vpx_codec_version", {includes = "vpx/vpx_codec.h"}))
    end)
package_end()

package("libopusenc")
    set_homepage("https://opus-codec.org")
    set_description("libopusenc, writing Ogg Opus files, built by its own autotools project")
    set_license("BSD-3-Clause")
    revision("4")
    add_urls("https://github.com/xiph/libopusenc.git")
    add_versions("0.3+14.g3c65f44", "3c65f440baff6220872ec11b0cbde37ef7a48f78")
    add_deps("autoconf", "automake", "libtool 2.5.4", "pkgconf", {kind = "binary"})
    add_deps("opus")
    add_includedirs("include", "include/opus")
    on_install("iphoneos", function (package)
        local autoconf = import("package.tools.autoconf")
        local envs = import("@addon.revenant.apple.envs").build(package, autoconf.buildenvs(package))
        envs.PKG_CONFIG = path.join(package:dep("pkgconf"):installdir("bin"), "pkgconf")
        autoconf.install(package, {"--enable-static", "--disable-shared", "--disable-examples", "--disable-doc"}, {envs = envs})
        import("@addon.revenant.apple.install").finish(package, {prune = {"lib/*.la", "lib/pkgconfig", "share"}, licenses = {"COPYING"}})
    end)
    on_test(function (package)
        assert(package:has_cfuncs("ope_comments_create", {includes = "opusenc.h"}))
    end)
package_end()

package("libwebm")
    set_homepage("https://github.com/webmproject/libwebm")
    set_description("libwebm's webm_parser, the callback parser that surfaces BlockAdditions, where a WebM video carries its VP9 alpha channel")
    set_license("BSD-3-Clause")
    revision("1")
    add_urls("https://github.com/webmproject/libwebm.git")
    add_versions("1.0.0.32+7.g6184f44", "6184f4484a826724b5293837134ab9492261b941")
    add_deps("revenant@libcxx", {alias = "libcxx"})
    add_links("webm")
    on_install("iphoneos", function (package)
        import("@addon.revenant.apple.sources").static(package, {
            name = "webm",
            files = {"webm_parser/src/*.cc"},
            includedirs = {".", "webm_parser", "webm_parser/include"},
            flags = {"-Os"},
            cxxflags = {"-std=c++17"},
            deps = {"libcxx"},
            licenses = {"LICENSE.TXT", "PATENTS.TXT"}
        })
        os.cp("webm_parser/include/webm", package:installdir("include") .. "/")
    end)
package_end()

package("libyuv")
    set_homepage("https://chromium.googlesource.com/libyuv/libyuv")
    set_description("libyuv, Chromium's colour conversion and scaling library, with the NEON rows for the architecture being built; on arm64 the dot-product kernels get their own archive and flags, as upstream's CMake builds them, and are chosen at run time")
    set_license("BSD-3-Clause")
    revision("2")
    add_urls("https://chromium.googlesource.com/libyuv/libyuv.git")
    add_versions("1971+2dd4257", "2dd4257364d39c38d79465c4ddc4b93137fe729b")
    add_deps("revenant@libcxx", {alias = "libcxx"})
    on_load(function (package)
        package:add("links", "yuv")
        if package:arch() == "arm64" then
            package:add("links", "yuv_neon64")
        end
    end)
    on_install("iphoneos", function (package)
        local arch = package:arch()
        if arch ~= "armv7" and arch ~= "arm64" then
            raise("libyuv has no NEON rows for %s", arch)
        end
        local defines = {"LIBYUV_DISABLE_SVE", "LIBYUV_DISABLE_SME"}
        local sources = import("@addon.revenant.apple.sources")
        local common = {
            name = "yuv",
            files = {"source/*.cc|*_gcc.cc|*_win.cc|*_msa.cc|*_lsx.cc|*_lasx.cc|*_rvv.cc|*_sve.cc|*_sme.cc|*_neon.cc|*_neon64.cc|mjpeg_*.cc|convert_jpeg.cc"},
            includedirs = {"include"},
            defines = defines,
            flags = {"-O2"},
            cxxflags = {"-std=c++17"},
            deps = {"libcxx"},
            headers = {"include/**.h"},
            licenses = {"LICENSE", "PATENTS"}
        }
        if arch == "armv7" then
            table.insert(common.files, "source/*_neon.cc")
            table.insert(common.defines, "LIBYUV_NEON")
            table.insert(common.flags, "-mfpu=neon")
            sources.static(package, common)
        else
            sources.static(package, common)
            sources.static(package, {
                name = "yuv_neon64",
                files = {"source/*_neon64.cc"},
                includedirs = {"include"},
                defines = defines,
                flags = {"-O2", "-march=armv8.2-a+dotprod+i8mm"},
                cxxflags = {"-std=c++17"},
                deps = {"libcxx"}
            })
        end
        os.mv(path.join(package:installdir("include"), "include", "*"), package:installdir("include") .. "/")
        os.rm(path.join(package:installdir("include"), "include"))
    end)
    on_test(function (package)
        assert(package:check_cxxsnippets({test = "void test() { auto convert = &libyuv::I420AlphaToARGB; (void)convert; }"}, {includes = "libyuv.h"}))
    end)
package_end()

package("tdlib")
    set_homepage("https://github.com/tdlib/td")
    set_description("TDLib's libtdjson, fetched vanilla from upstream with this port's backgrounded VoIP socket hook as a patch, built by its own CMake project at the port's real minimum, with the emulated thread-local storage the toolchain provides below iOS 9")
    set_license("BSL-1.0")
    revision("6")
    add_urls("https://github.com/tdlib/td.git")
    add_versions("1.8.71", "b04fce43724cbbe58646f8a1966bb8fc9c3c2a6d")
    add_patches("1.8.71", path.join(os.scriptdir(), "patches", "tdlib", "voip-primary-socket-callback.patch"), "95a9228262968a9861ebf5b95449497f4f22e7c2ea24fc903bd3b07464223440")
    add_patches("1.8.71", path.join(os.scriptdir(), "patches", "tdlib", "get-dialogs-not-found.patch"), "6a7a33a75b123f3988bca247b8d2deb637cd17710767aefd662363b4ef91a5fe")
    add_configs("shared", {description = "libtdjson is always the dylib the application bundles.", default = true, type = "boolean", readonly = true})
    add_deps("cmake", "ninja", "gperf", {kind = "binary"})
    add_deps("revenant@openssl", {alias = "openssl"})
    add_deps("revenant@libcxx", {alias = "libcxx"})
    add_deps("revenant@apple-compat", {alias = "apple-compat"})
    add_links("tdjson")
    on_install("iphoneos", function (package)
        local cmake = import("@addon.revenant.apple.cmake")
        local root = os.curdir()
        if not os.isdir("native-build") then
            os.mkdir("native-build")
            os.vrunv("cmake", {"-DTD_GENERATE_SOURCE_FILES=ON", root}, {curdir = path.join(root, "native-build")})
            os.vrunv("cmake", {"--build", ".", "--target", "prepare_cross_compiling"}, {curdir = path.join(root, "native-build")})
        end
        local shims = import("@addon.revenant.apple.compat").force_includes(package:dep("apple-compat"), {"clock_gettime", "fdopendir"})
        local opt = {cflags = table.copy(shims), cxxflags = table.copy(shims), deps = {"libcxx", "apple-compat"}, targets = {"tdjson"}, install = false}
        local openssl = package:dep("openssl")
        local builddir = cmake.install(package, {
            "-DBUILD_SHARED_LIBS=ON",
            "-DTD_ENABLE_LTO=OFF",
            "-DCMAKE_BUILD_TYPE=RelWithDebInfo",
            "-DCMAKE_C_FLAGS_RELWITHDEBINFO=-Os -g -DNDEBUG",
            "-DCMAKE_CXX_FLAGS_RELWITHDEBINFO=-Os -g -DNDEBUG",
            "-DOPENSSL_INCLUDE_DIR=" .. openssl:installdir("include"),
            "-DOPENSSL_CRYPTO_LIBRARY=" .. path.join(openssl:installdir("lib"), "libcrypto.a"),
            "-DOPENSSL_SSL_LIBRARY=" .. path.join(openssl:installdir("lib"), "libssl.a"),
        }, opt)
        local built
        for _, file in ipairs(table.join(os.files(path.join(builddir, "libtdjson*.dylib")), os.files(path.join(builddir, "**", "libtdjson*.dylib")))) do
            if not os.islink(file) then
                built = file
            end
        end
        assert(built, "the build produced no libtdjson dylib")
        local dylib = path.join(package:installdir("lib"), "libtdjson.dylib")
        os.cp(built, dylib)
        os.vrunv("xcrun", {"install_name_tool", "-id", "@rpath/libtdjson.dylib", dylib})
        os.cp("td/telegram/*.h", package:installdir("include/td/telegram") .. "/")
        os.cp("td/generate/scheme/td_api.tl", package:installdir("res") .. "/")
        import("@addon.revenant.apple.install").finish(package, {licenses = {"LICENSE_1_0.txt"}})
    end)
package_end()

package("tgcalls")
    set_homepage("https://github.com/TelegramMessenger/tgcalls")
    set_description("tgcalls, the engine behind Telegram's one-to-one calls, at the commit Telegram-iOS pins, on the WebRTC of Telegram Desktop's tg_owt, compiled from its own source list into one archive")
    set_license("LGPL-3.0")
    revision("3")
    add_urls("https://github.com/TelegramMessenger/tgcalls.git")
    add_versions("2026.6.15+e306932", "e3069322a3d1e16ecb11a5e302242e59ddd7f09e")
    add_patches("2026.6.15+e306932", path.join(os.scriptdir(), "patches", "tgcalls", "audio-session-on-ios-6.patch"), "f457021a627703851a451efd33e3991abcaa3a7ee3a786860aec1033cd059a8b")
    add_deps("opus", "libvpx")
    add_deps("revenant@openssl", {alias = "openssl"})
    add_deps("revenant@libcxx", {alias = "libcxx"})
    add_links("tgcalls")
    add_includedirs("include", "include/tgcalls", "include/webrtc", "include/webrtc/third_party/abseil-cpp", "include/webrtc/third_party/libyuv/include", "include/webrtc/sdk/objc", "include/webrtc/sdk/objc/base")
    add_frameworks("AVFoundation", "AudioToolbox", "CoreAudio", "UIKit", "Security", "SystemConfiguration", "CFNetwork")
    add_syslinks("z")
    local defines = {"WEBRTC_POSIX", "WEBRTC_MAC", "WEBRTC_IOS", "WEBRTC_ENABLE_PROTOBUF=0", "WEBRTC_APM_DEBUG_DUMP=0", "WEBRTC_LIBRARY_IMPL",
        "WEBRTC_NON_STATIC_TRACE_EVENT_HANDLERS=1", "RTC_DISABLE_TRACE_EVENTS", "BWE_TEST_LOGGING_COMPILE_TIME_ENABLE=0", "HAVE_SCTP", "ABSL_ALLOCATOR_NOTHROW=1",
        "WEBRTC_USE_BUILTIN_ISAC_FLOAT", "WEBRTC_INCLUDE_INTERNAL_AUDIO_DEVICE", "WEBRTC_HAVE_DCSCTP", "WEBRTC_HAVE_SCTP", "NO_MAIN_THREAD_WRAPPING",
        "HAVE_WEBRTC_VIDEO", "PFFFT_SIMD_DISABLE", "WEBRTC_DUMMY_AUDIO_BUILD", "WEBRTC_OPUS_VARIABLE_COMPLEXITY=0", "WEBRTC_OPUS_SUPPORT_120MS_PTIME=1", "WEBRTC_HAS_NEON"}
    local arch_defines = {armv7 = {"WEBRTC_ARCH_ARM", "WEBRTC_ARCH_ARM_V7", "LIBYUV_NEON"}, arm64 = {"WEBRTC_ARCH_ARM64"}}
    on_load(function (package)
        package:add("defines", table.unpack(table.join(defines, arch_defines[package:arch()] or {})))
    end)
    on_install("iphoneos", function (package)
        local arch = package:arch()
        if not arch_defines[arch] then
            raise("tgcalls has no WebRTC configuration for %s", arch)
        end
        os.tryrm("tg_owt")
        os.tryrm("gen")
        os.mkdir("gen/experiments")
        os.mkdir("gen/crc32c")
        os.vrunv("git", {"clone", "--no-checkout", "--filter=blob:none", "https://github.com/desktop-app/tg_owt.git", "tg_owt"})
        os.vrunv("git", {"-C", "tg_owt", "checkout", "19d51d3c19632a63fdbe17c62f10332d978cb940"})
        os.vrunv("git", {"-C", "tg_owt", "submodule", "update", "--init", "--depth", "1"})
        local trials = io.readfile("tg_owt/src/experiments/field_trials.py"):match("ACTIVE_FIELD_TRIALS: FrozenSet(.-)REGISTERED_FIELD_TRIALS: FrozenSet")
        local _, declared = trials:gsub("FieldTrial%(", "")
        local keys, matched = {}, 0
        for key in trials:gmatch("FieldTrial%(%s*'([^']*)'") do
            matched = matched + 1
            keys[#keys + 1] = key
        end
        if matched ~= declared then
            raise("tg_owt field_trials.py declares %d field trials but %d keys parsed", declared, matched)
        end
        table.sort(keys)
        local lines = {"// This file was automatically generated. Do not edit.", "", "#ifndef GEN_REGISTERED_FIELD_TRIALS_H_",
            "#define GEN_REGISTERED_FIELD_TRIALS_H_", "", '#include "absl/strings/string_view.h"', "", "namespace webrtc {", "",
            "inline constexpr absl::string_view kRegisteredFieldTrials[] = {"}
        for index, key in ipairs(keys) do
            if keys[index - 1] ~= key then
                lines[#lines + 1] = '    "' .. key .. '",'
            end
        end
        lines = table.join(lines, {"};", "", "}  // namespace webrtc", "", "#endif  // GEN_REGISTERED_FIELD_TRIALS_H_", ""})
        io.writefile("gen/experiments/registered_field_trials.h", table.concat(lines, "\n"))
        io.writefile("gen/crc32c/crc32c_config.h", table.concat({"#ifndef CRC32C_CRC32C_CONFIG_H_", "#define CRC32C_CRC32C_CONFIG_H_",
            "#define BYTE_ORDER_BIG_ENDIAN 0", "#define HAVE_BUILTIN_PREFETCH 1", "#define HAVE_MM_PREFETCH 0", "#define HAVE_SSE42 0",
            "#define HAVE_ARM64_CRC32C 0", "#define HAVE_STRONG_GETAUXVAL 0", "#define HAVE_WEAK_GETAUXVAL 0",
            "#define CRC32C_TESTS_BUILT_WITH_GLOG 0", "#endif", ""}, "\n"))
        local tests = "*_unittest*|*_test.*|*_tests.*|*test_*|*mock*|*fuzz*|*benchmark*|*_perftest*|*integrationtest*|*loopback*"
        local files = {}
        for _, pattern in ipairs({
            "api/*.cc|wrapping_async_dns_resolver.cc", "api/adaptation/*.cc", "api/audio/*.cc|echo_detector_creator.cc", "api/audio_codecs/*.cc",
            "api/audio_codecs/L16/*.cc", "api/audio_codecs/g711/*.cc", "api/audio_codecs/g722/*.cc", "api/audio_codecs/ilbc/*.cc",
            "api/audio_codecs/opus/*.cc", "api/call/*.cc", "api/crypto/*.cc", "api/environment/*.cc", "api/neteq/*.cc", "api/numerics/*.cc",
            "api/rtc_event_log/*.cc", "api/task_queue/default_task_queue_factory_stdlib.cc", "api/task_queue/pending_task_safety_flag.cc",
            "api/task_queue/task_queue_base.cc", "api/transport/*.cc", "api/transport/rtp/*.cc", "api/units/*.cc", "api/video/*.cc",
            "api/video_codecs/*.cc|spatial_layer.cc", "audio/*.cc", "audio/utility/*.cc", "audio/voip/audio_egress.cc", "call/*.cc",
            "call/adaptation/*.cc", "common_audio/*.c", "common_audio/*.cc|fir_filter_avx2.cc|fir_filter_sse.cc",
            "common_audio/resampler/*.cc|sinc_resampler_avx2.cc|sinc_resampler_sse.cc",
            "common_audio/signal_processing/*.c|complex_bit_reverse_mips.c|complex_fft_mips.c|cross_correlation_mips.c|downsample_fast_mips.c|filter_ar_fast_q12_mips.c|min_max_operations_mips.c|resample_by_2_mips.c|vector_scaling_operations_mips.c",
            "common_audio/signal_processing/*.cc", "common_audio/third_party/ooura/fft_size_128/ooura_fft.cc",
            "common_audio/third_party/ooura/fft_size_128/ooura_fft_neon.cc", "common_audio/third_party/ooura/fft_size_256/*.cc",
            "common_audio/third_party/spl_sqrt_floor/spl_sqrt_floor.c", "common_audio/vad/*.c", "common_audio/vad/*.cc", "common_video/*.cc",
            "common_video/generic_frame_descriptor/*.cc", "common_video/h264/*.cc", "common_video/h265/*.cc", "common_video/libyuv/*.cc",
            "logging/rtc_event_log/ice_logger.cc", "logging/rtc_event_log/rtc_stream_config.cc",
            "logging/rtc_event_log/encoder/*.cc|rtc_event_log_encoder_legacy.cc|rtc_event_log_encoder_new_format.cc",
            "logging/rtc_event_log/events/*.cc|rtc_event_frame_decoded.cc",
            "media/base/*.cc|fake_frame_source.cc|fake_media_engine.cc|fake_rtp.cc|fake_video_renderer.cc",
            "media/engine/*.cc|fake_video_codec_factory.cc|fake_webrtc_call.cc|fake_webrtc_video_engine.cc", "media/sctp/*.cc",
            "modules/async_audio_processing/*.cc", "modules/audio_coding/acm2/*.cc",
            "modules/audio_coding/audio_network_adaptor/*.cc|frame_length_controller_v2.cc", "modules/audio_coding/codecs/*.cc",
            "modules/audio_coding/codecs/cng/*.cc", "modules/audio_coding/codecs/g711/*.c", "modules/audio_coding/codecs/g711/*.cc",
            "modules/audio_coding/codecs/g722/*.c", "modules/audio_coding/codecs/g722/*.cc", "modules/audio_coding/codecs/ilbc/*.c",
            "modules/audio_coding/codecs/ilbc/*.cc", "modules/audio_coding/codecs/isac/main/source/*.c", "modules/audio_coding/codecs/opus/*.cc",
            "modules/audio_coding/codecs/pcm16b/*.c", "modules/audio_coding/codecs/pcm16b/*.cc", "modules/audio_coding/codecs/red/*.cc",
            "modules/audio_coding/neteq/*.cc", "modules/audio_device/*.cc", "modules/audio_device/dummy/*.cc|file_audio_device_factory.cc",
            "modules/audio_mixer/*.cc", "modules/audio_processing/*.cc",
            "modules/audio_processing/aec3/*.cc|adaptive_fir_filter_avx2.cc|adaptive_fir_filter_erl_avx2.cc|fft_data_avx2.cc|matched_filter_avx2.cc|vector_math_avx2.cc",
            "modules/audio_processing/aec_dump/null_aec_dump_factory.cc", "modules/audio_processing/aecm/*.cc|aecm_core_mips.cc",
            "modules/audio_processing/agc/*.cc", "modules/audio_processing/agc/legacy/*.cc", "modules/audio_processing/agc2/*.cc",
            "modules/audio_processing/agc2/rnn_vad/*.cc|rnn_vad_tool.cc|vector_math_avx2.cc",
            "modules/audio_processing/capture_levels_adjuster/*.cc", "modules/audio_processing/echo_detector/*.cc",
            "modules/audio_processing/include/*.cc", "modules/audio_processing/logging/*.cc", "modules/audio_processing/ns/*.cc",
            "modules/audio_processing/transient/*.cc|click_annotate.cc", "modules/audio_processing/utility/*.cc",
            "modules/audio_processing/vad/*.cc", "modules/congestion_controller/*.cc", "modules/congestion_controller/goog_cc/*.cc",
            "modules/congestion_controller/pcc/*.cc", "modules/congestion_controller/rtp/*.cc", "modules/pacing/*.cc",
            "modules/remote_bitrate_estimator/*.cc", "modules/rtp_rtcp/include/*.cc",
            "modules/rtp_rtcp/source/*.cc|rtcp_transceiver.cc|rtcp_transceiver_config.cc|rtcp_transceiver_impl.cc",
            "modules/rtp_rtcp/source/deprecated/*.cc", "modules/rtp_rtcp/source/rtcp_packet/*.cc", "modules/third_party/fft/*.c",
            "modules/third_party/g711/*.c", "modules/third_party/g722/*.c", "modules/third_party/portaudio/*.c",
            "modules/video_capture/*.cc|video_capture_factory_null.cc", "modules/video_coding/*.cc|video_coding_impl.cc|video_receiver.cc",
            "modules/video_coding/codecs/av1/av1_svc_config.cc", "modules/video_coding/codecs/h264/h264.cc",
            "modules/video_coding/codecs/interface/*.cc", "modules/video_coding/codecs/multiplex/*.cc", "modules/video_coding/codecs/vp8/*.cc",
            "modules/video_coding/codecs/vp9/*.cc", "modules/video_coding/deprecated/*.cc", "modules/video_coding/include/*.cc",
            "modules/video_coding/svc/*.cc", "modules/video_coding/timing/*.cc", "modules/video_coding/utility/*.cc", "net/dcsctp/packet/*.cc",
            "net/dcsctp/packet/chunk/*.cc", "net/dcsctp/packet/error_cause/*.cc", "net/dcsctp/packet/parameter/*.cc", "net/dcsctp/public/*.cc",
            "net/dcsctp/rx/*.cc|reassembly_streams.cc", "net/dcsctp/socket/*.cc", "net/dcsctp/timer/*.cc", "net/dcsctp/tx/*.cc", "p2p/base/*.cc",
            "p2p/client/*.cc", "p2p/stunprober/*.cc", "pc/*.cc|peer_connection_wrapper.cc",
            "rtc_base/*.cc|boringssl_certificate.cc|boringssl_identity.cc|cpu_time.cc|fake_clock.cc|fake_ssl_identity.cc|firewall_socket_server.cc|ifaddrs_android.cc|log_sinks.cc|memory_stream.cc|memory_usage.cc|nat_server.cc|nat_socket_factory.cc|nat_types.cc|network_monitor_factory.cc|proxy_server.cc|server_socket_adapters.cc|socket_stream.cc|task_queue_gcd.cc|task_queue_libevent.cc|task_queue_win.cc|virtual_socket_server.cc|win32.cc",
            "rtc_base/containers/*.cc", "rtc_base/deprecated/*.cc", "rtc_base/experiments/*.cc", "rtc_base/internal/*.cc", "rtc_base/memory/*.cc",
            "rtc_base/network/*.cc", "rtc_base/numerics/*.cc", "rtc_base/strings/*.cc|json.cc", "rtc_base/synchronization/*.cc",
            "rtc_base/system/file_wrapper.cc", "rtc_base/system/*.mm", "rtc_base/task_utils/*.cc", "rtc_base/third_party/base64/*.cc",
            "rtc_base/third_party/sigslot/*.cc", "sdk/*.cc", "sdk/objc/base/RTCLogging.mm", "sdk/objc/native/src/audio/helpers.mm", "stats/*.cc",
            "system_wrappers/source/*.cc|cpu_features_android.cc|cpu_features_linux.cc", "third_party/abseil-cpp/absl/base/internal/raw_logging.cc",
            "third_party/abseil-cpp/absl/base/internal/throw_delegate.cc", "third_party/abseil-cpp/absl/numeric/*.cc",
            "third_party/abseil-cpp/absl/strings/*.cc|cord_analysis.cc|cord_buffer.cc",
            "third_party/abseil-cpp/absl/strings/internal/charconv_bigint.cc", "third_party/abseil-cpp/absl/strings/internal/charconv_parse.cc",
            "third_party/abseil-cpp/absl/strings/internal/escaping.cc", "third_party/abseil-cpp/absl/strings/internal/memutil.cc",
            "third_party/abseil-cpp/absl/strings/internal/ostringstream.cc", "third_party/abseil-cpp/absl/strings/internal/pow10_helper.cc",
            "third_party/abseil-cpp/absl/strings/internal/utf8.cc", "third_party/abseil-cpp/absl/strings/internal/str_format/*.cc",
            "third_party/abseil-cpp/absl/types/*.cc|bad_any_cast.cc", "third_party/crc32c/src/src/crc32c.cc",
            "third_party/crc32c/src/src/crc32c_portable.cc", "third_party/libsrtp/crypto/cipher/aes_gcm_ossl.c",
            "third_party/libsrtp/crypto/cipher/aes_icm_ossl.c", "third_party/libsrtp/crypto/cipher/cipher.c",
            "third_party/libsrtp/crypto/cipher/cipher_test_cases.c", "third_party/libsrtp/crypto/cipher/null_cipher.c",
            "third_party/libsrtp/crypto/hash/auth.c", "third_party/libsrtp/crypto/hash/auth_test_cases.c",
            "third_party/libsrtp/crypto/hash/hmac_ossl.c", "third_party/libsrtp/crypto/hash/null_auth.c", "third_party/libsrtp/crypto/kernel/*.c",
            "third_party/libsrtp/crypto/math/*.c", "third_party/libsrtp/crypto/replay/*.c", "third_party/libsrtp/srtp/*.c",
            "third_party/libyuv/source/*.cc|*_gcc.cc|*_msa.cc|*_win.cc|*_lsx.cc|*_lasx.cc|*_rvv.cc|*_neon.cc|*_neon64.cc|scale_rgb.cc",
            "third_party/pffft/src/*.c", "third_party/rnnoise/src/*.cc", "video/*.cc|video_analyzer.cc", "video/adaptation/*.cc",
            "video/config/*.cc", "video/render/*.cc",
            arch == "arm64" and "third_party/libyuv/source/*_neon64.cc" or "third_party/libyuv/source/*_neon.cc"}) do
            table.insert(files, "tg_owt/src/" .. pattern .. (pattern:find("*", 1, true) and "|" .. tests or ""))
        end
        for _, pattern in ipairs({"tgcalls/*.cpp", "tgcalls/platform/darwin/iOS/*.mm", "tgcalls/third-party/*.cpp", "tgcalls/utils/*.cpp", "tgcalls/v2/*.cpp"}) do
            table.insert(files, pattern)
        end
        local webrtc = "tg_owt/src"
        local cxx = {"-std=c++20", "-Wno-deprecated-declarations", "-Wno-deprecated-volatile", "-Wno-deprecated-anon-enum-enum-conversion"}
        import("@addon.revenant.apple.sources").static(package, {
            name = "tgcalls",
            files = files,
            includedirs = {".", "tgcalls", "tgcalls/platform/darwin/iOS", "gen", webrtc, webrtc .. "/third_party/abseil-cpp",
                webrtc .. "/third_party/libyuv/include", webrtc .. "/third_party/libsrtp/include", webrtc .. "/third_party/libsrtp/crypto/include",
                webrtc .. "/third_party/libsrtp_config", webrtc .. "/third_party/crc32c/src/include", webrtc .. "/sdk/objc", webrtc .. "/sdk/objc/base",
                path.join(package:dep("opus"):installdir("include"), "opus")},
            defines = table.join(defines, arch_defines[arch], {"NDEBUG", "HAVE_CONFIG_H", "HAVE_NETINET_IN_H", "_USE_MATH_DEFINES"}),
            flags = table.join({"-Os"}, arch == "armv7" and {"-mfpu=neon"} or {}),
            cxxflags = cxx,
            mxxflags = table.join(cxx, {"-fobjc-arc"}),
            mflags = {"-fobjc-arc"},
            deps = {"opus", "libvpx", "openssl", "libcxx"},
            licenses = {"LICENSE"}
        })
        for _, header in ipairs(table.join(os.files(path.join(webrtc, "**.h")), os.files(path.join(webrtc, "**.inc")))) do
            local destination = path.join(package:installdir("include", "webrtc"), path.relative(header, webrtc))
            os.mkdir(path.directory(destination))
            os.cp(header, destination)
        end
        for _, header in ipairs(os.files("tgcalls/**.h")) do
            local destination = path.join(package:installdir("include"), header)
            os.mkdir(path.directory(destination))
            os.cp(header, destination)
        end
        os.cp("gen/experiments", package:installdir("include", "experiments"))
        os.cp("tg_owt/LICENSE", path.join(package:installdir("licenses"), "WebRTC-LICENSE"))
    end)
package_end()

package("qrcodegen")
    set_homepage("https://github.com/nayuki/QR-Code-generator")
    set_description("Project Nayuki's QR Code generator, its C library, compiled by its own Makefile and archived")
    set_license("MIT")
    revision("1")
    add_urls("https://github.com/nayuki/QR-Code-generator.git")
    add_versions("1.8.0+31.g3c6d0b3", "3c6d0b3cefb4e049dc337e82237c9644399716a8")
    on_install(function (package)
        local root = os.curdir()
        os.cd("c")
        import("package.tools.make").build(package, {"qrcodegen.o"})
        os.vrunv("ar", {"rcs", "libqrcodegen.a", "qrcodegen.o"})
        os.cp("libqrcodegen.a", package:installdir("lib"))
        os.cp("qrcodegen.h", package:installdir("include"))
        local readme = io.readfile(path.join(root, "Readme.markdown"))
        io.writefile(path.join(package:installdir("licenses"), "LICENSE"), readme:sub(readme:find("License\n-------", 1, true)))
    end)
    on_test(function (package)
        assert(package:has_cfuncs("qrcodegen_encodeText", {includes = "qrcodegen.h"}))
    end)
package_end()

local dependencies = {
    {"ogg", "1.3.6+7.g06a5e02"},
    {"opus", "1.6.1+68.g503d81b"},
    {"opusfile", "0.12+59.g6dfd29e"},
    {"libopusenc", "0.3+14.g3c65f44"},
    {"webp", "1.6.0+258.g6ff2f43"},
    {"libvpx", "1.17.0+60.gfcc9ba8"},
    {"libwebm", "1.0.0.32+7.g6184f44"},
    {"libyuv", "1971+2dd4257"},
    {"tdlib", "1.8.71"},
    {"qrcodegen", "1.8.0+31.g3c6d0b3"},
    -- revenant's version is the one its pinned recipes list (xmake-requires.lock); "" leaves it out of the require string.
    -- No configs here: a configs table in add_requires is part of the lock key (revenant@libcxx#5a7b3a05), which the
    -- lock does not hold. libcxx's packaged=true comes from add_requireconfs below, which also reaches the top level.
    {"openssl", "", "revenant@"},
    {"libcxx", "", "revenant@"},
}

add_requires("tgcalls 2026.6.15+e306932", {alias = "tgcalls"})
-- The Backports come from the package, which carries every architecture of a universal app; the libraries named are
-- the ones the app links, and the package brings what they use. The configs sit in add_requires, as revenant's
-- out-of-tree guide has them: an add_requireconfs("backports") would replace the one the apple-ios include sets the SDK with.
add_requires("revenant@backports", {alias = "backports", configs = {libraries = "AVFoundationBackports,GraphicsBackports,FoundationBackports"}})

local packages = {}
for _, dependency in ipairs(dependencies) do
    local name = (dependency[3] or "") .. dependency[1]
    local requirement = dependency[2] == "" and name or (name .. " " .. dependency[2])
    add_requires(requirement, {alias = dependency[1], configs = dependency[4]})
    table.insert(packages, dependency[1])
end
add_requireconfs("**.libcxx", {configs = {packaged = true}})
add_requireconfs("libcxx", {configs = {packaged = true}})

local function source_include_dirs()
    local skipped = {"src/Resources/images", "src/Resources/AppIcon", "src/Resources/Localization", "src/CallsEngine"}
    local dirs = {}
    for _, dir in ipairs(os.dirs(path.join(os.scriptdir(), "src", "**"))) do
        local relative = path.relative(dir, os.scriptdir())
        local keep = relative ~= "src/Resources"
        for _, prefix in ipairs(skipped) do
            if relative == prefix or relative:startswith(prefix .. "/") then
                keep = false
            end
        end
        if keep then
            table.insert(dirs, relative)
        end
    end
    table.sort(dirs)
    return dirs
end

target("TGCallsEngine")
    add_rules("@addon/revenant/library")
    set_license("GPL-3.0")
    set_policy("check.target_package_licenses", false)
    add_files("src/CallsEngine/*.mm")
    add_includedirs("src/CallsEngine", "src/Calls")
    add_packages("tgcalls", "opus", "libvpx", "openssl", "libcxx")
    set_languages("cxx20")
    add_mxxflags("-Os", "-fPIC", "-fobjc-arc", "-fvisibility=hidden", "-fvisibility-inlines-hidden", "-Wall", "-Wno-deprecated-declarations")
    add_frameworks("Foundation", "UIKit", "AVFoundation", "AudioToolbox", "CoreAudio", "CoreVideo", "CoreMedia", "Security", "SystemConfiguration", "CFNetwork")
    add_syslinks("z")
    add_shflags("-Wl,-dead_strip", "-nostdlib++", "-Wl,-exported_symbol,_OBJC_CLASS_$_TGCallsEngineSession", "-Wl,-exported_symbol,_OBJC_METACLASS_$_TGCallsEngineSession", {force = true})
target_end()

target("tdjson-mock")
    add_rules("@addon/revenant/library")
    set_default(false)
    set_basename("tdjson")
    add_files("demo/mock/tdjson.m", "demo/mock/tg_demo_session.m", "demo/mock/tg_demo_index.m", "tools/tdlib/fake/runtime/tg_demo_query.m")
    add_includedirs("demo/mock", "tools/tdlib/fake/runtime")
    add_frameworks("Foundation")
    add_mflags("-fobjc-arc", "-fvisibility=hidden", "-Wall", "-Wno-unused-parameter")
    on_load(function (target)
        local generated = path.join(os.projectdir(), "build", "generated", "demo")
        import("tools.demo.generate", {rootdir = os.projectdir()}).generate(os.projectdir(), generated)
        target:add("files", path.join(generated, "TGDemoScenario.m"))
        target:add("files", path.join(generated, "tg_demo_responder.m"))
        target:add("files", path.join(generated, "tg_demo_typed.m"))
        target:add("files", path.join(generated, "tg_demo_catalog.m"))
        target:add("includedirs", generated)
    end)
target_end()

local function telegram_application(harness, demo)
    add_rules("@addon/revenant/app")
    set_basename(demo and "TelegramDemo" or "Telegram")
    if harness or demo then
        set_default(false)
        set_targetdir(demo and "$(builddir)/demo" or "$(builddir)/harness")
        add_defines("TG_INTERNAL_BUILD")
        add_files("src/**.m|Resources/**|CallsEngine/**", "src/**.c|Resources/**|CallsEngine/**", "src/**.mm|Resources/**|CallsEngine/**")
        add_values("app.resources", "src/Resources/CustomKeys.txt")
    else
        add_values("apple.architectures", "armv7", "arm64")
        add_files("src/**.m|Resources/**|CallsEngine/**|App/AppDelegate+DebugHarness.m|App/AppDelegate+I18nDump.m|App/TGDebugHarnessRoute.m", "src/**.c|Resources/**|CallsEngine/**", "src/**.mm|Resources/**|CallsEngine/**")
        set_values("revenant.control", "packaging/control")
        add_values("revenant.licenses", "LICENSE", "NOTICE")
    end
    if demo then
        add_defines("TG_DEMO")
        add_includedirs(path.join(os.scriptdir(), "demo", "config"))
        add_files("demo/app/*.m")
        add_includedirs(path.join(os.scriptdir(), "demo", "app"))
        add_values("app.plist", "CFBundleIdentifier=com.kern0x1b.telegram.demo", "CFBundleDisplayName=Telegram DEMO")
        add_values("app.resources", "build/generated/demo/media")
        add_deps("tdjson-mock", {inherit = false})
    end
    add_includedirs(source_include_dirs())
    local common = {"-O2", "-fPIC", "-fno-modules", "-Wall", "-Wconditional-uninitialized", "-Wunreachable-code", "-Wno-macro-redefined", "-Wno-deprecated-declarations", "-Wno-error", "-Werror=switch", "-Werror=return-type"}
    add_cxflags(table.unpack(common))
    add_mxflags(table.unpack(table.join(common, {"-Wobjc-missing-super-calls", "-fobjc-arc"})))
    add_mxxflags("-fno-cxx-modules", "-std=c++14")
    add_ldflags("-Wl,-dead_strip", "-nostdlib++", "-ObjC")
    add_frameworks("UIKit", "Foundation", "CoreGraphics", "QuartzCore", "AudioToolbox", "CoreMedia", "CoreVideo", "AVFoundation", "AddressBook", "AddressBookUI", "MobileCoreServices", "ImageIO", "CoreText", "CFNetwork", "SystemConfiguration", "Security", "MapKit", "CoreLocation")
    add_packages("backports")
    add_syslinks("z", "pthread")
    local shipped = {}
    for _, name in ipairs(packages) do
        if not (demo and name == "tdlib") then
            table.insert(shipped, name)
        end
    end
    add_packages(table.unpack(shipped))
    set_values("app.plist-file", demo and "build/generated/demo/Info.plist" or "src/Resources/Info.plist")
    add_values("app.resources", "src/Resources/images", "build/generated/localization", "src/Resources/AppIcon")
    add_deps("TGCallsEngine", {inherit = false})
    add_values("app.frameworks", "libcxx", demo and "tdjson-mock" or "tdlib", "TGCallsEngine")
    set_values("revenant.entitlements", demo and "build/generated/demo/entitlements.plist" or "src/Resources/entitlements.plist")
    set_values("revenant.strip", "-S -x")
    set_values("revenant.rebind", "Frameworks/libTGCallsEngine.dylib")
    on_load(function (target)
        if demo then
            import("tools.demo.generate", {rootdir = os.projectdir()}).generate(os.projectdir(), path.join(os.projectdir(), "build", "generated", "demo"))
        end
        local generated = path.join(os.projectdir(), "build", "generated", "tdlib")
        local senders = path.join(os.projectdir(), "build", "generated", "tdlib-senders")
        import("tools.tdlib.generate", {rootdir = os.projectdir()}).generate(path.join(os.projectdir(), "tdlib", "td_api.tl"), generated, {xmake_lua = path.join(os.projectdir(), "xmake.lua"), senders_dir = senders, encode_all = true})
        target:add("files", path.join(generated, "*.m"))
        target:add("files", path.join(senders, "*.m"))
        target:add("includedirs", generated)
        local strings = path.join(os.projectdir(), "build", "generated", "strings")
        import("tools.strings.generate", {rootdir = os.projectdir()}).generate(os.projectdir(), strings)
        target:add("includedirs", strings)
        local localization = path.join(os.projectdir(), "build", "generated", "localization")
        import("tools.localization.generate", {rootdir = os.projectdir()}).generate(os.projectdir(), localization)
        local chat_events = path.join(os.projectdir(), "build", "generated", "chat_events")
        import("tools.chat_events.generate", {rootdir = os.projectdir()}).generate(os.projectdir(), chat_events)
        target:add("files", path.join(chat_events, "*.m"))
        local services = path.join(os.projectdir(), "build", "generated", "services")
        import("tools.services.generate", {rootdir = os.projectdir()}).generate(os.projectdir(), services)
        target:add("files", path.join(services, "*.m"))
        target:add("includedirs", services)
        local notifications = path.join(os.projectdir(), "build", "generated", "notifications")
        import("tools.notifications.generate", {rootdir = os.projectdir()}).generate(os.projectdir(), notifications)
        target:add("files", path.join(notifications, "*.m"))
        target:add("includedirs", notifications)
        local preferences = path.join(os.projectdir(), "build", "generated", "preferences")
        import("tools.preferences.generate", {rootdir = os.projectdir()}).generate(os.projectdir(), preferences)
        target:add("files", path.join(preferences, "*.m"))
        target:add("includedirs", preferences)
        local uigen = path.join(os.projectdir(), "build", "generated", "uigen")
        import("library.uigen.generator.copy", {rootdir = os.projectdir()}).copy(path.join(os.projectdir(), "library", "uigen", "runtime"), uigen, "TG")
        target:add("files", path.join(uigen, "*.m"))
        target:add("includedirs", uigen)
        local uigen_screens = path.join(os.projectdir(), "build", "generated", "uigen_screens")
        local uigen_generate = import("library.uigen.generator.generate", {rootdir = os.projectdir()})
        uigen_generate.generate_manifest(path.join(os.projectdir(), "uigen.app.json"))
        target:add("files", path.join(uigen_screens, "*.m"))
        target:add("includedirs", uigen_screens)
    end)
    on_config(function (target)
        if not demo and not os.isfile(path.join(os.projectdir(), "src", "Resources", "Config", "tg_config.h")) then
            raise("src/Resources/Config/tg_config.h is missing: copy src/Resources/Config/tg_config.h.example to it and fill in the API credentials, or run xmake lua scripts/worktree-prepare.lua in a worktree")
        end
    end)
end

target("Telegram")
    telegram_application(false)
target_end()

target("Telegram-harness")
    telegram_application(true)
target_end()

target("Telegram-demo")
    telegram_application(true, true)
target_end()

target("TelegramSystemCall")
    add_rules("@addon/revenant/tweak")
    add_files("tweaks/system-call/src/TSCTweak.m")
    add_frameworks("Foundation")
    add_mflags("-O2", "-Wall", "-Wextra", "-Wno-unused-parameter", "-Wno-deprecated-declarations", "-fobjc-exceptions")
    set_values("tweak.filter", "tweaks/system-call/packaging/TelegramSystemCall.plist")
    set_values("revenant.control", "tweaks/system-call/packaging/control")
    set_values("revenant.version", "1.0")
    set_values("revenant.maintainer-scripts", "tweaks/system-call/packaging/DEBIAN")
    after_link(function (target)
        local linked = os.iorunv("xcrun", {"otool", "-L", target:targetfile()})
        if linked:find("UIKit") or linked:find("substrate") then
            raise("TelegramSystemCall links UIKit or substrate, and SpringBoard loads it before either is safe to bind")
        end
    end)
target_end()

-- The folder revenant installs the telegramd binary in, on the data partition: the libexec folder of revenant's device
-- layout (toolchain/modules/apple/device_layout.lua, libexec()), which the daemon rule uses unless a target names another.
-- Named here too, so that the LaunchDaemons plist below names the binary at the path it is installed at. Only this
-- constant holds the path; the plist is generated from its template.
local DAEMON_DIR = "/private/var/revenant/libexec"
local daemon_binary = DAEMON_DIR .. "/telegramd"
local daemon_plist = path.join(os.projectdir(), "build", "generated", "telegramd", "com.kern0x1b.telegramd.plist")
os.mkdir(path.directory(daemon_plist))
local plist_text = (io.readfile(path.join(os.projectdir(), "daemon", "relaunch", "com.kern0x1b.telegramd.plist.in")):gsub("@DAEMON_BINARY@", daemon_binary))
assert(not plist_text:find("@DAEMON_BINARY@", 1, true), "the LaunchDaemons plist template has a placeholder left unfilled")
io.writefile(daemon_plist, plist_text)

target("telegramd")
    add_rules("@addon/revenant/daemon")
    add_files("daemon/relaunch/src/telegramd.c")
    add_frameworks("CoreFoundation")
    add_cflags("-Os", "-Wall", "-Wextra")
    set_values("revenant.entitlements", "daemon/relaunch/entitlements.plist")
    set_values("revenant.install", DAEMON_DIR)
    add_installfiles(daemon_plist, {prefixdir = "Library/LaunchDaemons"})
    add_installfiles("daemon/relaunch/telegramd.conf", {prefixdir = "etc"})
    set_values("revenant.control", "daemon/relaunch/packaging/control")
    -- 1.1: the binary moved to DAEMON_DIR, so the package's files changed. telegramsystemcall did not change, and stays 1.0.
    set_values("revenant.version", "1.1")
    set_values("revenant.maintainer-scripts", "daemon/relaunch/packaging/DEBIAN")
target_end()

target("sbdriver")
    add_rules("@addon/revenant/tweak")
    set_default(false)
    set_values("revenant.install", "/tmp")
    add_files("tools/device/sbdriver.m")
    add_frameworks("Foundation", "UIKit", "CoreGraphics")
    add_mflags("-O2", "-fno-objc-arc", "-fobjc-exceptions")
target_end()

target("screenshot")
    add_rules("@addon/revenant/daemon")
    set_default(false)
    set_values("revenant.install", "/tmp")
    add_files("tools/device/screenshot.m")
    add_frameworks("Foundation", "UIKit", "CoreGraphics")
    add_mflags("-fobjc-arc")
target_end()

local sources = {"src/**.m", "src/**.mm", "src/**.h", "src/**.c"}
local implementation = {"src/**.m", "src/**.mm"}
local headers_and_implementation = {"src/**.m", "src/**.mm", "src/**.h"}
local wire = {"src/TDLibClient/**.m", "src/TDLibClient/**.mm", "src/Wire/**.m", "src/Wire/**.mm"}
local english = "src/Resources/Localization/en.lproj/Localizable.strings"
local strings = "src/Resources/Localization/**.strings"

local function check(name, script, files, opt)
    opt = opt or {}
    target("check-" .. name)
        add_rules("@addon/revenant/check")
        set_values("check.command", os.programfile(), table.unpack(script, 2))
        if #files > 0 then
            add_values("check.files", table.unpack(files))
        end
        if opt.pass_files then
            set_values("check.pass-files", true)
        end
        if opt.needs_files then
            set_values("check.needs-files", true)
        end
    target_end()
end

check("sdk-ceiling", {"xmake", "lua", "tools/lint/lint.lua","sdk-ceiling"}, sources)
check("recursive-setters", {"xmake", "lua", "tools/lint/lint.lua","recursive-setters"}, sources)
check("layer-imports", {"xmake", "lua", "tools/lint/lint.lua","layer-imports", "--baseline-rank", "scripts/baselines/layer-rank.txt", "--baseline-screen-wall", "scripts/baselines/layer-screen-wall.txt", "--baseline-tdlib-schema", "scripts/baselines/tdlib-schema.txt"}, sources)
check("bare-ui-strings", {"xmake", "lua", "tools/lint/lint.lua","bare-ui-strings"}, table.join(implementation, {english}))
check("dead-client-api", {"xmake", "lua", "tools/lint/lint.lua","dead-client-api"}, {"src/TDLibClient/**.h", "src/TDLibClient/**.m"})
check("dead-declarations", {"xmake", "lua", "tools/lint/lint.lua","dead-declarations", "src"}, headers_and_implementation)
check("tdlib-type-names", {"xmake", "lua", "tools/lint/lint.lua","tdlib-type-names", "src"}, implementation)
check("tdlib-request-fields", {"xmake", "lua", "tools/lint/lint.lua","tdlib-request-fields"}, wire)
check("tdlib-int64-reads", {"xmake", "lua", "tools/lint/lint.lua","tdlib-int64-reads"}, wire)
check("topic-threading", {"xmake", "lua", "tools/lint/lint.lua","topic-threading", "src"}, wire)
check("text-truncation", {"xmake", "lua", "tools/lint/lint.lua","text-truncation", "src"}, implementation)
check("navbar-buttons", {"xmake", "lua", "tools/lint/lint.lua","navbar-buttons", "src"}, implementation)
check("raw-alerts", {"xmake", "lua", "tools/lint/lint.lua","raw-alerts", "src"}, implementation)
check("raw-image-contexts", {"xmake", "lua", "tools/lint/lint.lua","raw-image-contexts", "src"}, implementation)
check("grouped-background", {"xmake", "lua", "tools/lint/lint.lua","grouped-background", "src"}, implementation)
check("row-colours", {"xmake", "lua", "tools/lint/lint.lua","row-colours", "src"}, implementation)
check("lint-self-tests", {"xmake", "lua", "-P", ".", "tools/lint/lint.lua", "--self-test"}, {"tools/lint/**.lua"})
check("grouped-row-font", {"xmake", "lua", "tools/lint/lint.lua","grouped-row-font", "src"}, implementation)
check("text-field-style", {"xmake", "lua", "tools/lint/lint.lua","text-field-style", "src"}, implementation)
check("screen-backgrounds", {"xmake", "lua", "tools/lint/lint.lua","screen-backgrounds", "src", "scripts/baselines/screen-backgrounds.txt"}, implementation)
check("unset-dictionary-keys", {"xmake", "lua", "tools/lint/lint.lua","unset-dictionary-keys", "src", "", "scripts/baselines/unset-dictionary-keys.txt", "scripts/lint-legacy-keys.txt"}, headers_and_implementation)
check("centred-action-rows", {"xmake", "lua", "tools/lint/lint.lua","centred-action-rows", "src"}, implementation)
check("destructive-rows", {"xmake", "lua", "tools/lint/lint.lua","destructive-rows", "src"}, implementation)
check("grouped-captions", {"xmake", "lua", "tools/lint/lint.lua","grouped-captions", "src"}, implementation)
check("caption-reads", {"xmake", "lua", "tools/lint/lint.lua","caption-reads", "src"}, implementation)
check("preview-tables", {"xmake", "lua", "tools/lint/lint.lua","preview-tables", "src"}, implementation)
check("date-formatting", {"xmake", "lua", "tools/lint/lint.lua","date-formatting", "src"}, implementation)
check("duplicate-selectors", {"xmake", "lua", "tools/lint/lint.lua","duplicate-selectors"}, {"src/**.m"})
check("duplicate-declarations", {"xmake", "lua", "tools/lint/lint.lua","duplicate-declarations"}, {"src/**.h"})
check("compile-commands", {"xmake", "compile-commands", "-P", ".", "-o", "build/compile-commands.json", "Telegram"}, {"src/**.h"}, {needs_files = true})
check("header-standalone", {"xmake", "lua", "scripts/lint-header-standalone.lua", "--compile-commands", "build/compile-commands.json"}, {"src/**.h"}, {pass_files = true, needs_files = true})
check("bubble-geometry", {"xmake", "lua", "scripts/check-bubble-geometry.lua", "--commit-gate"},{"src/Screens/Chat/Cells/**.m", "src/Screens/Chat/Cells/**.h", "src/Views/Cells/TGBubbleCell.m", "src/Views/Cells/TGBubbleCell.h"}, {pass_files = true, needs_files = true})
check("image-scales", {"xmake", "lua", "tools/lint/lint.lua","image-scales"}, {"src/Resources/images/**.png"})
check("tracked-files", {"xmake", "lua", "scripts/check-tracked-files.lua"}, {"**"})
check("revenant-pin-self-test", {"xmake", "lua", "scripts/check-revenant-pin.lua", "--self-test"}, {"scripts/check-revenant-pin.lua"})
check("revenant-pin", {"xmake", "lua", "scripts/check-revenant-pin.lua"}, {"xmake.lua", "xmake-requires.lock"})
check("strings-self-test", {"xmake", "lua", "tools/strings/selftest.lua"}, {})
check("nofallback", {"xmake", "lua", "tools/strings/nofallback.lua", "--check"}, {})
check("nofallback-self-test", {"xmake", "lua", "tools/strings/nofallback.lua", "--self-test"}, {})
check("table-controller-properties", {"xmake", "lua", "tools/screens/hierarchy_check.lua"}, {})
check("screens-self-test", {"xmake", "lua", "tools/screens/selftest.lua"}, {})
check("screens-row-parity", {"xmake", "lua", "-P", ".", "tools/screens/row_parity.lua", "--check"}, {"tools/screens/row_parity.lua", "tools/screens/row_parity_screens.txt", "tests/uigen_golden/expected/*Controller.m"})
check("service-facade", {"xmake", "lua", "tools/lint/lint.lua", "service-facade"}, {"src/Services/**.h", "src/Services/**.m", "src/TDLibClient/TGClient*.h", "services/**.lua", "tools/services/**.lua", "tools/lint/service_facade.lua"})
check("feature-coverage", {"xmake", "lua", "-P", ".", "tools/coverage/coverage.lua", "--check"}, {"src/**.m", "src/**.mm", "src/**.h", "services/**.lua", "tdlib/td_api.tl", "tools/coverage/allowlist.txt"})
check("feature-repository",{"xmake", "lua", "-P", ".", "tools/tdlib/repository.lua", "--check"}, {"tdlib/td_api.tl", "tools/tdlib/route_spec.lua", "tools/tdlib/routing.lua", "tools/tdlib/repository.lua", "tools/tdlib/repository_spec.lua", "tools/lib/**.lua"})
check("feature-repository-self-test", {"xmake", "lua", "tools/tdlib/repository_selftest.lua"}, {"tools/tdlib/repository.lua", "tools/tdlib/repository_selftest.lua", "tools/tdlib/repository_spec.lua", "tools/lib/**.lua"})
check("update-routes", {"xmake", "lua", "-P", ".", "tools/lint/lint.lua", "update-routes"}, {"tdlib/td_api.tl", "tools/tdlib/route_spec.lua", "tools/tdlib/routing.lua", "tools/lint/update_routes.lua"})
check("tdlib-fixtures", {"xmake", "lua", "tools/tdlib/fixtures.lua", "--check"}, {"tdlib/td_api.tl", "tools/tdlib/fixtures.lua", "tests/chat_rows/fixtures/*.json", "tests/update_replay/fixtures/*.jsonl"})
check("chat-events",{"xmake", "lua", "-P", ".", "tools/chat_events/generate.lua", "--check"},{"tdlib/td_api.tl", "tools/chat_events/**.lua", "tools/lib/**.lua", "src/Resources/Localization/en.lproj/Localizable.strings"})
check("demo-media", {"xmake", "lua", "tools/demo/check.lua", "media"}, {"demo/media/**", "demo/scenario/*.jsonl", "tools/demo/**.lua", "tools/demo/world/*.json", "tools/demo/templates/*"})
check("demo-overlay", {"xmake", "lua", "tools/tdlib/fake/overlay.lua"}, {"tdlib/td_api.tl", "tdlib/fake.json", "tools/tdlib/fake/**.lua", "tools/tdlib/schema.lua"})
check("demo-typed", {"xmake", "lua", "tools/demo/check.lua", "typed"}, {"demo/mock/*.m", "demo/mock/*.h", "tools/demo/**.lua"})
check("demo-world", {"xmake", "lua", "tools/demo/check.lua", "world"}, {"demo/scenario/*.jsonl", "tools/demo/**.lua", "tools/demo/world/*.json", "tools/demo/words/*.txt", "tools/demo/names/*"})
check("chat-events-self-test", {"xmake", "lua", "tools/chat_events/selftest.lua"}, {"tools/chat_events/**.lua", "tools/lib/**.lua"})
check("notification-catalog", {"xmake", "lua", "tools/lint/lint.lua", "notification-catalog"}, {"src/**.m", "src/**.mm", "src/**.h", "tools/notifications/**.lua", "tools/lint/notification_catalog.lua", "scripts/baselines/notification-catalog.txt"})
check("notification-catalog-self-test", {"xmake", "lua", "tools/notifications/selftest.lua"}, {"tools/notifications/**.lua", "tools/lib/**.lua"})
check("preferences-spec", {"xmake", "lua", "-P", ".", "tools/preferences/generate.lua", "--check"}, {"tools/preferences/**.lua", "tools/lib/**.lua"})
check("preferences", {"xmake", "lua", "tools/lint/lint.lua", "preferences"}, {"src/**.m", "src/**.mm", "src/**.h", "tools/preferences/**.lua", "tools/lint/preferences.lua"})
check("guard-device-self-test", {"xmake", "lua", ".claude/hooks/guard-device.lua", "--self-test"}, {".claude/hooks/**.lua"})
check("swap-app-files-self-test", {"xmake", "lua", "-P", ".", "tools/device/swap_app_files.lua", "--self-test"}, {"tools/device/swap_app_files.lua"})
check("library-neutral", {"xmake", "lua", "tools/lint/lint.lua", "library-neutral"}, {"library/uigen/**.h", "library/uigen/**.m", "library/uigen/**.lua", "src/**.h", "src/**.m", "tools/lint/library_neutral.lua"})
check("uigen-self-test", {"xmake", "lua", "library/uigen/tests/selftest.lua"}, {"library/uigen/**.h", "library/uigen/**.m", "library/uigen/**.lua"})
check("uigen-spec-self-test", {"xmake", "lua", "library/uigen/tests/spec_selftest.lua"}, {"library/uigen/spec/**.lua", "library/uigen/tests/**.lua", "library/uigen/tests/fixtures/**", "library/uigen/schema/**"})
check("uigen-spec-checker-self-test", {"xmake", "lua", "library/uigen/tests/spec_checker_selftest.lua"}, {"library/uigen/spec/**.lua", "library/uigen/tests/**.lua", "library/uigen/tests/fixtures/**", "library/uigen/schema/**"})
check("uigen-styles-self-test", {"xmake", "lua", "library/uigen/tests/styles_selftest.lua"}, {"library/uigen/spec/**.lua", "library/uigen/tests/**.lua", "library/uigen/tests/fixtures/**"})
check("uigen-registry-self-test", {"xmake", "lua", "library/uigen/tests/registry_selftest.lua"}, {"library/uigen/spec/**.lua", "library/uigen/generator/**.lua", "library/uigen/tests/**.lua", "library/uigen/tests/fixtures/**", "library/uigen/schema/**"})
check("uigen-screen-self-test", {"xmake", "lua", "library/uigen/tests/screen_selftest.lua"}, {"library/uigen/spec/**.lua", "library/uigen/generator/**.lua", "library/uigen/tests/**.lua", "library/uigen/tests/fixtures/**", "library/uigen/schema/**", "library/uigen/templates/**"})
check("uigen-template-self-test", {"xmake", "lua", "library/uigen/tests/template_selftest.lua"}, {"library/uigen/template/**.lua", "library/uigen/generator/**.lua", "library/uigen/templates/**", "library/uigen/tests/**.lua"})
check("uigen-generate-self-test", {"xmake", "lua", "library/uigen/tests/generate_selftest.lua"}, {"library/uigen/generator/**.lua", "library/uigen/schema/**", "library/uigen/templates/**", "library/uigen/tests/**.lua", "library/uigen/tests/fixtures/**", "library/uigen/spec/**.lua", "library/uigen/template/**.lua"})
check("uigen-golden-self-test", {"xmake", "lua", "tests/uigen_golden/golden_selftest.lua"}, {"library/uigen/**.lua", "library/uigen/schema/**", "library/uigen/templates/**", "tests/uigen_golden/**", "screens/**.tsx", "tokens/fidelity.lua", "uigen.json"})
check("uigen-app-screens-self-test", {"xmake", "lua", "tests/uigen_golden/app_screens_selftest.lua"}, {"library/uigen/**.lua", "library/uigen/schema/**", "library/uigen/templates/**", "tests/uigen_golden/**", "screens/**.tsx"})
check("uigen-app-manifest-self-test", {"xmake", "lua", "tests/uigen_golden/app_manifest_selftest.lua"}, {"library/uigen/**.lua", "library/uigen/schema/**", "library/uigen/templates/**", "tests/uigen_golden/**", "screens/**.tsx", "uigen.json", "uigen.app.json"})
check("uigen-manifest", {"xmake", "lua", "library/uigen/generator/generate.lua", "uigen.app.json", "--check"}, {"library/uigen/**.lua", "library/uigen/schema/**", "screens/**.tsx", "uigen.app.json"})
check("uigen-manifest-self-test", {"xmake", "lua", "library/uigen/tests/manifest_selftest.lua"}, {"library/uigen/**.lua", "library/uigen/schema/**", "library/uigen/templates/**", "library/uigen/tests/fixtures/**"})
check("uigen-editor-self-test", {"xmake", "lua", "library/uigen/tests/editor_selftest.lua"}, {"library/uigen/**.lua", "library/uigen/schema/**", "library/uigen/editor/**"})
check("uigen-editor-current", {"xmake", "lua", "library/uigen/editor/emit.lua", "--check"}, {"library/uigen/**.lua", "library/uigen/schema/**", "library/uigen/editor/**"})
check("uigen-editor-validate-app", {"xmake", "lua", "library/uigen/editor/emit.lua", "--validate", "uigen.app.json"}, {"library/uigen/schema/**", "library/uigen/editor/**", "uigen.app.json"})
check("uigen-editor-validate-config", {"xmake", "lua", "library/uigen/editor/emit.lua", "--validate", "uigen.json"}, {"library/uigen/schema/**", "library/uigen/editor/**", "uigen.json"})
check("uigen-scaffold-self-test", {"xmake", "lua", "library/uigen/tests/scaffold_selftest.lua"}, {"library/uigen/**.lua", "library/uigen/schema/**", "library/uigen/templates/**", "library/uigen/editor/**"})
check("uigen-toy-golden", {"xmake", "lua", "library/uigen/examples/toy/tests/golden.lua"}, {"library/uigen/**.lua", "library/uigen/schema/**", "library/uigen/templates/**", "library/uigen/examples/toy/**"})
check("uigen-toy-swift-parse", {"xmake", "lua", "library/uigen/examples/toy/tests/swift.lua"}, {"library/uigen/**.lua", "library/uigen/schema/**", "library/uigen/templates/**", "library/uigen/examples/toy/**"})
check("uigen-toy-host", {"xmake", "lua", "library/uigen/examples/toy/tests/host.lua"}, {"library/uigen/**.lua", "library/uigen/**.h", "library/uigen/**.m", "library/uigen/schema/**", "library/uigen/templates/**", "library/uigen/examples/toy/**"})

includes("tests")
