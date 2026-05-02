import SwiftSyntax
import SwiftSyntaxBuilder
import SwiftSyntaxMacros

public struct CodingKeysMacro: MemberMacro {
    public static func expansion(
        of _: AttributeSyntax,
        providingMembersOf declaration: some DeclGroupSyntax,
        conformingTo _: [TypeSyntax],
        in context: some MacroExpansionContext
    ) throws -> [DeclSyntax] {
        guard let structDecl = declaration.as(StructDeclSyntax.self) else {
            context.diagnose(
                on: declaration,
                message: "`@CodingKeys` can only be applied to structs."
            )
            return []
        }

        var codingKeyEntries: [CodingKeyEntry] = []

        let variableDeclarations = structDecl.memberBlock.members
            .compactMap { $0.decl.as(VariableDeclSyntax.self) }

        variableDeclarations
            .forEach { variableDecl in
                guard validateVariableDeclaration(variableDecl, context: context) else {
                    return
                }
                let entries = buildCodingKeyEntries(
                    from: variableDecl,
                    context: context
                )
                codingKeyEntries.append(contentsOf: entries)
            }

        guard !codingKeyEntries.isEmpty else {
            return []
        }
        let enumDecl = makeCodingKeysEnumDecl(from: codingKeyEntries)
        return [DeclSyntax(enumDecl)]
    }
}

private struct CodingKeyEntry {
    let caseName: String
    let serializedKey: String
}

private struct CodingAttributes {
    let codingKeyAttributes: [AttributeSyntax]
    let codingIgnoredAttributes: [AttributeSyntax]
}

private func analyzeStructMembers(
    _ structDecl: StructDeclSyntax,
    context: some MacroExpansionContext
) -> [CodingKeyEntry] {
    var entries: [CodingKeyEntry] = []

    for member in structDecl.memberBlock.members {
        guard let variableDecl = member.decl.as(VariableDeclSyntax.self) else {
            continue
        }
        guard validateVariableDeclaration(variableDecl, context: context) else {
            continue
        }
        let codingKeyEntries = buildCodingKeyEntries(
            from: variableDecl,
            context: context
        )
        entries.append(contentsOf: codingKeyEntries)
    }

    return entries
}

private func validateVariableDeclaration(
    _ variableDecl: VariableDeclSyntax,
    context: some MacroExpansionContext
) -> Bool {
    let codingAttributes = variableDecl.getCodingAttributes()
    var isValid = true
    if codingAttributes.codingKeyAttributes.count > 1 {
        context.diagnose(
            on: variableDecl,
            message: "A property can only declare one `@CodingKey`."
        )
        isValid = false
    }

    if codingAttributes.codingIgnoredAttributes.count > 1 {
        context.diagnose(
            on: variableDecl,
            message: "A property can only declare one `@CodingIgnored`."
        )
        isValid = false
    }

    if !codingAttributes.codingIgnoredAttributes.isEmpty
        && !codingAttributes.codingKeyAttributes.isEmpty
    {
        context.diagnose(
            on: variableDecl,
            message: "A property cannot use both `@CodingIgnored` and `@CodingKey`."
        )
        isValid = false
    }

    return isValid
}

private func buildCodingKeyEntries(
    from variableDecl: VariableDeclSyntax,
    context: some MacroExpansionContext
) -> [CodingKeyEntry] {
    let codingAttributes = variableDecl.getCodingAttributes()
    var entries: [CodingKeyEntry] = []

    for binding in variableDecl.bindings {
        guard let identifierPattern = binding.pattern.as(IdentifierPatternSyntax.self) else {
            continue
        }

        guard
            let serializedKey = resolveSerializedKey(
                for: identifierPattern.identifier,
                codingAttributes: codingAttributes,
                context: context
            )
        else {
            continue
        }

        if !binding.isStoredInstanceProperty(in: variableDecl) {
            continue
        }

        if !codingAttributes.codingIgnoredAttributes.isEmpty {
            continue
        }

        entries.append(
            CodingKeyEntry(
                caseName: identifierPattern.identifier.trimmedDescription,
                serializedKey: serializedKey
            )
        )
    }

    return entries
}

private func resolveSerializedKey(
    for identifier: TokenSyntax,
    codingAttributes: CodingAttributes,
    context: some MacroExpansionContext
) -> String? {
    guard let codingKeyAttribute = codingAttributes.codingKeyAttributes.first else {
        return identifier.text
    }

    return extractCodingKeyArgumentLiteral(from: codingKeyAttribute)
}

private func extractCodingKeyArgumentLiteral(
    from attribute: AttributeSyntax
) -> String? {
    guard let expression = attribute.argumentList?.first?.expression,
        let stringLiteral = expression.as(StringLiteralExprSyntax.self),
        let segment = stringLiteral.segments.first?.as(StringSegmentSyntax.self)
    else {
        return nil
    }

    return segment.content.text
}

private func makeCodingKeysEnumDecl(from entries: [CodingKeyEntry]) -> EnumDeclSyntax {
    let enumDecl = EnumDeclSyntax(
        modifiers: [DeclModifierSyntax(name: .keyword(.private))],
        name: "CodingKeys",
        inheritanceClause: InheritanceClauseSyntax {
            InheritedTypeSyntax(type: TypeSyntax("String"))
            InheritedTypeSyntax(type: TypeSyntax("CodingKey"))
        }
    ) {
        for entry in entries {
            MemberBlockItemSyntax(
                decl: EnumCaseDeclSyntax {
                    if entry.caseName == entry.serializedKey {
                        EnumCaseElementSyntax(name: .identifier(entry.caseName))
                    } else {
                        EnumCaseElementSyntax(
                            name: .identifier(entry.caseName),
                            rawValue: InitializerClauseSyntax(
                                value: StringLiteralExprSyntax(content: entry.serializedKey)
                            )
                        )
                    }
                }
            )
        }
    }

    return enumDecl
}

extension VariableDeclSyntax {
    fileprivate func getCodingAttributes() -> CodingAttributes {
        var codingKeyAttributes: [AttributeSyntax] = []
        var codingIgnoredAttributes: [AttributeSyntax] = []

        for attribute in attributes {
            guard let attribute = attribute.as(AttributeSyntax.self) else {
                continue
            }

            if attribute.hasName("CodingKey") {
                codingKeyAttributes.append(attribute)
            } else if attribute.hasName("CodingIgnored") {
                codingIgnoredAttributes.append(attribute)
            }
        }

        return CodingAttributes(
            codingKeyAttributes: codingKeyAttributes,
            codingIgnoredAttributes: codingIgnoredAttributes
        )
    }
}
