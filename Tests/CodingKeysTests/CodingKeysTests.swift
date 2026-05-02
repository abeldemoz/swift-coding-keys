import SwiftSyntax
import SwiftSyntaxBuilder
import SwiftSyntaxMacros
import SwiftSyntaxMacrosTestSupport
import XCTest

// Macro implementations build for the host, so the corresponding module is not available when cross-compiling. Cross-compiled tests may still make use of the macro itself in end-to-end tests.
#if canImport(CodingKeysMacros)
import CodingKeysMacros

let testMacros: [String: Macro.Type] = [
    "CodingKeys": CodingKeysMacro.self,
    "CodingKey": CodingKeyMacro.self,
    "CodingIgnored": CodingIgnoredMacro.self,
]
#endif

final class CodingKeysTests: XCTestCase {
    func test_givenCodableStructWithCodingKeyAndCodingIgnored_whenMacroExpands_thenEmitsPrivateCodingKeysAndOmitsIgnoredProperty() throws {
        #if canImport(CodingKeysMacros)
        assertMacroExpansion(
            """
            @CodingKeys
            struct User: Codable {
                let id: String
                @CodingKey("full_name") var name: String
                @CodingIgnored var temporary: String
            }
            """,
            expandedSource: """
            struct User: Codable {
                let id: String
                var name: String
                var temporary: String

                private enum CodingKeys: String, CodingKey {
                    case id
                    case name = "full_name"
                }
            }
            """,
            macros: testMacros
        )
        #else
        throw XCTSkip("macros are only supported when running tests for the host platform")
        #endif
    }

    func test_givenEncodableStruct_whenMacroExpands_thenEmitsPrivateCodingKeysEnum() throws {
        #if canImport(CodingKeysMacros)
        assertMacroExpansion(
            """
            @CodingKeys
            struct Event: Encodable {
                let id: Int
            }
            """,
            expandedSource: """
            struct Event: Encodable {
                let id: Int

                private enum CodingKeys: String, CodingKey {
                    case id
                }
            }
            """,
            macros: testMacros
        )
        #else
        throw XCTSkip("macros are only supported when running tests for the host platform")
        #endif
    }

    func test_givenDecodableStruct_whenMacroExpands_thenEmitsPrivateCodingKeysEnum() throws {
        #if canImport(CodingKeysMacros)
        assertMacroExpansion(
            """
            @CodingKeys
            struct Payload: Decodable {
                let value: Int
            }
            """,
            expandedSource: """
            struct Payload: Decodable {
                let value: Int

                private enum CodingKeys: String, CodingKey {
                    case value
                }
            }
            """,
            macros: testMacros
        )
        #else
        throw XCTSkip("macros are only supported when running tests for the host platform")
        #endif
    }

    func test_givenCodingIgnoredWithoutParentCodingKeys_whenMacroExpands_thenDiagnosesRequiresCodingKeysOnEnclosingStruct() throws {
        #if canImport(CodingKeysMacros)
        assertMacroExpansion(
            """
            struct User: Codable {
                @CodingIgnored var temporary: String
            }
            """,
            expandedSource: """
            struct User: Codable {
                var temporary: String
            }
            """,
            diagnostics: [
                DiagnosticSpec(message: "@CodingIgnored must be used inside a struct annotated with `@CodingKeys`.", line: 2, column: 5),
            ],
            macros: testMacros
        )
        #else
        throw XCTSkip("macros are only supported when running tests for the host platform")
        #endif
    }

    func test_givenCodingIgnoredOnStaticProperty_whenMacroExpands_thenDiagnosesStoredInstancePropertyRequirement() throws {
        #if canImport(CodingKeysMacros)
        assertMacroExpansion(
            """
            @CodingKeys
            struct User: Codable {
                @CodingIgnored static var cache: Int = 0
                let id: String
            }
            """,
            expandedSource: """
            struct User: Codable {
                static var cache: Int = 0
                let id: String

                private enum CodingKeys: String, CodingKey {
                    case id
                }
            }
            """,
            diagnostics: [
                DiagnosticSpec(message: "@CodingIgnored can only be applied to stored instance properties.", line: 3, column: 5),
            ],
            macros: testMacros
        )
        #else
        throw XCTSkip("macros are only supported when running tests for the host platform")
        #endif
    }

