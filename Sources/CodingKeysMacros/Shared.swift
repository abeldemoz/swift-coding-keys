import SwiftDiagnostics
import SwiftSyntax
import SwiftSyntaxMacros

private struct MacroDiagnosticMessage: DiagnosticMessage {
    let message: String
    let severity: DiagnosticSeverity

    var diagnosticID: MessageID {
        MessageID(domain: "CodingKeysMacros", id: "coding-keys")
    }
}

func validatePropertyAttributeUsage(
    node: AttributeSyntax,
    declaration: some DeclSyntaxProtocol,
    context: some MacroExpansionContext,
    attributeName: String
) {
    guard let variableDecl = declaration.as(VariableDeclSyntax.self) else {
        context.diagnose(
            on: declaration,
            message: "\(attributeName) can only be applied to stored instance properties."
        )
        return
    }

    if !validateStoredInstancePropertyUsage(variableDecl) {
        context.diagnose(
            on: variableDecl,
            message: "\(attributeName) can only be applied to stored instance properties."
        )
    }
    if !validateEnclosingCodingKeysStructUsage(context: context) {
        context.diagnose(
            on: node,
            message: "\(attributeName) must be used inside a struct annotated with `@CodingKeys`."
        )
    }
}

private func nearestEnclosingNominalType(
    in context: some MacroExpansionContext
) -> Syntax? {
    context.lexicalContext.first(where: { declaration in
        declaration.as(StructDeclSyntax.self) != nil || declaration.as(ClassDeclSyntax.self) != nil
            || declaration.as(EnumDeclSyntax.self) != nil
            || declaration.as(ActorDeclSyntax.self) != nil
    })
}

private func validateStoredInstancePropertyUsage(
    _ variableDecl: VariableDeclSyntax
) -> Bool {
    let hasStoredBinding = variableDecl.bindings.contains(where: {
        $0.isStoredInstanceProperty(in: variableDecl)
    })

    return hasStoredBinding
}

private func validateEnclosingCodingKeysStructUsage(
    context: some MacroExpansionContext
) -> Bool {
    let isInsideAnnotatedStruct =
        nearestEnclosingNominalType(in: context)?
        .as(StructDeclSyntax.self)?
        .hasAttribute(named: "CodingKeys") == true

    return isInsideAnnotatedStruct
}

extension PatternBindingSyntax {
    func isStoredInstanceProperty(in declaration: VariableDeclSyntax) -> Bool {
        if declaration.modifiers.contains(where: { $0.name.tokenKind == .keyword(.static) }) {
            return false
        }

        guard let accessorBlock else {
            return true
        }

        switch accessorBlock.accessors {
        case .getter:
            return false
        case .accessors(let accessors):
            return accessors.allSatisfy { accessor in
                switch accessor.accessorSpecifier.tokenKind {
                case .keyword(.willSet), .keyword(.didSet):
                    return true
                default:
                    return false
                }
            }
        }
    }
}

extension StructDeclSyntax {
    func hasAttribute(named name: String) -> Bool {
        attributes.contains { attribute in
            guard let attributeSyntax = attribute.as(AttributeSyntax.self) else {
                return false
            }
            return attributeSyntax.hasName(name)
        }
    }
}

extension AttributeSyntax {
    func hasName(_ name: String) -> Bool {
        let trimmedName = attributeName.trimmedDescription
        return trimmedName == name || trimmedName.hasSuffix(".\(name)")
    }

    var argumentList: LabeledExprListSyntax? {
        guard let arguments else {
            return nil
        }

        if let argumentList = arguments.as(LabeledExprListSyntax.self) {
            return argumentList
        }

        if case .argumentList(let argumentList) = arguments {
            return argumentList
        }

        return nil
    }
}

extension MacroExpansionContext {
    func diagnose(
        on node: some SyntaxProtocol,
        message: String,
        severity: DiagnosticSeverity = .error
    ) {
        diagnose(
            Diagnostic(
                node: Syntax(node),
                message: MacroDiagnosticMessage(
                    message: message,
                    severity: severity
                )
            )
        )
    }
}
