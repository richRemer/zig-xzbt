const std = @import("std");
const Allocator = std.mem.Allocator;

pub const xzb = @import("xzb");
pub const Color = u32;
pub const Coord = i16;
pub const ErrorCode = xzb.ErrorCode;
// pub const EventCode = xzb.EventCode;
pub const EventMask = xzb.EventMask;
pub const Id = xzb.id_t;
pub const Length = u16;
pub const Timestamp = xzb.xcb.xcb_timestamp_t; // xzb.timestamp_t
pub const Value = u32;

const copy = xzb.xcb.XCB_COPY_FROM_PARENT;
const none = xzb.xcb.XCB_NONE;

pub const BackingStore = enum(Value) {
    not_useful = 0,
    when_mapped = 1,
    always = 2,
};

pub const Connection = struct {
    ptr: *xzb.connection_t,
    default_screen: u8,

    pub fn open(displayName: ?[:0]const u8) Connection {
        var screen: c_int = undefined;
        const ptr = xzb.connect(displayName, &screen);

        return .{
            .ptr = ptr,
            .default_screen = @intCast(screen),
        };
    }

    pub fn close(this: Connection) void {
        xzb.disconnect(this.ptr);
    }

    pub fn flush(this: Connection) void {
        if (xzb.flush(this.ptr) != .ok) {
            @panic("could not flush connection to X server");
        }
    }

    pub fn generateId(this: Connection) Id {
        return xzb.generate_id(this.ptr);
    }

    pub fn getScreen(this: Connection, n: u8) ?Screen {
        const setup = this.getSetup();

        if (n >= setup.ptr.roots_len) {
            return null;
        }

        var roots = setup.roots();
        var num: u8 = 0;

        while (roots.next()) |screen| : (num += 1) {
            if (num == n) return screen;
        }

        return null;
    }

    pub fn getSetup(this: Connection) Setup {
        return .{ .ptr = xzb.get_setup(this.ptr) };
    }
};

pub const Drawable = struct {
    conn: Connection,
    id: Id,

    pub fn polyFillRectangle(
        this: Drawable,
        gc: GraphicContext,
        rects: []const Rectangle,
    ) void {
        var slice: []const xzb.rectangle_t = undefined;

        slice.ptr = @ptrCast(rects.ptr);
        slice.len = rects.len;

        _ = xzb.poly_fill_rectangle(this.conn.ptr, this.id, gc.id, slice);
    }
};

pub const Error = extern struct {
    event_code: EventCode = .@"error",
    code: ErrorCode,
    seq: u16,
    ref: u32 = 0,
    minor_opcode: u16,
    major_opcode: u8,
    unused: [21]u8 = [_]u8{0} ** 21,
};

