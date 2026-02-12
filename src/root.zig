const std = @import("std");
const Allocator = std.mem.Allocator;

pub const xzb = @import("xzb");
pub const xatom = xzb.xatom;
pub const Atom = xzb.atom_t;
pub const Button = xzb.button_t;
pub const Color = u32;
pub const Cookie = c_uint;
pub const Coord = u16;
pub const ErrorCode = xzb.ErrorCode;
pub const EventCode = xzb.EventCode;
pub const EventMask = xzb.EventMask;
pub const Id = xzb.id_t;
pub const Keycode = xzb.keycode_t;
pub const Offset = i16;
pub const PropMode = xzb.PropMode;
pub const Size = u16;
pub const StackMode = xzb.StackMode;
pub const Timestamp = xzb.timestamp_t;
pub const Value = u32;

const copy = xzb.xcb.XCB_COPY_FROM_PARENT;
const none = xzb.xcb.XCB_NONE;

pub const BackingStore = enum(Value) {
    not_useful = 0,
    when_mapped = 1,
    always = 2,
};

pub const ColormapState = enum(u8) {
    uninstalled = 0,
    installed = 1,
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
        if (xzb.flush(this.ptr).failure()) {
            @panic("could not flush connection to X server");
        }
    }

    pub fn generateId(this: Connection) Id {
        return xzb.generate_id(this.ptr);
    }

    pub fn getDefaultScreen(this: Connection) ?Screen {
        return this.getScreen(this.default_screen);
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

    pub fn internAtom(
        this: Connection,
        exists: bool,
        name: []const u8,
    ) Cookie {
        return @bitCast(xzb.intern_atom(this.ptr, exists, name));
    }

    pub fn internAtomReply(
        this: Connection,
        cookie: Cookie,
    ) Atom {
        if (xzb.intern_atom_reply(this.ptr, @bitCast(cookie))) |reply| {
            return reply.atom;
        } else {
            return 0;
        }
    }
};

