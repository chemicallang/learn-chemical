# Component Mounting

For a component's JavaScript and state logic to be included in the final web bundle, it must be explicitly **mounted** from an `#html` block or from another `#universal` component's JSX.

## Mounting Syntax

Components are mounted using JSX-like tags inside an `#html` macro (or another component's JSX). This tells the compiler to:
1. Generate the static HTML for the component.
2. Emit the component's JavaScript definition into the page bundle.
3. Add the hydration dispatch for the client-side runtime.

```ch
#universal Greeting(props) {
    return <h1>Hello, {props.name}!</h1>
}

public func home(page : &mut HtmlPage) {
    page.defaultUniversalSetup()
    #html {
        <div>
            <Greeting name="Alice" />
        </div>
    }
}
```

> [!IMPORTANT]
> If you define a component but never use it via a `<Component />` tag in an `#html` block, its JavaScript code will **not** be present in the final page bundle.

## The Hydration Model

Chemical follows a "static-by-default" approach similar to Astro.
- Content outside components is static HTML.
- Components add interactivity (state, effects) to specific parts of the page.
- The `#js` macro is available for simple, framework-less client-side logic.

Each mounted component gets a hydration boundary: `<span id="u{id}" data-chx-i>` with `display: contents`, so mounting does not disturb layout. Inside table structure, where a wrapper element would be invalid, the boundary is a comment marker `<!--u{id}-->` instead. On the client, the dispatch looks the boundary up by its `u{id}` id and hydrates it in place.

> [!NOTE]
> Call `page.defaultUniversalSetup()` on every page that hydrates at least one component. Without it the page ships dispatch calls but no runtime to handle them.

## Passing Children

Components receive nested markup through `props.children`:

```ch
#universal Layout(props) {
    return <section class="layout">
        <header>{props.title}</header>
        <main>{props.children}</main>
    </section>
}

#universal Greeting(props) {
    return <h1>Hello, {props.name}!</h1>
}

public func home(page : &mut HtmlPage) {
    page.defaultUniversalSetup()
    #html {
        <Layout title="Home">
            <Greeting name="Admin" />
        </Layout>
    }
}
```

## Slots (for server-rendered shell pages)

When you build a page with `web::App` shell routes, you can mark regions that are filled per request. These handlers live in a module that imports `web` (for `web::RequestContext`) and `page`:

```ch
public func Dashboard(ctx : &mut web::RequestContext, page : &mut HtmlPage) {
    page.append_html("<header class=\"bar\">")
    page.slot("account") // filled per request; the rest is frozen
    page.append_html("</header>")
}
```

A fill provider returns a `web::SlotFills`; use `set_text` for user data (it escapes) and `set` for trusted HTML. Fills are plain HTML/text, never component calls.

---