pub const Event = union(EventCode) {
    @"error": *const Error,
    reply: *const Reply,
    key_press: *const Input,
    key_release: *const Input,
    button_press: *const Input,
    button_release: *const Input,
    motion_notify: *const Input,
    enter_notify: *const Pointer,
    leave_notify: *const Pointer,
    focus_in: *const Focus,
    focus_out: *const Focus,
    keymap_notify: *const KeyMap,
    expose: *const Expose,
    graphics_exposure: *const GraphicsExposure,
    no_exposure: *const NoExposure,
    visibility_notify: *const Visibility,
    create_notify: *const Create,
    destroy_notify: *const Destroy,
    unmap_notify: *const Unmap,
    map_notify: *const Map,
    map_request: *const MapRequest,

    // TODO: continue fleshing out event types
    reparent_notify: *const Generic,
    configure_notify: *const Generic,
    configure_request: *const Generic,
    gravity_notify: *const Generic,
    resize_request: *const Generic,
    circulate_notify: *const Generic,
    circulate_request: *const Generic,
    property_notify: *const Generic,
    selection_clear: *const Generic,
    selection_request: *const Generic,
    selection_notify: *const Generic,
    colormap_notify: *const Generic,
    client_message: *const Generic,
    mapping_notify: *const Generic,
    ge_generic: *const Generic,

    pub const Create = extern struct {
        event_code: EventCode,
        data: u8,
        seq: u16,
        parent: Id,
        window: Id,
        x: Coord,
        y: Coord,
        width: Length,
        height: Length,
        border: u16,
        override_redirect: Flag,
        padding: [9]u8 = [_]u8{0} ** 9,
    };

    pub const Destroy = extern struct {
        event_code: EventCode,
        data: u8,
        seq: u16,
        event: Id, // source of event
        window: Id, // window destroyed
        padding: [20]u8 = [_]u8{0} ** 20,
    };

    pub const Expose = extern struct {
        event_code: EventCode,
        detail: u8 = 0,
        seq: u16,
        window: Id,
        event_x: u16, // TODO: verify event is correct; API calls it simply "x"
        event_y: u16, // TODO: but relative to Window, which seems to be event
        width: Length,
        height: Length,
        count: u16,
        padding: [14]u8 = [_]u8{0} ** 14,
    };

    pub const Focus = extern struct {
        event_code: EventCode,
        detail: SelectDetail,
        seq: u16,
        event: Id,
        mode: GrabMode,
        padding: [23]u8 = [_]u8{0} ** 23,
    };

    pub const GraphicsExposure = extern struct {
        event_code: EventCode,
        data: u8,
        seq: u16,
        drawable: Id,
        event_x: u16, // TODO: verify event is correct; API calls it simply "x"
        event_y: u16, // TODO: but relative to Window, which seems to be event
        width: Length,
        height: Length,
        minor_opcode: u16,
        count: u16,
        major_opcode: u8,
        padding: [11]u8 = [_]u8{0} ** 11,
    };

    pub const Generic = extern struct {
        event_code: EventCode,
        data: u8,
        seq: u16,
        padding: [7]u32 = [_]u32{0} ** 7,
    };

    pub const Input = extern struct {
        event_code: EventCode,
        detail: u8,
        seq: u16,
        time: Timestamp,
        root: Id,
        event: Id,
        child: Id = none,
        root_x: Coord,
        root_y: Coord,
        event_x: Coord,
        event_y: Coord,
        state: KeyButtonState,
        same_screen: Flag,
        padding: u8 = 0,
    };

    pub const KeyMap = extern struct {
        event_code: EventCode,
        keys: [31]u8 = [_]u8{0} ** 31,
    };

    pub const Map = extern struct {
        event_code: EventCode,
        // TODO: finish struct
        padding: [31]u8 = [_]u8{0} ** 31,
    };

    pub const MapRequest = extern struct {
        event_code: EventCode,
        // TODO: finish struct
        padding: [31]u8 = [_]u8{0} ** 31,
    };

    pub const NoExposure = extern struct {
        event_code: EventCode,
        data: u8,
        seq: u16,
        drawable: Id,
        minor_opcode: u16,
        major_opcode: u8,
        padding: [21]u8 = [_]u8{0} ** 21,
    };

    pub const Pointer = extern struct {
        event_code: EventCode,
        detail: SelectDetail,
        seq: u16,
        time: Timestamp,
        root: Id,
        event: Id,
        child: Id = none,
        root_x: Coord,
        root_y: Coord,
        event_x: Coord,
        event_y: Coord,
        state: KeyButtonState,
        same_screen: Flag, // TODO: verify order; same_screen appears here in
        mode: GrabMode, // TODO: other structs, but reversed in this one
    };

    pub const Unmap = extern struct {
        event_code: EventCode,
        // TODO: finish struct
        padding: [31]u8 = [_]u8{0} ** 31,
    };

    pub const Visibility = extern struct {
        event_code: EventCode,
        data: u8,
        seq: u16,
        window: Id,
        state: Visible,
        padding: [23]u8 = [_]u8{0} ** 23,
    };

    pub fn free(this: Event) void {
        switch (this) {
            .@"error" => |ptr| std.c.free(@ptrCast(@constCast(ptr))),
            .reply => |ptr| std.c.free(@ptrCast(@constCast(ptr))),
            .key_press => |ptr| std.c.free(@ptrCast(@constCast(ptr))),
            .key_release => |ptr| std.c.free(@ptrCast(@constCast(ptr))),
            .button_press => |ptr| std.c.free(@ptrCast(@constCast(ptr))),
            .button_release => |ptr| std.c.free(@ptrCast(@constCast(ptr))),
            .motion_notify => |ptr| std.c.free(@ptrCast(@constCast(ptr))),
            .enter_notify => |ptr| std.c.free(@ptrCast(@constCast(ptr))),
            .leave_notify => |ptr| std.c.free(@ptrCast(@constCast(ptr))),
            .focus_in => |ptr| std.c.free(@ptrCast(@constCast(ptr))),
            .focus_out => |ptr| std.c.free(@ptrCast(@constCast(ptr))),
            .keymap_notify => |ptr| std.c.free(@ptrCast(@constCast(ptr))),
            .expose => |ptr| std.c.free(@ptrCast(@constCast(ptr))),
            .graphics_exposure => |ptr| std.c.free(@ptrCast(@constCast(ptr))),
            .no_exposure => |ptr| std.c.free(@ptrCast(@constCast(ptr))),
            .visibility_notify => |ptr| std.c.free(@ptrCast(@constCast(ptr))),
            .create_notify => |ptr| std.c.free(@ptrCast(@constCast(ptr))),
            .destroy_notify => |ptr| std.c.free(@ptrCast(@constCast(ptr))),
            .unmap_notify => |ptr| std.c.free(@ptrCast(@constCast(ptr))),
            .map_notify => |ptr| std.c.free(@ptrCast(@constCast(ptr))),
            .map_request => |ptr| std.c.free(@ptrCast(@constCast(ptr))),
            .reparent_notify => |ptr| std.c.free(@ptrCast(@constCast(ptr))),
            .configure_notify => |ptr| std.c.free(@ptrCast(@constCast(ptr))),
            .configure_request => |ptr| std.c.free(@ptrCast(@constCast(ptr))),
            .gravity_notify => |ptr| std.c.free(@ptrCast(@constCast(ptr))),
            .resize_request => |ptr| std.c.free(@ptrCast(@constCast(ptr))),
            .circulate_notify => |ptr| std.c.free(@ptrCast(@constCast(ptr))),
            .circulate_request => |ptr| std.c.free(@ptrCast(@constCast(ptr))),
            .property_notify => |ptr| std.c.free(@ptrCast(@constCast(ptr))),
            .selection_clear => |ptr| std.c.free(@ptrCast(@constCast(ptr))),
            .selection_request => |ptr| std.c.free(@ptrCast(@constCast(ptr))),
            .selection_notify => |ptr| std.c.free(@ptrCast(@constCast(ptr))),
            .colormap_notify => |ptr| std.c.free(@ptrCast(@constCast(ptr))),
            .client_message => |ptr| std.c.free(@ptrCast(@constCast(ptr))),
            .mapping_notify => |ptr| std.c.free(@ptrCast(@constCast(ptr))),
            .ge_generic => |ptr| std.c.free(@ptrCast(@constCast(ptr))),
        }
    }

    pub fn wait(conn: Connection) ?Event {
        // TODO: verify how/when this might be null
        if (xzb.wait_for_event(conn.ptr)) |e| {
            const event_code: EventCode = @enumFromInt(e.response_type);

            return switch (event_code) {
                .@"error", .reply => @panic("unexpected non-event"),
                .key_press => Event{ .key_press = @ptrCast(e) },
                .key_release => Event{ .key_release = @ptrCast(e) },
                .button_press => Event{ .button_press = @ptrCast(e) },
                .button_release => Event{ .button_release = @ptrCast(e) },
                .motion_notify => Event{ .motion_notify = @ptrCast(e) },
                .enter_notify => Event{ .enter_notify = @ptrCast(e) },
                .leave_notify => Event{ .leave_notify = @ptrCast(e) },
                .focus_in => Event{ .focus_in = @ptrCast(e) },
                .focus_out => Event{ .focus_out = @ptrCast(e) },
                .keymap_notify => Event{ .keymap_notify = @ptrCast(e) },
                .expose => Event{ .expose = @ptrCast(e) },
                .graphics_exposure => Event{ .graphics_exposure = @ptrCast(e) },
                .no_exposure => Event{ .no_exposure = @ptrCast(e) },
                .visibility_notify => Event{ .visibility_notify = @ptrCast(e) },
                .create_notify => Event{ .create_notify = @ptrCast(e) },
                .destroy_notify => Event{ .destroy_notify = @ptrCast(e) },
                .unmap_notify => Event{ .unmap_notify = @ptrCast(e) },
                .map_notify => Event{ .map_notify = @ptrCast(e) },
                .map_request => Event{ .map_request = @ptrCast(e) },

                // TODO: advance this comment to note where development is at
                .reparent_notify => Event{ .reparent_notify = @ptrCast(e) },
                .configure_notify => Event{ .configure_notify = @ptrCast(e) },
                .configure_request => Event{ .configure_request = @ptrCast(e) },
                .gravity_notify => Event{ .gravity_notify = @ptrCast(e) },
                .resize_request => Event{ .resize_request = @ptrCast(e) },
                .circulate_notify => Event{ .circulate_notify = @ptrCast(e) },
                .circulate_request => Event{ .circulate_request = @ptrCast(e) },
                .property_notify => Event{ .property_notify = @ptrCast(e) },
                .selection_clear => Event{ .selection_clear = @ptrCast(e) },
                .selection_request => Event{ .selection_request = @ptrCast(e) },
                .selection_notify => Event{ .selection_notify = @ptrCast(e) },
                .colormap_notify => Event{ .colormap_notify = @ptrCast(e) },
                .client_message => Event{ .client_message = @ptrCast(e) },
                .mapping_notify => Event{ .mapping_notify = @ptrCast(e) },
                .ge_generic => Event{ .ge_generic = @ptrCast(e) },
            };
        } else {
            return null;
        }
    }
};

