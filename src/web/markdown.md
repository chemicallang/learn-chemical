# Markdown Integration

Chemical lets you write content using Markdown directly inside your source files with the `#md` macro. This is useful for blogs, documentation, or any text-heavy section.

## Using `#md`

Everything between `#md` and `#endmd` is converted to HTML at compile time. Unlike the other macros, `#md` does not use braces (they would collide with Markdown content); it uses a C-preprocessor-like start/end marker instead.

````ch
public func render_doc(page : &mut HtmlPage) {
    #md

# This is a Header

You can use **bold**, *italic*, or [links](https://chemical-lang.org).

- List items
- Work as expected

```ch
// Code blocks are also supported!
func hello() { printf("hi"); }
```

#endmd
}
````

Keep fenced code blocks at the start of a line. Up to three spaces of indentation still work as a fence; four or more make the block an indented code block instead, which swallows the closing fence and the paragraph after it.

## Interpolation in Markdown

Use `${}` to inject Chemical values into your Markdown before it is converted to HTML:

```ch
public func render_version(page : &mut HtmlPage, current_version : *char) {
    #md

The current version of our library is **${current_version}**.

#endmd
}
```

> [!NOTE]
> `#md` interpolation currently handles `*char` values correctly. `std::string` and `std::string_view` can render incorrectly, so pass a `*char` (for example `.data()`) until that is fixed.

To use `#md`, import the `md_cbi` module in your project. It handles the transformation from Markdown syntax to HTML tags.

---