    func test_givenCodingKeysAttachedToClass_whenMacroExpands_thenDiagnosesStructOnlyTarget() throws {
        #if canImport(CodingKeysMacros)
        assertMacroExpansion(
            """
            @CodingKeys
            class User: Codable {
                let id: String
            }
            """,
            expandedSource: """
            class User: Codable {
                let id: String
            }
            """,
            diagnostics: [
                DiagnosticSpec(message: "`@CodingKeys` can only be applied to structs.", line: 1, column: 1),
            ],
            macros: testMacros
        )
        #else
        throw XCTSkip("macros are only supported when running tests for the host platform")
        #endif
    }

    func test_givenDuplicateCodingKeyAttributesOnProperty_whenMacroExpands_thenDiagnosesSingleCodingKeyPerProperty() throws {
        #if canImport(CodingKeysMacros)
        assertMacroExpansion(
            """
            @CodingKeys
            struct User: Codable {
                @CodingKey("id") @CodingKey("identifier") var id: String
            }
            """,
            expandedSource: """
            struct User: Codable {
                var id: String
            }
            """,
            diagnostics: [
                DiagnosticSpec(message: "A property can only declare one `@CodingKey`.", line: 3, column: 5),
            ],
            macros: testMacros
        )
        #else
        throw XCTSkip("macros are only supported when running tests for the host platform")
        #endif
    }

    func test_givenDuplicateCodingIgnoredAttributesOnProperty_whenMacroExpands_thenDiagnosesSingleCodingIgnoredPerProperty() throws {
        #if canImport(CodingKeysMacros)
        assertMacroExpansion(
            """
            @CodingKeys
            struct User: Codable {
                @CodingIgnored @CodingIgnored var id: String
            }
            """,
            expandedSource: """
            struct User: Codable {
                var id: String
            }
            """,
            diagnostics: [
                DiagnosticSpec(message: "A property can only declare one `@CodingIgnored`.", line: 3, column: 5),
            ],
            macros: testMacros
        )
        #else
        throw XCTSkip("macros are only supported when running tests for the host platform")
        #endif
    }

    func test_givenCodingKeyAndCodingIgnoredOnSameProperty_whenMacroExpands_thenDiagnosesConflictingAttributes() throws {
        #if canImport(CodingKeysMacros)
        assertMacroExpansion(
            """
            @CodingKeys
            struct User: Codable {
                @CodingIgnored @CodingKey("id") var id: String
            }
            """,
            expandedSource: """
            struct User: Codable {
                var id: String
            }
            """,
            diagnostics: [
                DiagnosticSpec(message: "A property cannot use both `@CodingIgnored` and `@CodingKey`.", line: 3, column: 5),
            ],
            macros: testMacros
        )
        #else
        throw XCTSkip("macros are only supported when running tests for the host platform")
        #endif
    }

    func test_givenCodingKeyWithoutParentCodingKeys_whenMacroExpands_thenDiagnosesRequiresCodingKeysOnEnclosingStruct() throws {
        #if canImport(CodingKeysMacros)
        assertMacroExpansion(
            """
            struct User: Codable {
                @CodingKey("id") var id: String
            }
            """,
            expandedSource: """
            struct User: Codable {
                var id: String
            }
            """,
            diagnostics: [
                DiagnosticSpec(message: "@CodingKey must be used inside a struct annotated with `@CodingKeys`.", line: 2, column: 5),
            ],
            macros: testMacros
        )
        #else
        throw XCTSkip("macros are only supported when running tests for the host platform")
        #endif
    }

    func test_givenCodingIgnoredOnComputedProperty_whenMacroExpands_thenDiagnosesStoredInstancePropertyRequirement() throws {
        #if canImport(CodingKeysMacros)
        assertMacroExpansion(
            """
            @CodingKeys
            struct User: Codable {
                @CodingIgnored var cache: Int { 42 }
                let id: String
            }
            """,
            expandedSource: """
            struct User: Codable {
                var cache: Int { 42 }
                let id: String

                private enum CodingKeys: String, CodingKey {
                    case id
                }
            }
            """,
            diagnostics: [
                DiagnosticSpec(message: "@CodingIgnored can only be applied to stored instance properties.", line: 3, column: 5),
            ],
            macros: testMacros
        )
        #else
        throw XCTSkip("macros are only supported when running tests for the host platform")
        #endif
    }