pub const Drawable = struct {
    conn: Connection,
    id: Id,
    gc: GraphicContext,

    pub fn imageText8(
        this: Drawable,
        x: Offset,
        y: Offset,
        string: []const u8,
    ) void {
        _ = xzb.image_text_8(this.conn.ptr, this.id, this.gc.id, x, y, string);
    }

    pub fn polyFillRectangle(
        this: Drawable,
        rects: []const Rectangle,
    ) void {
        var slice: []const xzb.rectangle_t = undefined;

        slice.ptr = @ptrCast(rects.ptr);
        slice.len = rects.len;

        _ = xzb.poly_fill_rectangle(this.conn.ptr, this.id, this.gc.id, slice);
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
    keymap_notify: *const KeyMapNotify,
    expose: *const Expose,
    graphics_exposure: *const GraphicsExposure,
    no_exposure: *const NoExposure,
    visibility_notify: *const VisibilityNotify,
    create_notify: *const CreateNotify,
    destroy_notify: *const DestroyNotify,
    unmap_notify: *const UnmapNotify,
    map_notify: *const MapNotify,
    map_request: *const MapRequest,
    reparent_notify: *const ReparentNotify,
    configure_notify: *const ConfigureNotify,
    configure_request: *const ConfigureRequest,
    gravity_notify: *const GravityNotify,
    resize_request: *const ResizeRequest,
    circulate_notify: *const Circulate,
    circulate_request: *const Circulate,
    property_notify: *const PropertyNotify,
    selection_clear: *const SelectionClear,
    selection_request: *const SelectionRequest,
    selection_notify: *const SelectionNotify,
    colormap_notify: *const ColormapNotify,
    client_message: *const ClientMessage,
    mapping_notify: *const MappingNotify,
    ge_generic: *const GEGeneric,

    pub const Circulate = extern struct {
        event_code: EventCode,
        data: u8,
        seq: u16,
        event: Id,
        window: Id,
        reserved: [4]u8 = [_]u8{0} ** 4,
        place: Place,
        padding: [15]u8 = [_]u8{0} ** 15,
    };

    pub const ClientMessage = extern struct {
        event_code: EventCode,
        format: u8,
        seq: u16,
        window: Id,
        type: Id,
        data: extern union {
            data8: [20]u8,
            data16: [10]u16,
            data32: [5]u32,
        },
    };

    pub const ColormapNotify = extern struct {
        event_code: EventCode,
        data: u8,
        seq: u16,
        window: Id,
        colormap: Id,
        new: Flag,
        state: ColormapState,
        padding: [18]u8 = [_]u8{0} ** 18,
    };

    pub const ConfigureNotify = extern struct {
        event_code: EventCode,
        data: u8,
        seq: u16,
        event: Id,
        window: Id,
        above_sibling: Id,
        x: Offset,
        y: Offset,
        width: Size,
        height: Size,
        border_width: Size,
        override_redirect: Flag,
        padding: [5]u8 = [_]u8{0} ** 5,
    };

    pub const ConfigureRequest = extern struct {
        event_code: EventCode,
        stack_mode: StackMode,
        seq: u16,
        parent: Id,
        window: Id,
        sibling: Id,
        x: Offset,
        y: Offset,
        width: Size,
        height: Size,
        border_width: Size,
        value_mask: u16,
        padding: [4]u8 = [_]u8{0} ** 4,
    };

    pub const CreateNotify = extern struct {
        event_code: EventCode,
        data: u8,
        seq: u16,
        parent: Id,
        window: Id,
        x: Offset,
        y: Offset,
        width: Size,
        height: Size,
        border: Size,
        override_redirect: Flag,
        padding: [9]u8 = [_]u8{0} ** 9,
    };

    pub const DestroyNotify = extern struct {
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
        event_x: Coord, // TODO: verify event is correct; API calls it simply "x"
        event_y: Coord, // TODO: but relative to Window, which seems to be event
        width: Size,
        height: Size,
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
        event_x: Coord, // TODO: verify event is correct; API calls it simply "x"
        event_y: Coord, // TODO: but relative to Window, which seems to be event
        width: Size,
        height: Size,
        minor_opcode: u16,
        count: u16,
        major_opcode: u8,
        padding: [11]u8 = [_]u8{0} ** 11,
    };

    pub const GravityNotify = extern struct {
        event_code: EventCode,
        data: u8,
        seq: u16,
        event: Id,
        window: Id,
        x: Offset,
        y: Offset,
        padding: [16]u8 = [_]u8{0} ** 16,
    };

    pub const GEGeneric = extern struct {
        event_code: EventCode,
        extension: u8,
        seq: u16,
        length: u32,
        event_type: u16,
        padding: [22]u8 = [_]u8{0} ** 22,
        full_seq: u32,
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
        root_x: Offset,
        root_y: Offset,
        event_x: Offset,
        event_y: Offset,
        state: KeyButtonState,
        same_screen: Flag,
        padding: u8 = 0,
    };

    pub const KeyMapNotify = extern struct {
        event_code: EventCode,
        keys: [31]u8 = [_]u8{0} ** 31,
    };

    pub const MapNotify = extern struct {
        event_code: EventCode,
        data: u8,
        seq: u16,
        event: Id,
        window: Id,
        override_redirect: Flag,
        padding: [19]u8 = [_]u8{0} ** 19,
    };

    pub const MapRequest = extern struct {
        event_code: EventCode,
        data: u8,
        seq: u16,
        parent: Id,
        window: Id,
        padding: [20]u8 = [_]u8{0} ** 20,
    };

    pub const MappingNotify = extern struct {
        event_code: EventCode,
        data: u8,
        seq: u16,
        request: Mapping,
        first_keycode: Keycode,
        count: u8,
        padding: [25]u8 = [_]u8{0} ** 25,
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
        root_x: Offset,
        root_y: Offset,
        event_x: Offset,
        event_y: Offset,
        state: KeyButtonState,
        same_screen: Flag, // TODO: verify order; same_screen appears here in
        mode: GrabMode, // TODO: other structs, but reversed in this one
    };

    pub const PropertyNotify = extern struct {
        event_code: EventCode,
        data: u8,
        seq: u16,
        window: Id,
        atom: Atom,
        time: Timestamp,
        state: PropertyState,
        padding: [15]u8 = [_]u8{0} ** 15,
    };

    pub const ReparentNotify = extern struct {
        event_code: EventCode,
        data: u8,
        seq: u16,
        event: Id,
        window: Id,
        parent: Id,
        x: Offset,
        y: Offset,
        override_redirect: Flag,
        padding: [11]u8 = [_]u8{0} ** 11,
    };

    pub const ResizeRequest = extern struct {
        event_code: EventCode,
        data: u8,
        seq: u16,
        window: Id,
        width: Size,
        height: Size,
        padding: [20]u8 = [_]u8{0} ** 20,
    };

    pub const SelectionClear = extern struct {
        event_code: EventCode,
        data: u8,
        seq: u16,
        time: Timestamp,
        owner: Id,
        selection: Atom,
        padding: [16]u8 = [_]u8{0} ** 16,
    };

    pub const SelectionNotify = extern struct {
        event_code: EventCode,
        data: u8,
        seq: u16,
        time: Timestamp,
        requestor: Id,
        selection: Atom,
        target: Atom,
        property: Atom,
        padding: [8]u8 = [_]u8{0} ** 8,
    };

    pub const SelectionRequest = extern struct {
        event_code: EventCode,
        data: u8,
        seq: u16,
        time: Timestamp,
        owner: Id,
        requestor: Id,
        selection: Atom,
        target: Atom,
        property: Atom,
        padding: [4]u8 = [_]u8{0} ** 4,
    };

    pub const UnmapNotify = extern struct {
        event_code: EventCode,
        data: u8,
        seq: u16,
        event: Id,
        window: Id,
        from_configure: Flag,
        padding: [19]u8 = [_]u8{0} ** 19,
    };

    pub const VisibilityNotify = extern struct {
        event_code: EventCode,
        data: u8,
        seq: u16,
        window: Id,
        state: Visible,
        padding: [23]u8 = [_]u8{0} ** 23,
    };

    pub fn fromX11Event(evt: *xzb.generic_event_t) Event {
        // TODO: gracefully fail on invalid event code
        // TODO: response_type should be u7, with client send bit as u1
        const int_code: u8 = evt.response_type & ~@as(u8, 0x80);
        const event_code: EventCode = @enumFromInt(int_code);

        return switch (event_code) {
            .@"error", .reply => @panic("unexpected non-event"),
            .key_press => Event{ .key_press = @ptrCast(evt) },
            .key_release => Event{ .key_release = @ptrCast(evt) },
            .button_press => Event{ .button_press = @ptrCast(evt) },
            .button_release => Event{ .button_release = @ptrCast(evt) },
            .motion_notify => Event{ .motion_notify = @ptrCast(evt) },
            .enter_notify => Event{ .enter_notify = @ptrCast(evt) },
            .leave_notify => Event{ .leave_notify = @ptrCast(evt) },
            .focus_in => Event{ .focus_in = @ptrCast(evt) },
            .focus_out => Event{ .focus_out = @ptrCast(evt) },
            .keymap_notify => Event{ .keymap_notify = @ptrCast(evt) },
            .expose => Event{ .expose = @ptrCast(evt) },
            .graphics_exposure => Event{ .graphics_exposure = @ptrCast(evt) },
            .no_exposure => Event{ .no_exposure = @ptrCast(evt) },
            .visibility_notify => Event{ .visibility_notify = @ptrCast(evt) },
            .create_notify => Event{ .create_notify = @ptrCast(evt) },
            .destroy_notify => Event{ .destroy_notify = @ptrCast(evt) },
            .unmap_notify => Event{ .unmap_notify = @ptrCast(evt) },
            .map_notify => Event{ .map_notify = @ptrCast(evt) },
            .map_request => Event{ .map_request = @ptrCast(evt) },
            .reparent_notify => Event{ .reparent_notify = @ptrCast(evt) },
            .configure_notify => Event{ .configure_notify = @ptrCast(evt) },
            .configure_request => Event{ .configure_request = @ptrCast(evt) },
            .gravity_notify => Event{ .gravity_notify = @ptrCast(evt) },
            .resize_request => Event{ .resize_request = @ptrCast(evt) },
            .circulate_notify => Event{ .circulate_notify = @ptrCast(evt) },
            .circulate_request => Event{ .circulate_request = @ptrCast(evt) },
            .property_notify => Event{ .property_notify = @ptrCast(evt) },
            .selection_clear => Event{ .selection_clear = @ptrCast(evt) },
            .selection_request => Event{ .selection_request = @ptrCast(evt) },
            .selection_notify => Event{ .selection_notify = @ptrCast(evt) },
            .colormap_notify => Event{ .colormap_notify = @ptrCast(evt) },
            .client_message => Event{ .client_message = @ptrCast(evt) },
            .mapping_notify => Event{ .mapping_notify = @ptrCast(evt) },
            .ge_generic => Event{ .ge_generic = @ptrCast(evt) },
        };
    }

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

    pub fn poll(conn: Connection) ?Event {
        if (xzb.poll_for_event(conn.ptr)) |evt| {
            return Event.fromX11Event(evt);
        } else {
            return null;
        }
    }

    pub fn wait(conn: Connection) ?Event {
        // TODO: handle null, which indicates I/O error between client/server
        if (xzb.wait_for_event(conn.ptr)) |evt| {
            return Event.fromX11Event(evt);
        } else {
            return null;
        }
    }
};

pub const Flag = enum(Value) {
    disabled = 0,
    enabled = 1,
};

pub const Font = struct {
    id: Id,

    pub fn open(conn: Connection, name: []const u8) Font {
        const id = conn.generateId();

        _ = xzb.open_font(conn.ptr, id, name);

        return .{ .id = id };
    }

    pub fn close(this: Font, conn: Connection) void {
        // TODO: .closeWait variant to handle cookie
        _ = xzb.close_font(conn.ptr, this.id);
    }
};

pub const GrabMode = enum(u8) {
    normal = 0,
    grab = 1,
    ungrab = 2,
    while_grabbed = 3,
};

pub const GraphicContext = struct {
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

        return .{ .id = id };
    }

    pub fn destroy(this: GraphicContext, conn: Connection) void {
        // TODO: .destroyWait variant to handle cookie
        _ = xzb.free_gc(conn.ptr, this.id);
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
            if (@hasField(T, "graphics_exposures")) mask.graphics_exposures = true;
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
                } else if (comptime std.mem.eql(u8, field.name, "graphics_exposures")) {
                    buffer[i] = @intFromBool(fields.graphics_exposures);
                } else {
                    buffer[i] = @field(fields, field.name);
                }

                i += 1;
            }
        }

        return .{ .mask = @bitCast(mask), .list = @ptrCast(buffer.ptr) };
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

