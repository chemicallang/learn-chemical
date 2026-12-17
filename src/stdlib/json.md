# json: Data Serialization

The `json` module parses and generates JSON data, making it easy to build APIs or save configuration files.

## The `JsonValue` Tree

Parsing produces a `JsonValue`, a variant with these members:

- `Null()`
- `Bool(value : bool)`
- `Number(value : std::string)`: the number's original text
- `String(value : std::string)`
- `Array(values : std::vector<JsonValue>)`
- `Object(values : std::ordered_map<std::string, JsonValue>)`

`Number` keeps the raw text so no precision is lost. Convert it with `std::string.to_i64()` or `.to_double()` when you need a numeric type.

## Parsing JSON

`json::parse` takes a `string_view` and returns `Result<JsonValue, JsonParseError>`.

```ch
import std
import json

var raw : std::string_view = """{"name": "Alice", "age": 25}"""
var result = json::parse(raw)
if(!result.is_ok()) {
    println("parse failed")
    return
}
var Ok(value) = result else return

var compact = json::stringify(&value)
println(`compact=${compact}`)

if(value is JsonValue.Object) {
    var Object(map) = value else return
    var key = std::string("name")
    println(`has name=${map.contains(&key)} fields=${map.size()}`)
}
```

`JsonParseError` carries a byte `pos` and a `message`. `parse_with_limit(text, max_string)` raises the per-string limit (the default is 4 KiB), which matters for embedded base64 payloads.

## Generating JSON

Build a `JsonValue` and serialize it with `stringify` (compact) or `stringify_pretty` (indented):

```ch
var arr = std::vector<JsonValue>()
arr.push(JsonValue.Number(std::string("1")))
arr.push(JsonValue.String(std::string("two")))
arr.push(JsonValue.Bool(true))
var doc = JsonValue.Array(arr)

var compact = json::stringify(&doc)
var pretty = json::stringify_pretty(&doc)
println(`compact=${compact}`)
println(`pretty=${pretty}`)
```

For an object, insert into an `std::ordered_map<std::string, JsonValue>` and wrap it with `JsonValue.Object(map)`.

## Typed Encoding & Decoding

When a struct has `Serializer` / `Deserializer` implementations (the `#json` plugin generates them), use the typed helpers:

- `json::encode<T>(&value) : Result<string, SerializationError>`
- `json::decode<T>(&value) : Result<T, SerializationError>`
- `json::decode_str<T>(text) : Result<T, SerializationError>`
