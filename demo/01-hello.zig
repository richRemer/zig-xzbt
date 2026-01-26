const std = @import("std");
const xzbt = @import("xzbt");
const xatom = xzbt.xatom;
const wm_name = xatom.property.wm_name;
const atom = xatom.type.atom;
const string = xatom.type.string;

pub fn main() void {
    const x = xzbt.Connection.open(null);
    defer x.close();

    if (x.getScreen(x.default_screen)) |screen| {
        var values: [4]xzbt.Value = undefined;
        const buffer: []xzbt.Value = &values;
        const font = xzbt.Font.open(x, "*nimbus sans*reg*r-norm*8859-1");
        defer font.close(x);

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
        defer window.destroy(x);

        const gc = xzbt.GraphicContext.create(x, .{
            .drawable = screen.ptr.root,
            .values = xzbt.GraphicContext.fillValues(buffer, .{
                .background = screen.ptr.white_pixel,
                .foreground = screen.ptr.black_pixel,
                .font = font.id,
            }),
        });
        defer gc.destroy(x);

        const atoms = Atoms.init(x);
        const wm_protocols = atoms.WM_PROTOCOLS;
        const wm_delete_window = atoms.WM_DELETE_WINDOW;
        const protocols: [1]xzbt.Atom = .{wm_delete_window};

        window.changeProperty(x, .replace, wm_protocols, atom, xzbt.Atom, &protocols);
        window.changeProperty(x, .replace, wm_name, string, u8, "hello?");
        window.map(x);
        x.flush();

        loop: while (true) {
            const event = xzbt.Event.wait(x).?;
            defer event.free();

            switch (event) {
                .expose => {
                    window.drawable(x, gc).imageText8(5, 50, "zigga what?");
                    x.flush();
                },
                .key_press => |e| {
                    if (e.state.control and e.detail == 25) break :loop; // ^W
                },
                .client_message => |e| {
                    if (e.data.data32[0] == atoms.WM_DELETE_WINDOW) break :loop;
                },
                else => {},
            }
        }
    }
}

const Atoms = struct {
    WM_PROTOCOLS: xzbt.Atom,
    WM_DELETE_WINDOW: xzbt.Atom,

    pub fn init(conn: xzbt.Connection) Atoms {
        const field_names = comptime std.meta.fieldNames(Atoms);

        var atoms: Atoms = undefined;
        var cookies: [field_names.len]xzbt.Cookie = undefined;

        inline for (field_names, 0..) |field_name, i| {
            cookies[i] = conn.internAtom(true, field_name);
        }

        inline for (field_names, 0..) |field_name, i| {
            @field(atoms, field_name) = conn.internAtomReply(cookies[i]);
        }

        return atoms;
    }
};
