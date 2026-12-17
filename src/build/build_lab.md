# Writing build.lab

`build.lab` files are the executable recipes for a project. They are written in
Chemical and have access to the build API through the `lab` module.

## File structure

A `build.lab` starts with imports. Unlike a normal `.ch` file, it may import
other build scripts and modules:

```ch
import lab
import std
import "@std/build.lab" as stdMod
import "./lib/build.lab" as libMod
import "./app/chemical.mod" as appMod
```

- A bare name (`std`) imports a bundled library.
- A quoted path imports a local `build.lab` or `chemical.mod`, or a package
  script such as `"@std/build.lab"`.
- `as <name>` gives the imported `build` function a name you can call.

## Two build functions

The call site decides how the file is used, not its signature: a root script is
called as `build(ctx)`, an imported one as `build(ctx, job)`. Keep the signature
exact; a mismatch is undefined behavior.

```ch
// Root script: returns the job the compiler runs.
public func build(ctx : *mut AppBuildContext) : *mut LabJob

// Imported module: returns a module for the caller's job.
public func build(ctx : *mut BuildContext, user_job : *mut LabJob) : *mut Module
```

Raw-pointer calls (and therefore most of the build API) need an `unsafe { }`
block.

## Modules and build scripts are symmetrical

- A `build.lab` can import a module that contains a `chemical.mod`.
- A `chemical.mod` can import a directory that contains a `build.lab`; the build
  script is executed to resolve that module.

Both directions are supported. A directory imported this way must contain one of
the two files.

## Relative paths

`lab::rel_path_to(path)` resolves a path relative to the `build.lab` that calls
it, so the script works no matter which directory the compiler is started from:

```ch
var src = lab::rel_path_to("src")
ctx.add_path(mod, src.to_view())
```

`lab::get_my_path()` returns the path of the current script and
`lab::curr_dir()` returns its directory.

## Creating a module

This library-style `build.lab` creates one module from `src` with `std` and
`cstd` as dependencies:

```ch
import lab
import std
import "@cstd/build.lab" as cstdMod
import "@std/build.lab" as stdMod

public func build(ctx : *mut BuildContext, user_job : *mut LabJob) : *mut Module {
    unsafe {
        var cstd_module = cstdMod.build(ctx, user_job)
        var std_module = stdMod.build(ctx, user_job)
        const depsArr = [cstd_module, std_module]
        var dependencies = std::span<*mut Module>(depsArr)
        var src = lab::rel_path_to("src")
        return ctx.chemical_dir_module(std::string_view(""), std::string_view("mylib"), src.to_view(), dependencies)
    }
}
```

Dependencies are a `std::span<*mut Module>`. Useful module constructors from
`lab::raw`:

| Function | Creates |
| :--- | :--- |
| `ctx.chemical_dir_module(scope, name, path, deps)` | A directory module (library) |
| `ctx.directory_app_module(scope, name, path, deps)` | A directory module (application, `main` not mangled) |
| `ctx.c_file_module(scope, name, path, deps)` | A C source file |
| `ctx.cpp_file_module(scope, name, path, deps)` | A C++ source file |
| `ctx.empty_module(scope, name)` | An empty module |

## Jobs and targets

| Call | Job |
| :--- | :--- |
| `ctx.build_exe(name)` | Executable |
| `ctx.run_jit_exe(name)` | Compile and run immediately with the JIT |
| `ctx.build_dynamic_lib(name)` | Dynamic library |
| `ctx.build_interpretation(name)` | Interpret `main` instead of compiling it |
| `ctx.build_cbi(name)` | Compiler plugin (CBI) |
| `ctx.translate_to_c(name, output)` | Translate a module to C |

Attach work to a job with `ctx.add_module(job, module)` or
`ctx.add_dependency(job, module, null)`. `ctx.put_job_before(new_job, job)` orders
one job before another (used to run a plugin before the job that needs it).

## Definitions and arguments

`ctx.define(job, name)` sets a compile-time definition for a job. Command-line
`--arg-<name>` values are available through `ctx.has_arg` / `ctx.get_arg`.

```ch
import lab
import std
import "./app/chemical.mod" as appMod

public func build(ctx : *mut AppBuildContext) : *mut LabJob {
    unsafe {
        const job = ctx.build_exe(std::string_view("my_app"))
        ctx.add_module(job, appMod.build(ctx, job))

        ctx.define(job, "DEBUG_LOGS")
        if(ctx.has_arg(std::string_view("verbose_build"))) {
            printf("verbose_build = %s\n", ctx.get_arg(std::string_view("verbose_build")).data())
        }
        return job
    }
}
```

Pass the argument with a space:

```bash
chemical build.lab --arg-verbose_build yes -o my_app.exe
```

Inside source code, a definition is tested at compile time with `defined`:

```ch
comptime if(defined("DEBUG_LOGS")) {
    unsafe { printf("debug logs enabled\n") }
}
```

## Running commands

`lab::run(command)` runs a shell command and returns
`std::Result<string, LabError>` with its output:

```ch
const result = lab::run("echo hello")
if(result is std::Result.Ok) {
    var Ok(text) = result else unreachable
    printf("%s", text.data())
}
```

Other `lab` helpers: `rel_path_to`, `get_my_path`, and `curr_dir`. The
`BuildContext` also has path helpers such as
`ctx.build_job_dir_path(name)` and
`ctx.build_mod_file_path(job.getName(), scope, module, file)`.