pub const EventCode = enum(u8) {
    /// Error from server.
    @"error" = 0,
    /// Reply to client request.
    reply = 1,
    /// Event sent when keyboard button is pressed.
    key_press = 2,
    /// Event sent when keyboard button is released.
    key_release = 3,
    /// Event sent when pointer button is pressed.
    button_press = 4,
    /// Event sent when pointer button is released.
    button_release = 5,
    /// Event sent when pointer moves.
    motion_notify = 6,
    /// Event sent when pointer enters window.
    enter_notify = 7,
    /// Event sent when pointer leaves window.
    leave_notify = 8,
    /// Event sent when input focus enters window.
    focus_in = 9,
    /// Event sent when input focus leaves window.
    focus_out = 10,
    /// Event sent when keymap has changed upon focus.
    keymap_notify = 11,
    /// Event sent when window contents have been invalidated.
    expose = 12,
    /// Event sent when graphics context regions have been invalidated.
    graphics_exposure = 13,
    /// Event sent when graphics context regions could have been invalidated.
    no_exposure = 14,
    /// Event sent when window visibility has changed.
    visibility_notify = 15,
    /// Event sent when window has been created.
    create_notify = 16,
    /// Event sent when window has been destroyed.
    destroy_notify = 17,
    /// Event sent when window is unmapped.
    unmap_notify = 18,
    /// Event sent when window is mapped.
    map_notify = 19,
    /// Event sent on request to unmap window without override-redirect.
    map_request = 20,
    reparent_notify = 21,
    configure_notify = 22,
    configure_request = 23,
    gravity_notify = 24,
    resize_request = 25,
    circulate_notify = 26,
    circulate_request = 27,
    property_notify = 28,
    selection_clear = 29,
    selection_request = 30,
    selection_notify = 31,
    colormap_notify = 32,
    client_message = 33,
    mapping_notify = 34,
    ge_generic = 35,
};

