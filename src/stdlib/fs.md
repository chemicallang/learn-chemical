# fs: File System

The `fs` module provides cross-platform file and directory operations. Paths are `path::Path` values, so a program usually imports both `fs` and `path`.

## Reading and Writing Files

```ch
import std
import fs
import path

var file = path::Path.new("/tmp/example/config.txt")
var text = std::string("Important information")
var written = fs::write(&file, text.as_bytes())

var content = fs::read_to_string(&file)
if(content.is_ok()) {
    var Ok(s) = content else return
    println(`Read ${s.size()} bytes: ${s}`)
}
```

- `fs::read(&path) : Result<vector<u8>, FsError>` reads raw bytes.
- `fs::read_to_string(&path) : Result<string, FsError>` validates the bytes as UTF-8.
- `fs::write(&path, data : &[u8]) : Result<UnitTy, FsError>` creates or truncates the file.

## Directory Management

```ch
var dir = path::Path.new("/tmp/example")
var made = fs::create_dir(&dir)       // fails if it already exists
var made_all = fs::create_dir_all(&dir)

var removed = fs::remove_dir(&dir)    // only succeeds when empty
var removed_all = fs::remove_dir_all(&dir)
```

Related operations: `fs::remove_file`, `fs::copy_file`, `fs::copy_directory` and `fs::move_path`.

## Path Manipulation

`path::Path` is a borrowed path; `path::PathBuf` owns its buffer.

```ch
var full = path::PathBuf.from("/home").join(&path::Path.new("user/documents"))
println(`joined=${full.as_string()}`)

var name = full.file_name()   // Option<Path>
var parent = full.parent()    // Option<Path>
var ext = full.extension()    // Option<Path>
```

## Checking Existence

```ch
var file = path::Path.new("/tmp/example/config.txt")
var dir = path::Path.new("/tmp/example")

if(fs::exists(&file)) {
    println("File found!")
}

if(fs::is_dir(&dir)) {
    println("Source directory exists.")
}
```

`fs::is_file` is the file counterpart. `fs::metadata(&path)` returns a `Metadata` with `is_file`, `is_dir`, `is_symlink`, `len`, timestamps and permissions.

## Listing a Directory

```ch
var dir = path::Path.new("/tmp/example")
var made = fs::create_dir_all(&dir)

var entries = fs::read_dir(&dir)
if(entries.is_ok()) {
    var Ok(list) = entries else return
    var i : size_t = 0
    while(i < list.size()) {
        var entry = list.get(i)
        if(entry.is_some()) {
            var Some(e) = entry else return
            println(`entry ${e.file_name()} is_dir=${e.is_dir()}`)
        }
        i = i + 1
    }
}
```

Each `DirEntry` has `path()`, `file_name()`, `is_dir()` and `metadata()`.

## Errors

Most fallible calls return `std::Result<..., fs::FsError>`. The `File` methods that implement the I/O traits (`read`, `write`, `flush`, `seek`) return `std::io::IoError` instead. `FsError` is a variant with `NotFound()`, `AlreadyExists()`, `PermissionDenied()`, `InvalidInput()`, `NotADirectory()`, `IsADirectory()`, `WouldBlock()`, `PathTooLong()`, `Unsupported()`, `OutOfMemory()`, `Other(msg)` and `Io(code, message)`. Call `message()` to get a printable `std::string`.
