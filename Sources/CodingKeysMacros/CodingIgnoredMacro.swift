import SwiftSyntax
import SwiftSyntaxMacros

public struct CodingIgnoredMacro: PeerMacro {
    public static func expansion(
        of node: AttributeSyntax,
        providingPeersOf declaration: some DeclSyntaxProtocol,
        in context: some MacroExpansionContext
    ) throws -> [DeclSyntax] {
        validatePropertyAttributeUsage(
            node: node,
            declaration: declaration,
            context: context,
            attributeName: "@CodingIgnored"
        )

        if node.arguments != nil {
            context.diagnose(
                on: node,
                message: "`@CodingIgnored` does not accept arguments."
            )
        }

        return []
    }
}
