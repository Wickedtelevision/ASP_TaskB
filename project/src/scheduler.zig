const std = @import("std");
const fiber_mod = @import("fiber.zig");
const Fiber = fiber_mod.Fiber;
const Context = fiber_mod.Context;

extern fn get_context(c: *Context) callconv(.c) c_int;
extern fn set_context(c: *Context) callconv(.c) void;
extern fn swap_context(out_c: *Context, in_c: *Context) callconv(.c) void;

pub const Scheduler = struct {
    fibers: std.ArrayListUnmanaged(*Fiber),
    context: Context,
    current_fiber: ?*Fiber,
    
    completed_fiber: ?*Fiber, 
    
    allocator: std.mem.Allocator,

    pub fn init(allocator: std.mem.Allocator) Scheduler {
        return Scheduler{
            .fibers = .{},
            .context = std.mem.zeroes(Context),
            .current_fiber = null,
            .completed_fiber = null,
            .allocator = allocator,
        };
    }

    pub fn deinit(self: *Scheduler) void {
        for (self.fibers.items) |fiber| {
            fiber.deinit(self.allocator);
        }
        self.fibers.deinit(self.allocator);
        
        if (self.completed_fiber) |fiber| {
            fiber.deinit(self.allocator);
        }
    }

    pub fn spawn(self: *Scheduler, function: *const fn () void, data: ?*anyopaque) !void {
        const fiber = try Fiber.init(self.allocator, function, data);
        try self.fibers.append(self.allocator, fiber);
    }

    pub fn do_it(self: *Scheduler) void {
        _ = get_context(&self.context);

        if (self.completed_fiber) |dead_fiber| {
            dead_fiber.deinit(self.allocator);
            self.completed_fiber = null;
        }

        // Logic Round Robin
        if (self.fibers.items.len > 0) {
            const fiber = self.fibers.orderedRemove(0);
            self.current_fiber = fiber;
            
            set_context(&fiber.context);
        }
    }

    pub fn fiber_exit(self: *Scheduler) void {
        if (self.current_fiber) |fiber| {
            self.completed_fiber = fiber;
            self.current_fiber = null;
        }
        set_context(&self.context);
    }

    pub fn yield(self: *Scheduler) !void {
        if (self.current_fiber) |fiber| {
            try self.fibers.append(self.allocator, fiber);

            swap_context(&fiber.context, &self.context);
        }
    }

    pub fn get_data(self: *Scheduler) ?*anyopaque {
        if (self.current_fiber) |fiber| {
            return fiber.data;
        }
        return null;
    }
};