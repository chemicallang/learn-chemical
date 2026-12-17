# concurrency: Multi-threading

Chemical's concurrency primitives live in `std`, under the `std::thread` and `std::concurrent` namespaces. (The separate `async` library adds coroutines on top.)

## Thread Management

The safe way to run work on another thread is `std::thread.spawn_closure`, which returns a `JoinHandle<T>`:

```ch
import std

public func main() {
    var handle = std::thread.spawn_closure(||() => 6 * 7)
    var answer = handle.join()
    println(`answer=${answer}`)
}
```

`spawn_closure` requires every captured value to be `Send + 'static`. `join()` waits for the worker and returns its result. For a task that returns nothing, `spawn_void_closure` returns a `std::concurrent::Thread`:

```ch
var t = std::thread.spawn_void_closure(||() => { println("worker") })
t.join()
```

The lower-level `std::concurrent.spawn` takes a `(arg : *void) => *void` function and a raw argument, and is `unsafe`; prefer the closure forms. Scoped variants (`scoped_spawn_closure`, `scoped_run`) join their workers before returning, so they may borrow stack values.

## ThreadPool

A `ThreadPool` keeps worker threads alive and hands them tasks, avoiding the cost of creating a thread per job.

### Creating a Pool

```ch
var pool = std::concurrent::create_pool(4u)  // 4 worker threads
```

`try_create_pool` returns a `Result` instead of panicking.

### Submitting Tasks

`submit_fn` runs a function and returns a `Future<T>`; `submit_void_fn` is fire-and-forget.

```ch
func return_42() : int {
    return 42
}

func background() {
    println("background task done")
}

public func main() {
    var pool = std::concurrent::create_pool(2u)

    var future = pool.submit_fn<int>(return_42)
    var result = future.get()
    println(`result=${result}`)

    pool.submit_void_fn(background)
}
```

`future.get()` waits for completion and moves the result out. The `unsafe` `submit` / `submit_void` methods accept arbitrary `std::function` values, including capturing closures.

## Futures and Promises

A **Promise** is the write end (the producer stores a value) and a **Future** is the read end (the consumer waits for it). The thread pool creates the pair for you; manual use is for custom synchronization.

## Utilities

- `hardware_threads() : usize`: Number of logical processors.
- `sleep_ms(ms : ulong)`: Pauses the current thread.

```ch
var cores = std::concurrent::hardware_threads()
println(`System has ${cores} cores`)
std::concurrent::sleep_ms(10u)
```

## Synchronization

Shared state is protected by `std::Mutex<T>`, `std::Condvar`, `std::RwLock` and the atomics in the `atomic` module. A guard unlocks the mutex when it is destroyed.

```ch
var m = std::new_mutex(0)
{
    var guard = m.lock()
    var value = guard.get()
    *value = *value + 1
    println(`value=${*value}`)
}   // guard unlocks here
```

For a raw `std::mutex`, `std::lock_guard` provides the same RAII behavior.

> [!TIP]
> Use a `ThreadPool` for CPU-bound tasks and keep the main thread free for I/O.
