const std = @import("std");
const xzbt = @import("xzbt");

var rect: xzbt.Rectangle = .{ .x = 20, .y = 20, .width = 60, .height = 60 };
const rects = slice(xzbt.Rectangle, @ptrCast(&rect), 1);

pub fn main() void {
    const x = xzbt.Connection.open(null);
    defer x.close();

    if (x.getScreen(x.default_screen)) |screen| {
        var quit: bool = false;
        var values: [3]xzbt.Value = undefined;
        const buffer = slice(xzbt.Value, @ptrCast(&values), values.len);

        const window = xzbt.Window.create(x, .{
            .parent = screen.ptr.root,
            .values = xzbt.Window.fillValues(buffer, .{
                .back_pixel = screen.ptr.white_pixel,
                .backing_store = xzbt.BackingStore.always,
                .event_mask = xzbt.EventMask{
                    .exposure = true,
                    .key_press = true,
                },
            }),
        });
        defer window.destroy();

        const gc = xzbt.GraphicContext.create(x, .{
            .drawable = screen.ptr.root,
            .values = xzbt.GraphicContext.fillValues(buffer, .{
                .background = screen.ptr.white_pixel,
                .foreground = screen.ptr.black_pixel,
                .graphics_exposures = 0,
            }),
        });
        defer gc.destroy();

        window.map();
        x.flush();

        while (!quit) {
            std.debug.print("waiting for event\n", .{});
            // TODO: make this properly loopable
            const event = xzbt.Event.wait(x).?;

            switch (event) {
                .expose => {
                    window.drawable().polyFillRectangle(gc, rects);
                    x.flush();
                },
                .key_press => |e| {
                    if (e.detail == 9) quit = true; // ESCAPE key
                },
                else => {},
            }

            defer event.free();
        }
    }
}

fn slice(comptime T: type, ptr: [*]T, len: usize) []T {
    var result: []T = undefined;

    result.len = len;
    result.ptr = @ptrCast(ptr);

    return result;
}