    func test_givenUnannotatedOuterAndAnnotatedInnerStruct_whenMacroExpands_thenEmitsCodingKeysForInner() throws {
        #if canImport(CodingKeysMacros)
        assertMacroExpansion(
            """
            struct Outer {
                @CodingKeys
                struct Inner: Codable {
                    @CodingKey("user_id") var id: String
                }
            }
            """,
            expandedSource: """
            struct Outer {
                struct Inner: Codable {
                    var id: String

                    private enum CodingKeys: String, CodingKey {
                        case id = "user_id"
                    }
                }
            }
            """,
            macros: testMacros
        )
        #else
        throw XCTSkip("macros are only supported when running tests for the host platform")
        #endif
    }

    func test_givenAnnotatedOuterAndUnannotatedInnerStruct_whenMacroExpands_thenDiagnosesInnerCodingKeyUsage() throws {
        #if canImport(CodingKeysMacros)
        assertMacroExpansion(
            """
            @CodingKeys
            struct Outer: Codable {
                struct Inner {
                    @CodingKey("user_id") var id: String
                }
            }
            """,
            expandedSource: """
            struct Outer: Codable {
                struct Inner {
                    var id: String
                }
            }
            """,
            diagnostics: [
                DiagnosticSpec(message: "@CodingKey must be used inside a struct annotated with `@CodingKeys`.", line: 4, column: 9),
            ],
            macros: testMacros
        )
        #else
        throw XCTSkip("macros are only supported when running tests for the host platform")
        #endif
    }

    func test_givenAnnotatedStructsInsideNonStructContainers_whenMacroExpands_thenEmitsCodingKeysPerAnnotatedStruct() throws {
        #if canImport(CodingKeysMacros)
        assertMacroExpansion(
            """
            enum RootEnum {
                @CodingKeys
                struct InEnum: Codable {
                    @CodingKey("enum_id") var id: String
                }
            }

            class RootClass {
                @CodingKeys
                struct InClass: Codable {
                    @CodingKey("class_id") var id: String
                }
            }

            actor RootActor {
                @CodingKeys
                struct InActor: Codable {
                    @CodingKey("actor_id") var id: String
                }
            }
            """,
            expandedSource: """
            enum RootEnum {
                struct InEnum: Codable {
                    var id: String

                    private enum CodingKeys: String, CodingKey {
                        case id = "enum_id"
                    }
                }
            }

            class RootClass {
                struct InClass: Codable {
                    var id: String

                    private enum CodingKeys: String, CodingKey {
                        case id = "class_id"
                    }
                }
            }

            actor RootActor {
                struct InActor: Codable {
                    var id: String

                    private enum CodingKeys: String, CodingKey {
                        case id = "actor_id"
                    }
                }
            }
            """,
            macros: testMacros
        )
        #else
        throw XCTSkip("macros are only supported when running tests for the host platform")
        #endif
    }

    func test_givenSiblingStructWithoutCodingKeys_whenMacroExpands_thenDiagnosesSiblingCodingKeyUsage() throws {
        #if canImport(CodingKeysMacros)
        assertMacroExpansion(
            """
            struct Parent {
                @CodingKeys
                struct A: Codable {
                    @CodingKey("a_id") var id: String
                }

                struct B {
                    @CodingKey("b_id") var id: String
                }
            }
            """,
            expandedSource: """
            struct Parent {
                struct A: Codable {
                    var id: String

                    private enum CodingKeys: String, CodingKey {
                        case id = "a_id"
                    }
                }

                struct B {
                    var id: String
                }
            }
            """,
            diagnostics: [
                DiagnosticSpec(message: "@CodingKey must be used inside a struct annotated with `@CodingKeys`.", line: 8, column: 9),
            ],
            macros: testMacros
        )
        #else
        throw XCTSkip("macros are only supported when running tests for the host platform")
        #endif
    }

