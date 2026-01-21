const std = @import("std");
const xzbt = @import("xzbt");
const xatom = xzbt.xatom;
const wm_name = xatom.property.wm_name;
const string = xatom.type.string;

pub fn main() void {
    const x = xzbt.Connection.open(null);
    defer x.close();

    if (x.getScreen(x.default_screen)) |screen| {
        var values: [4]xzbt.Value = undefined;
        const buffer = slice(xzbt.Value, @ptrCast(&values), values.len);

        const font = xzbt.Font.open(x, "*nimbus sans*reg*r-norm*8859-1");
        defer font.close();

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
                .font = font.id,
            }),
        });
        defer gc.destroy();

        window.changeProperty(.replace, wm_name, string, u8, "hello?");
        window.map();
        x.flush();

        loop: while (true) {
            const event = xzbt.Event.wait(x).?;
            defer event.free();

            switch (event) {
                .expose => {
                    window.drawable().imageText8(gc, 5, 50, "zigga what?");
                    x.flush();
                },
                .key_press => |e| {
                    if (e.detail == 9) break :loop; // ESCAPE key
                },
                else => {},
            }
        }
    }
}

fn slice(comptime T: type, ptr: [*]T, len: usize) []T {
    var result: []T = undefined;

    result.len = len;
    result.ptr = @ptrCast(ptr);

    return result;
}