pub const Flag = enum(Value) {
    disabled = 0,
    enabled = 1,
};

pub const GrabMode = enum(u8) {
    normal = 0,
    grab = 1,
    ungrab = 2,
    while_grabbed = 3,
};

pub const GraphicContext = struct {
    conn: Connection,
    id: Id,

    pub const Options = struct {
        drawable: Id,
        values: Values,
    };

    pub fn create(conn: Connection, options: Options) GraphicContext {
        const id = conn.generateId();

        _ = xzb.create_gc(
            conn.ptr,
            id,
            options.drawable,
            @bitCast(options.values.mask),
            options.values.list,
        );

        return .{ .conn = conn, .id = id };
    }

    pub fn destroy(this: GraphicContext) void {
        // TODO: .destroyWait variant to handle cookie
        _ = xzb.free_gc(this.conn.ptr, this.id);
    }

    pub fn fillValues(buffer: []Value, fields: anytype) Values {
        const T = @TypeOf(fields);
        const mask: xzb.CreateGCMask = comptime blk: {
            var mask: xzb.CreateGCMask = .{};

            if (@hasField(T, "function")) mask.function = true;
            if (@hasField(T, "plane_mask")) mask.plane_mask = true;
            if (@hasField(T, "foreground")) mask.foreground = true;
            if (@hasField(T, "background")) mask.background = true;
            if (@hasField(T, "line_width")) mask.line_width = true;
            if (@hasField(T, "line_style")) mask.line_style = true;
            if (@hasField(T, "cap_style")) mask.cap_style = true;
            if (@hasField(T, "join_style")) mask.join_style = true;
            if (@hasField(T, "fill_style")) mask.fill_style = true;
            if (@hasField(T, "fill_rule")) mask.fill_rule = true;
            if (@hasField(T, "tile")) mask.tile = true;
            if (@hasField(T, "stipple")) mask.stipple = true;
            if (@hasField(T, "tile_stipple_origin_x")) mask.tile_stipple_origin_x = true;
            if (@hasField(T, "tile_stipple_origin_y")) mask.tile_stipple_origin_y = true;
            if (@hasField(T, "font")) mask.font = true;
            if (@hasField(T, "subwindow_mode")) mask.subwindow_mode = true;
            if (@hasField(T, "graphics_exposure")) mask.graphics_exposure = true;
            if (@hasField(T, "clip_origin_x")) mask.clip_origin_x = true;
            if (@hasField(T, "clip_origin_y")) mask.clip_origin_y = true;
            if (@hasField(T, "clip_mask")) mask.clip_mask = true;
            if (@hasField(T, "dash_offset")) mask.dash_offset = true;
            if (@hasField(T, "dash_list")) mask.dash_list = true;
            if (@hasField(T, "arc_mode")) mask.arc_mode = true;

            break :blk mask;
        };

        const len = @popCount(@as(Value, @bitCast(mask)));
        if (len > buffer.len) {
            @panic("provided buffer is too small");
        }

        comptime var i: usize = 0;
        inline for (@typeInfo(xzb.CreateGCMask).@"struct".fields) |field| {
            if (@hasField(T, field.name)) {
                if (comptime std.mem.eql(u8, field.name, "function")) {
                    buffer[i] = @intFromEnum(fields.function);
                    // buffer[i] = @bitCast(fields....);
                } else {
                    buffer[i] = @field(fields, field.name);
                }

                i += 1;
            }
        }

        return .{ .mask = 0, .list = @ptrCast(buffer.ptr) };
    }
};