pub const Mapping = enum(u8) {
    modifier = 0,
    keyboard = 1,
    pointer = 2,
};

pub const Place = enum(u8) {
    on_top = 0,
    on_bottom = 1,
};

pub const PropertyState = enum(u8) {
    new_value = 0,
    delete = 1,
};

pub const Rectangle = extern struct {
    x: Offset,
    y: Offset,
    width: Size,
    height: Size,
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
    id: Id,

    pub const Options = struct {
        depth: u8 = copy,
        parent: Id,
        x: Offset = 0,
        y: Offset = 0,
        width: Size = 100,
        height: Size = 100,
        border: Size = 0,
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

        return .{ .id = id };
    }

    pub fn destroy(this: Window, conn: Connection) void {
        // TODO: .destroyWait variant to handle cookie
        _ = xzb.destroy_window(conn.ptr, this.id);
    }

    pub fn changeProperty(
        this: Window,
        conn: Connection,
        mode: PropMode,
        property: Atom,
        @"type": Atom,
        T: type,
        data: []const T,
    ) void {
        // TODO: .changePropertyWait variant to handle cookie
        _ = xzb.change_property(
            conn.ptr,
            mode,
            this.id,
            property,
            @"type",
            T,
            data,
        );
    }

    pub fn drawable(
        this: Window,
        conn: Connection,
        gc: GraphicContext,
    ) Drawable {
        return .{ .conn = conn, .id = this.id, .gc = gc };
    }

    pub fn map(this: Window, conn: Connection) void {
        // TODO: .mapWait variant to handle cookie
        _ = xzb.map_window(conn.ptr, this.id);
    }

    pub fn unmap(this: Window, conn: Connection) void {
        // TODO: .unmapWait variant to handle cookie
        _ = xzb.unmap_window(conn.ptr, this.id);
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