    func test_givenDeepNestingWithoutAnnotatedNearestStruct_whenMacroExpands_thenDiagnosesNearestTypeRule() throws {
        #if canImport(CodingKeysMacros)
        assertMacroExpansion(
            """
            @CodingKeys
            struct Level1: Codable {
                struct Level2 {
                    struct Level3 {
                        struct Level4 {
                            struct Level5 {
                                struct Level6 {
                                    @CodingKey("deep_id") var id: String
                                }
                            }
                        }
                    }
                }
            }
            """,
            expandedSource: """
            struct Level1: Codable {
                struct Level2 {
                    struct Level3 {
                        struct Level4 {
                            struct Level5 {
                                struct Level6 {
                                    var id: String
                                }
                            }
                        }
                    }
                }
            }
            """,
            diagnostics: [
                DiagnosticSpec(message: "@CodingKey must be used inside a struct annotated with `@CodingKeys`.", line: 8, column: 25),
            ],
            macros: testMacros
        )
        #else
        throw XCTSkip("macros are only supported when running tests for the host platform")
        #endif
    }

    func test_givenStoredPropertyWithWillSetDidSet_whenMacroExpands_thenTreatsPropertyAsStoredAndIncludesCase() throws {
        #if canImport(CodingKeysMacros)
        assertMacroExpansion(
            """
            @CodingKeys
            struct User: Codable {
                var status: String = "" {
                    willSet {}
                    didSet {}
                }
            }
            """,
            expandedSource: """
            struct User: Codable {
                var status: String = "" {
                    willSet {}
                    didSet {}
                }

                private enum CodingKeys: String, CodingKey {
                    case status
                }
            }
            """,
            macros: testMacros
        )
        #else
        throw XCTSkip("macros are only supported when running tests for the host platform")
        #endif
    }

    func test_givenCodingKeyOnWillSetDidSetProperty_whenMacroExpands_thenIncludesRenamedCase() throws {
        #if canImport(CodingKeysMacros)
        assertMacroExpansion(
            """
            @CodingKeys
            struct User: Codable {
                @CodingKey("user_status")
                var status: String = "" {
                    willSet {}
                    didSet {}
                }
            }
            """,
            expandedSource: """
            struct User: Codable {
                var status: String = "" {
                    willSet {}
                    didSet {}
                }

                private enum CodingKeys: String, CodingKey {
                    case status = "user_status"
                }
            }
            """,
            macros: testMacros
        )
        #else
        throw XCTSkip("macros are only supported when running tests for the host platform")
        #endif
    }

    func test_givenCodingIgnoredOnWillSetDidSetProperty_whenMacroExpands_thenExcludesObservedPropertyWithoutDiagnostics() throws {
        #if canImport(CodingKeysMacros)
        assertMacroExpansion(
            """
            @CodingKeys
            struct User: Codable {
                let id: String
                @CodingIgnored
                var status: String = "" {
                    willSet {}
                    didSet {}
                }
            }
            """,
            expandedSource: """
            struct User: Codable {
                let id: String
                var status: String = "" {
                    willSet {}
                    didSet {}
                }

                private enum CodingKeys: String, CodingKey {
                    case id
                }
            }
            """,
            macros: testMacros
        )
        #else
        throw XCTSkip("macros are only supported when running tests for the host platform")
        #endif
    }

    func test_givenComputedPropertyWithoutAttributes_whenMacroExpands_thenExcludesComputedPropertyFromCodingKeys() throws {
        #if canImport(CodingKeysMacros)
        assertMacroExpansion(
            """
            @CodingKeys
            struct User: Codable {
                let id: String
                var displayName: String { id.uppercased() }
            }
            """,
            expandedSource: """
            struct User: Codable {
                let id: String
                var displayName: String { id.uppercased() }

                private enum CodingKeys: String, CodingKey {
                    case id
                }
            }
            """,
            macros: testMacros
        )
        #else
        throw XCTSkip("macros are only supported when running tests for the host platform")
        #endif
    }

    func test_givenMultiBindingStoredProperties_whenMacroExpands_thenEmitsCaseForEachIdentifierBinding() throws {
        #if canImport(CodingKeysMacros)
        assertMacroExpansion(
            """
            @CodingKeys
            struct User: Codable {
                var firstName, lastName: String
            }
            """,
            expandedSource: """
            struct User: Codable {
                var firstName, lastName: String

                private enum CodingKeys: String, CodingKey {
                    case firstName
                    case lastName
                }
            }
            """,
            macros: testMacros
        )
        #else
        throw XCTSkip("macros are only supported when running tests for the host platform")
        #endif
    }

