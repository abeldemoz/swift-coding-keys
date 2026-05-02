import SwiftSyntax
import SwiftSyntaxMacros

public struct CodingKeyMacro: PeerMacro {
    public static func expansion(
        of node: AttributeSyntax,
        providingPeersOf declaration: some DeclSyntaxProtocol,
        in context: some MacroExpansionContext
    ) throws -> [DeclSyntax] {
        validatePropertyAttributeUsage(
            node: node,
            declaration: declaration,
            context: context,
            attributeName: "@CodingKey"
        )

        return []
    }
}
