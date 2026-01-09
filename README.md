X Zig Bindings with Types
=========================

Note on differences
-------------------
The xzbt types treat replies and errors as events.  The core X11 libraries
treat these as separate types.

Inits for types are named based on the XCB API.  For example, the XCB function
to initialize a window is xcb_create_window, so the method to initialize a
Window object is Window.create.

Deinits are named based on the init function, NOT the XCB function.  For
example, a graphics context is initialized using GraphicsContext.create.  Even
though the XCB function to cleanup the context is xcb_free_gc, the method to
cleanup a context if GraphicsContext.destroy, NOT GraphicsContext.free.