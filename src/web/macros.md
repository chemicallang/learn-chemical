# CBI Macros & Scopes

Chemical uses macros to bridge systems programming and web development. To use these macros, you must first configure your project dependencies and understand where each macro can be placed.

## Configuration

Before using any macro, import the corresponding module in your `chemical.mod` file. These modules provide the bridge logic for the compiler to process the special `#` blocks.

```ch
// chemical.mod
application my_website
source "src"
import std
import page
import html_cbi       // Required for #html
import css_cbi        // Required for #css, #globalcss, #styled
import js_cbi         // Required for #js, #globaljs
import universal_cbi  // Required for #universal
import md_cbi         // Required for #md
```

The macros in a function share the same `page` variable, so you only need one import set per project.

## Create a static website

```ch
func static_html(page : &mut HtmlPage, name : &std::string_view) {

    var cn = #css {
        color : red;
        /* you can also use global styling here */
        .something {
            color : blue;
        }
    }

    #html {
        <span class={cn}>Hello {name}</span>
    }

    #js {
        console.log("this runs in the browser");
    }
}

public func main() : int {
    var page = HtmlPage()
    page.defaultPrepare() // sets viewport, charset, etc.
    page.appendTitle("My Chemical App")
    static_html(&mut page, &std::string_view("John"))
    page.writeToDirectory("out", "index") // generates out/index.html, index.css, ...
    // you can also use page.toString() which generates a std::string
    return 0;
}
```

A few rules that matter:

- **`{}` vs `${}`**: interpolation braces contain Chemical code: `{expr}` inside `#html` and `#css`, and `${expr}` inside `#js` (and `#md`). Braces that belong to the surrounding syntax are ordinary markup and are left untouched, such as a CSS rule block or a JavaScript block or object literal.
- **CSS comments are `/* ... */`**, not `//`.
- **`#css` in value position** (assigned or returned) produces a generated class name. In statement position it becomes a global stylesheet.
- **Do not split an element across `#html` blocks.** An element that opens in one macro must close in the same one; use `@{ ... }` for Chemical logic inside it.

When you first compile the program it takes longer, since Chemical compiles the plugin libraries for the first time.

---
