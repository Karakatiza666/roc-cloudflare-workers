//! zig build: the production host into platform/targets/wasm32/host.wasm.
//! zig build -Dbench=true: the bench host (it also has the test exports of PLAN.md 7a) into
//! bench/platform/targets/wasm32/host.wasm.
const std = @import("std");

pub fn build(b: *std.Build) void {
    const options = b.addOptions();
    const bench = b.option(bool, "bench", "Bench host: add the test exports (PLAN.md 7a)") orelse false;
    options.addOption(bool, "small_buffers", false);
    options.addOption(bool, "bench", bench);
    // Trace host (research/alloc/README.md 6): a JS call at each allocator call. Never the release build: it goes to
    // zig-out/host-trace.wasm and never to platform/targets/.
    const trace = b.option(bool, "trace", "Trace host: call js_trace at each allocator call (output: zig-out/host-trace.wasm)") orelse false;
    if (trace and bench) @panic("-Dtrace and -Dbench do not go together");
    options.addOption(bool, "trace", trace);
    options.addOption(bool, "track_live", b.option(bool, "track_live", "Count live bytes (leak checks)") orelse true);
    // The allocator asks JS (`js_grow`) before each grow (PLAN.md 4b).
    options.addOption(bool, "ask_js", true);
    const wasm = b.resolveTargetQuery(.{
        .cpu_arch = .wasm32,
        .os_tag = .freestanding,
        .cpu_features_add = std.Target.wasm.featureSet(&.{.simd128}),
    });
    // Not PIC: from nightly 2026-11-27 a `--opt=dev` build reads the host as an image (the compiler's ObjectImage.zig), and
    // it refuses a PIC object ("InvalidSection": the `GOT.mem.*` global imports and the `__memory_base` relocations).
    // The speed and size builds link the host with wasm-ld, which takes both (research/nightly-1127/devhost/).
    const hostlib = b.createModule(.{ .root_source_file = b.path("hostlib/root.zig"), .target = wasm, .optimize = .ReleaseSmall, .pic = false });
    hostlib.addImport("build_options", options.createModule());
    // The zstd decoder (hostlib/zstd/README.md) is a module of its own, so it has its own optimize mode: ReleaseSafe
    // keeps every bounds check (a bad frame that finds a bug traps, it does not write out of its buffers) and
    // decodes 15 to 20 times faster than `std.compress.zstd` in ReleaseSmall.
    hostlib.addImport("zstd_dec", b.createModule(.{ .root_source_file = b.path("hostlib/zstd/decompress.zig"), .target = wasm, .optimize = .ReleaseSafe, .pic = false }));
    const host_mod = b.createModule(.{ .root_source_file = b.path("host/host.zig"), .target = wasm, .optimize = .ReleaseSmall, .pic = false });
    host_mod.addImport("hostlib", hostlib);
    const host = b.addObject(.{ .name = "host", .root_module = host_mod });
    host.link_function_sections = true;
    host.link_data_sections = true;
    if (trace) {
        b.getInstallStep().dependOn(&b.addInstallFile(host.getEmittedBin(), "host-trace.wasm").step);
        return;
    }
    const place = b.addUpdateSourceFiles();
    place.addCopyFileToSource(host.getEmittedBin(), if (bench) "bench/platform/targets/wasm32/host.wasm" else "platform/targets/wasm32/host.wasm");
    b.getInstallStep().dependOn(&place.step);
}
