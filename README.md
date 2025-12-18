Student Name: Bui Minh Huan
Student ID: 23085494
Module Code: UUFCFWR-15-3
Development Environment: Ubuntu 10/11 (x86_64)
Compiler: Zig 0.15.2

# Zig Fiber Scheduler Assignment

## 📝 Summary

This repository contains the complete implementation of a **Cooperative Fiber Scheduler** in Zig (version 0.15.2). I have successfully completed all the requirements set forth in the assignment, creating a runtime that manages user-mode threads (fibers), handles context switching via x86-64 assembly, and supports advanced features like data passing and yielding.

The project demonstrates a deep understanding of low-level stack management, the System V ABI, and the Zig build system.

## ✅ Completion Checklist

Below is the status of the tasks required by the assignment:

| Task ID | Description | Status | Comparison |
| :--- | :--- | :---: | :--- |
| **Task 1** | **Fiber Abstraction:** Define `Context` struct, `Fiber` struct, and implement stack allocation (16-byte aligned). | ✅ **Done** | Implements `context.s` integration. |
| **Task 2** | **The Scheduler:** Implement a Round-Robin scheduler, `spawn` function, and the main `do_it` loop. | ✅ **Done** | Uses `std.ArrayListUnmanaged`. |
| **Task 3** | **Advanced Features:** Implement `get_data()` for argument passing and `yield()` for cooperative multitasking. | ✅ **Done** | Enables shared state modification. |
| **Bonus** | **Crash Fix:** Implement "Deferred Deallocation" to prevent fibers from freeing their own stack while running. | ✅ **Done** | Fixes `General Protection Fault`. |

---

## 🔍 Task Details & Implementation

Task 1: Fiber & Context Implementation

The goal was to wrap the low-level assembly functions (`get_context`, `set_context`, `swap_context`) into a high-level Zig structure.

* **Challenge:** Setting up the stack correctly according to the **x86-64 System V ABI**. The stack pointer (`rsp`) must be 16-byte aligned, and we must account for the "Red Zone" (128 bytes).

**Key Implementation Code (`src/fiber.zig`):**

Calculating the initial Stack Pointer (RSP)
const stack_top = @intFromPtr(fiber.stack.ptr) + fiber.stack.len;
var sp = stack_top - 128; // Red Zone
sp = sp & ~@as(usize, 15); // 16-byte alignment

Point RIP to the function entry
fiber.context.rip = @constCast(@ptrCast(function));
fiber.context.rsp = @ptrFromInt(sp);

Task 2: The Scheduler Logic
I implemented a Scheduler struct that holds a queue of fibers. I updated the code to work with Zig 0.15.2 by using std.ArrayListUnmanaged and manually managing the allocator.

Logic: The scheduler picks the first fiber in the queue and jumps to it using set_context. When a fiber finishes (fiber_exit), control returns to the scheduler.

Task 3: Data Passing & Yielding
This task required two major features:

get_data(): Allows passing a void* argument to the fiber during spawn.

yield(): Allows a fiber to pause execution, go to the back of the queue, and let others run.

 ```
 pub fn yield(self: *Scheduler) !void {
    if (self.current_fiber) |fiber| {
        // 1. Re-queue the current fiber
        try self.fibers.append(self.allocator, fiber);
        // 2. Magic: Save current state -> Switch to Scheduler state
        swap_context(&fiber.context, &self.context);
    }
 }
```

💡 Lessons Learned
Through this assignment, I have learned valuable systems programming concepts:

Stack Management is Dangerous: One of the biggest bugs I encountered was a "General Protection Exception". This happened because a fiber tried to free its own stack memory while it was still running on it. I learned to implement Deferred Deallocation (letting the Scheduler clean up the dead fiber) to solve this.

ABI Compliance: "It works on my machine" isn't enough. Respecting the 16-byte stack alignment and Red Zone is crucial for x86-64 stability.

Zig 0.15 Evolution: Working with the latest Zig version taught me about the strict build system (root_module vs root_source_file) and explicit allocator management (ArrayListUnmanaged).

The Magic of Assembly: Writing the bridge between high-level Zig code and low-level Assembly (context.s) demystified how function calls and returns actually work at the hardware level.

🚀 How to Run:  

```bash zig build run```

Result
![Result](image.png)