pub const Gravity = enum(Value) {
    forget = 0,
    north_west = 1,
    north = 2,
    north_east = 3,
    west = 4,
    center = 5,
    east = 6,
    south_west = 7,
    south = 8,
    south_east = 9,
    static = 10,
};

pub const KeyButtonState = packed struct(u16) {
    shift: bool = false,
    lock: bool = false,
    control: bool = false,
    mod_1: bool = false,
    mod_2: bool = false,
    mod_3: bool = false,
    mod_4: bool = false,
    mod_5: bool = false,
    button_1: bool = false,
    button_2: bool = false,
    button_3: bool = false,
    button_4: bool = false,
    button_5: bool = false,
    reserved: u3 = 0,
};

pub const Rectangle = extern struct {
    x: Coord,
    y: Coord,
    width: Length,
    height: Length,
};

pub const Reply = extern struct {
    event_code: EventCode = .reply,
    data: u8 = 0,
    seq: u16,
    len: u32 = 0,
    pad: [24]u8 = [_]u8{0} ** 24,
};

pub const Screen = struct {
    ptr: *xzb.screen_t,

    pub const Iterator = struct {
        iter: xzb.screen_iterator_t,

        pub fn next(this: *Iterator) ?Screen {
            if (this.iter.rem == 0) {
                return null;
            } else {
                const ptr = this.iter.data;
                xzb.screen_next(&this.iter);
                return .{ .ptr = ptr };
            }
        }
    };
};

pub const SelectDetail = enum(u8) {
    ancestor = 0,
    virtual = 1,
    inferior = 2,
    nonlinear = 3,
    nonlinear_virtual = 4,
    pointer = 5,
    pointer_root = 6,
    none = 7,
};

pub const Setup = struct {
    ptr: *const xzb.setup_t,

    pub fn roots(this: Setup) Screen.Iterator {
        return .{ .iter = xzb.setup_roots_iterator(this.ptr) };
    }
};

pub const Values = struct {
    mask: Value = 0,
    list: ?*const anyopaque = null,
};

pub const Visible = enum(u8) {
    unobscured = 0,
    partially_obscured = 1,
    fully_obscured = 2,
};

