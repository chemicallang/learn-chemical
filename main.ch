public func main(argc : int, argv : *mut *mut char) : int {
    // argv is the process entry point's C table; docgen validates it before use.
    return unsafe(docgen::main(argc, argv));
}