    func test_givenTupleBindingProperty_whenMacroExpands_thenSkipsNonIdentifierBindingPattern() throws {
        #if canImport(CodingKeysMacros)
        assertMacroExpansion(
            """
            @CodingKeys
            struct User: Codable {
                let id: String
                var (firstName, lastName): (String, String)
            }
            """,
            expandedSource: """
            struct User: Codable {
                let id: String
                var (firstName, lastName): (String, String)

                private enum CodingKeys: String, CodingKey {
                    case id
                }
            }
            """,
            macros: testMacros
        )
        #else
        throw XCTSkip("macros are only supported when running tests for the host platform")
        #endif
    }

    func test_givenCodingIgnoredOnMultiBindingDeclaration_whenMacroExpands_thenDiagnosesSingleVariableConstraint() throws {
        #if canImport(CodingKeysMacros)
        assertMacroExpansion(
            """
            @CodingKeys
            struct User: Codable {
                @CodingIgnored var firstName, lastName: String
            }
            """,
            expandedSource: """
            struct User: Codable {
                var firstName, lastName: String
            }
            """,
            diagnostics: [
                DiagnosticSpec(message: "peer macro can only be applied to a single variable", line: 3, column: 5),
            ],
            macros: testMacros
        )
        #else
        throw XCTSkip("macros are only supported when running tests for the host platform")
        #endif
    }

    func test_givenMultipleCodingKeyAttributesOnMultiBindingDeclaration_whenMacroExpands_thenDiagnosesAttributeMisuse() throws {
        #if canImport(CodingKeysMacros)
        assertMacroExpansion(
            """
            @CodingKeys
            struct User: Codable {
                @CodingKey("first_name") @CodingKey("last_name") var firstName, lastName: String
            }
            """,
            expandedSource: """
            struct User: Codable {
                var firstName, lastName: String
            }
            """,
            diagnostics: [
                DiagnosticSpec(message: "peer macro can only be applied to a single variable", line: 3, column: 5),
                DiagnosticSpec(message: "peer macro can only be applied to a single variable", line: 3, column: 30),
                DiagnosticSpec(message: "A property can only declare one `@CodingKey`.", line: 3, column: 5),
            ],
            macros: testMacros
        )
        #else
        throw XCTSkip("macros are only supported when running tests for the host platform")
        #endif
    }

    func test_givenUnannotatedStaticPropertyInsideCodingKeysStruct_whenMacroExpands_thenExcludesStaticPropertyWithoutDiagnostics() throws {
        #if canImport(CodingKeysMacros)
        assertMacroExpansion(
            """
            @CodingKeys
            struct User: Codable {
                static let schemaVersion = 1
                let id: String
            }
            """,
            expandedSource: """
            struct User: Codable {
                static let schemaVersion = 1
                let id: String

                private enum CodingKeys: String, CodingKey {
                    case id
                }
            }
            """,
            macros: testMacros
        )
        #else
        throw XCTSkip("macros are only supported when running tests for the host platform")
        #endif
    }

    func test_givenCodingKeysAttachedToEnum_whenMacroExpands_thenDiagnosesStructOnlyTarget() throws {
        #if canImport(CodingKeysMacros)
        assertMacroExpansion(
            """
            @CodingKeys
            enum User: Codable {
                case id(String)
            }
            """,
            expandedSource: """
            enum User: Codable {
                case id(String)
            }
            """,
            diagnostics: [
                DiagnosticSpec(message: "`@CodingKeys` can only be applied to structs.", line: 1, column: 1),
            ],
            macros: testMacros
        )
        #else
        throw XCTSkip("macros are only supported when running tests for the host platform")
        #endif
    }

    func test_givenCodingKeysAttachedToActor_whenMacroExpands_thenDiagnosesStructOnlyTarget() throws {
        #if canImport(CodingKeysMacros)
        assertMacroExpansion(
            """
            @CodingKeys
            actor User: Codable {
                let id: String
            }
            """,
            expandedSource: """
            actor User: Codable {
                let id: String
            }
            """,
            diagnostics: [
                DiagnosticSpec(message: "`@CodingKeys` can only be applied to structs.", line: 1, column: 1),
            ],
            macros: testMacros
        )
        #else
        throw XCTSkip("macros are only supported when running tests for the host platform")
        #endif
    }
}
