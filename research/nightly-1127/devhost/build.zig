//! Variants of the production host for the probe of `roc build --opt=dev` (research/nightly-1127/README.md).
//! zig build --build-file research/nightly-1127/devhost/build.zig -Dpic=false -Dsimd=false -Dstrip=true -Dsections=false
//! Output: research/nightly-1127/devhost/zig-out/host.wasm (never platform/targets/).
const std = @import("std");

pub fn build(b: *std.Build) void {
    const root = b.option([]const u8, "root", "the repository root (absolute)") orelse @panic("-Droot=<repository root>");
    const pic = b.option(bool, "pic", "PIC code") orelse true;
    const simd = b.option(bool, "simd", "simd128") orelse true;
    const strip = b.option(bool, "strip", "no debug info") orelse false;
    const sections = b.option(bool, "sections", "function and data sections") orelse true;
    const bench = b.option(bool, "bench", "the bench host (test exports)") orelse false;
    const options = b.addOptions();
    options.addOption(bool, "small_buffers", false);
    options.addOption(bool, "bench", bench);
    options.addOption(bool, "trace", false);
    options.addOption(bool, "track_live", true);
    options.addOption(bool, "ask_js", true);
    const wasm = b.resolveTargetQuery(.{
        .cpu_arch = .wasm32,
        .os_tag = .freestanding,
        .cpu_features_add = if (simd) std.Target.wasm.featureSet(&.{.simd128}) else .empty,
    });
    const p = struct {
        fn at(bb: *std.Build, r: []const u8, rel: []const u8) std.Build.LazyPath {
            return .{ .cwd_relative = bb.pathJoin(&.{ r, rel }) };
        }
    }.at;
    const hostlib = b.createModule(.{ .root_source_file = p(b, root, "hostlib/root.zig"), .target = wasm, .optimize = .ReleaseSmall, .pic = pic, .strip = strip });
    hostlib.addImport("build_options", options.createModule());
    hostlib.addImport("zstd_dec", b.createModule(.{ .root_source_file = p(b, root, "hostlib/zstd/decompress.zig"), .target = wasm, .optimize = .ReleaseSafe, .pic = pic, .strip = strip }));
    const host_mod = b.createModule(.{ .root_source_file = p(b, root, "host/host.zig"), .target = wasm, .optimize = .ReleaseSmall, .pic = pic, .strip = strip });
    host_mod.addImport("hostlib", hostlib);
    const host = b.addObject(.{ .name = "host", .root_module = host_mod });
    host.link_function_sections = sections;
    host.link_data_sections = sections;
    b.getInstallStep().dependOn(&b.addInstallFile(host.getEmittedBin(), "host.wasm").step);
}