pub const Window = struct {
    conn: Connection,
    id: Id,

    pub const Options = struct {
        depth: u8 = copy,
        parent: Id,
        x: Coord = 100,
        y: Coord = 100,
        width: Length = 100,
        height: Length = 100,
        border: u16 = 0,
        class: u16 = copy,
        visual: Id = copy,
        values: Values,
    };

    pub fn create(conn: Connection, options: Options) Window {
        const id = conn.generateId();

        _ = xzb.create_window(
            conn.ptr,
            options.depth,
            id,
            options.parent,
            options.x,
            options.y,
            options.width,
            options.height,
            options.border,
            options.class,
            options.visual,
            @bitCast(options.values.mask),
            options.values.list,
        );

        return .{ .conn = conn, .id = id };
    }

    pub fn destroy(this: Window) void {
        // TODO: .destroyWait variant to handle cookie
        _ = xzb.destroy_window(this.conn.ptr, this.id);
    }

    pub fn drawable(this: Window) Drawable {
        // TODO: maybe add graphic context as param to bind this as well
        return .{ .conn = this.conn, .id = this.id };
    }

    pub fn map(this: Window) void {
        // TODO: .mapWait variant to handle cookie
        _ = xzb.map_window(this.conn.ptr, this.id);
    }

    pub fn fillValues(buffer: []Value, fields: anytype) Values {
        const T = @TypeOf(fields);
        const mask: xzb.CreateWindowMask = comptime blk: {
            var mask: xzb.CreateWindowMask = .{};

            if (@hasField(T, "back_pixmap")) mask.back_pixmap = true;
            if (@hasField(T, "back_pixel")) mask.back_pixel = true;
            if (@hasField(T, "border_pixmap")) mask.border_pixmap = true;
            if (@hasField(T, "border_pixel")) mask.border_pixel = true;
            if (@hasField(T, "bit_gravity")) mask.bit_gravity = true;
            if (@hasField(T, "win_gravity")) mask.win_gravity = true;
            if (@hasField(T, "backing_store")) mask.backing_store = true;
            if (@hasField(T, "backing_planes")) mask.backing_planes = true;
            if (@hasField(T, "backing_pixel")) mask.backing_pixel = true;
            if (@hasField(T, "override_redirect")) mask.override_redirect = true;
            if (@hasField(T, "save_under")) mask.save_under = true;
            if (@hasField(T, "event_mask")) mask.event_mask = true;
            if (@hasField(T, "dont_propagate")) mask.dont_propagate = true;
            if (@hasField(T, "colormap")) mask.colormap = true;
            if (@hasField(T, "cursor")) mask.cursor = true;

            break :blk mask;
        };

        const len = @popCount(@as(Value, @bitCast(mask)));
        if (len > buffer.len) {
            @panic("provided buffer is too small");
        }

        comptime var i: usize = 0;
        inline for (@typeInfo(xzb.CreateWindowMask).@"struct".fields) |field| {
            if (@hasField(T, field.name)) {
                if (comptime std.mem.eql(u8, field.name, "bit_gravity")) {
                    buffer[i] = @intFromEnum(fields.bit_gravity);
                } else if (comptime std.mem.eql(u8, field.name, "win_gravity")) {
                    buffer[i] = @intFromEnum(fields.win_gravity);
                } else if (comptime std.mem.eql(u8, field.name, "backing_store")) {
                    buffer[i] = @intFromEnum(fields.backing_store);
                } else if (comptime std.mem.eql(u8, field.name, "override_redirect")) {
                    // TODO: accept bool? Currently expects Flag
                    buffer[i] = @intFromEnum(fields.override_redirect);
                } else if (comptime std.mem.eql(u8, field.name, "save_under")) {
                    // TODO: accept bool? Currently expects Flag
                    buffer[i] = @intFromEnum(fields.save_under);
                } else if (comptime std.mem.eql(u8, field.name, "event_mask")) {
                    buffer[i] = @bitCast(fields.event_mask);
                } else if (comptime std.mem.eql(u8, field.name, "dont_propagate")) {
                    // TODO: accept bool? Currently expects Flag
                    buffer[i] = @intFromEnum(fields.dont_propagate);
                } else {
                    buffer[i] = @field(fields, field.name);
                }

                i += 1;
            }
        }

        return .{ .mask = @bitCast(mask), .list = @ptrCast(buffer.ptr) };
    }
};
