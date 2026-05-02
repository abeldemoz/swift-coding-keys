import SwiftCompilerPlugin
import SwiftSyntaxMacros

@main
struct CodingKeysPlugin: CompilerPlugin {
    let providingMacros: [Macro.Type] = [
        CodingKeysMacro.self,
        CodingKeyMacro.self,
        CodingIgnoredMacro.self,
    ]
}
