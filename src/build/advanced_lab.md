# Advanced Build Patterns

Once a project outgrows a single `chemical.mod`, `build.lab` lets you compose
builds out of smaller pieces, mix in C code, and react to command-line flags.

## Multi-module orchestration

A `build.lab` can import other build scripts and modules, then wire their
modules into one job. Each imported script still returns a `*mut Module`.

```ch
import lab
import std
import "@cstd/build.lab" as cstdMod
import "@std/build.lab" as stdMod
import "./lib/build.lab" as libMod

public func build(ctx : *mut AppBuildContext) : *mut LabJob {
    unsafe {
        const job = ctx.build_exe(std::string_view("my_app"))

        var cstd_module = cstdMod.build(ctx, job)
        var std_module = stdMod.build(ctx, job)
        var lib_module = libMod.build(ctx, job)

        const depsArr = [cstd_module, std_module, lib_module]
        var dependencies = std::span<*mut Module>(depsArr)
        var src = lab::rel_path_to("app/src")
        const main_mod = ctx.directory_app_module(std::string_view(""), std::string_view("main"), src.to_view(), dependencies)
        ctx.add_module(job, main_mod)
        return job
    }
}
```

Dependencies are explicit: a module only sees `std`, `cstd`, or `lib` symbols
because those modules are in its dependency span.

## C/C++ interoperability

`ctx.c_file_module` and `ctx.cpp_file_module` create a module from a native
source file. They do not attach it to a job: add the returned module with
`ctx.add_module`. Declare the functions you call on the Chemical side with
`@extern`, because the compiler does not read the C file.

_src/logic.c_

```c
int my_c_sum(int a, int b) {
    return a + b;
}
```

_src/main.ch_

```ch
@extern
public func my_c_sum(a : int, b : int) : int

public func main(argc : int, argv : *mut *mut char) : int {
    unsafe { printf("sum = %d\n", my_c_sum(2, 3)) }
    return 0
}
```

_build.lab_

```ch
import lab
import std
import "@cstd/build.lab" as cstdMod
import "@std/build.lab" as stdMod

public func build(ctx : *mut AppBuildContext) : *mut LabJob {
    unsafe {
        const exe_job = ctx.build_exe(std::string_view("my_app"))
        var cstd_module = cstdMod.build(ctx, exe_job)
        var std_module = stdMod.build(ctx, exe_job)

        const depsArr = [cstd_module, std_module]
        var dependencies = std::span<*mut Module>(depsArr)
        var src = lab::rel_path_to("src")
        const main_mod = ctx.directory_app_module(std::string_view(""), std::string_view("main"), src.to_view(), dependencies)
        ctx.add_module(exe_job, main_mod)

        const no_deps : []*mut Module = []
        var c_path = lab::rel_path_to("src/logic.c")
        const c_mod = ctx.c_file_module(std::string_view(""), std::string_view("my_c_logic"), c_path.to_view(), no_deps)
        ctx.add_module(exe_job, c_mod)
        return exe_job
    }
}
```

For a whole C library, `chemical.mod` has shorter forms: `link c "file.c"`,
`include "dir"`, and `link "name"`.

## Custom CLI arguments

Arguments prefixed with `--arg-` are passed to the build script:

```bash
chemical build.lab --arg-target wasm
```

```ch
if(ctx.has_arg(std::string_view("target"))) {
    printf("target = %s\n", ctx.get_arg(std::string_view("target")).data())
}
```

Use a space between the flag and its value (`--arg-target wasm`). A bare
`--arg-target` is treated as the value `true`.

## Compile-time definitions

`ctx.define` sets a definition for a job; source code reads it with `defined`:

```ch
ctx.define(job, "EXPERIMENTAL_FEATURE")
```

```ch
comptime if(defined("EXPERIMENTAL_FEATURE")) {
    // only compiled when the definition is set
}
```

Definitions are per job, so two jobs in one build can be configured
differently.

## Choosing a job type

| Need | Job |
| :--- | :--- |
| Normal executable | `ctx.build_exe(name)` |
| Run immediately through the JIT | `ctx.run_jit_exe(name)` |
| Shared library | `ctx.build_dynamic_lib(name)` |
| Interpret `main` instead of compiling | `ctx.build_interpretation(name)` |
| Compiler plugin | `ctx.build_cbi(name)` |
| Emit C for a module | `ctx.translate_to_c(name, output)` |

`ctx.put_job_before(new_job, job)` orders jobs, which is how a compiler plugin
is made to run before the job that consumes it.
