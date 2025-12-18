const std = @import("std");
const Scheduler = @import("scheduler.zig").Scheduler;

// ============================================================================
// GLOBAL API (Assignment Requirements)
// ============================================================================

var gpa = std.heap.GeneralPurposeAllocator(.{}){};
var global_allocator = gpa.allocator();
var s: Scheduler = undefined;

pub fn init_scheduler() void {
    s = Scheduler.init(global_allocator);
}

pub fn deinit_scheduler() void {
    s.deinit();
    _ = gpa.deinit();
}

// Create a new fiber
pub fn spawn(function: *const fn () void, data: ?*anyopaque) void {
    s.spawn(function, data) catch {
        std.debug.print("Error: Failed to spawn fiber\n", .{});
    };
}

// Run the scheduler
pub fn do_it() void {
    s.do_it();
}

// Exit the current fiber
pub fn fiber_exit() void {
    s.fiber_exit();
}

// Yield control (Task 3)
pub fn yield() void {
    s.yield() catch {
        std.debug.print("Error: Failed to yield\n", .{});
    };
}

// Get shared data (Task 3)
pub fn get_data() ?*anyopaque {
    return s.get_data();
}


// Fiber function 1: Increment data and yield
fn func1() void {
    std.debug.print("Fiber 1: Starting. Reading data...\n", .{});

    const raw_ptr = get_data();
    if (raw_ptr) |ptr| {
        // Cast from *void to *i32 with alignment handling
        const int_ptr = @as(*i32, @ptrCast(@alignCast(ptr)));
        std.debug.print("Fiber 1: Old value is {}. Incrementing by 1...\n", .{int_ptr.*});
        int_ptr.* += 1;
    }

    std.debug.print("Fiber 1: Yielding...\n", .{});
    yield(); // Yield execution to allow Fiber 2 to run

    std.debug.print("Fiber 1: Resumed. Finished.\n", .{});
    fiber_exit();
}

// Fiber function 2: Read the modified data
fn func2() void {
    std.debug.print("Fiber 2: Starting.\n", .{});

    const raw_ptr = get_data();
    if (raw_ptr) |ptr| {
        const int_ptr = @as(*i32, @ptrCast(@alignCast(ptr)));
        std.debug.print("Fiber 2: Read value is {} (Expected 43).\n", .{int_ptr.*});
    }

    std.debug.print("Fiber 2: Finished.\n", .{});
    fiber_exit();
}

pub fn main() !void {
    std.debug.print("--- PROGRAM START ---\n", .{});

    init_scheduler();
    defer deinit_scheduler();

    // Shared Data Variable
    var shared_data: i32 = 42;

    // Spawn 2 fibers, passing the address of shared_data
    spawn(func1, &shared_data);
    spawn(func2, &shared_data);

    // Start the Scheduler
    do_it();

    std.debug.print("--- PROGRAM END ---\n", .{});
    std.debug.print("Final value: {}\n", .{shared_data});
}