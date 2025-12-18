const std = @import("std");

// Context structure for x86-64 (System V ABI)
pub const Context = extern struct {
    rip: ?*anyopaque,
    rsp: ?*anyopaque,
    rbx: ?*anyopaque,
    rbp: ?*anyopaque,
    r12: ?*anyopaque,
    r13: ?*anyopaque,
    r14: ?*anyopaque,
    r15: ?*anyopaque,
};

const STACK_SIZE = 4096 * 4; // 16KB Stack

pub const Fiber = struct {
    context: Context,
    stack: []u8,
    data: ?*anyopaque, // Added for Task 3 (Data Passing)

    pub fn init(allocator: std.mem.Allocator, function: *const fn () void, data: ?*anyopaque) !*Fiber {
        const fiber = try allocator.create(Fiber);
        fiber.stack = try allocator.alloc(u8, STACK_SIZE);
        fiber.data = data;

        // Initialize context to 0
        fiber.context = std.mem.zeroes(Context);

        // --- Stack Setup (Sys V ABI Compliance) ---
        // 1. Get the top of the stack (High address)
        const stack_top = @intFromPtr(fiber.stack.ptr) + fiber.stack.len;

        // 2. Account for Red Zone (128 bytes)
        var sp = stack_top - 128;

        // 3. Align stack to 16 bytes
        sp = sp & ~@as(usize, 15);

        // 4. Set RIP (Instruction Pointer) to the function entry
        fiber.context.rip = @constCast(@ptrCast(function));

        // 5. Set RSP (Stack Pointer)
        fiber.context.rsp = @ptrFromInt(sp);

        return fiber;
    }

    pub fn deinit(self: *Fiber, allocator: std.mem.Allocator) void {
        allocator.free(self.stack);
        allocator.destroy(self);
    }
};