// The Swift Programming Language
// https://docs.swift.org/swift-book

/// Generates a `private enum CodingKeys: String, CodingKey` for a `Codable`,
/// `Encodable`, or `Decodable` struct.
///
/// Use `@CodingKey("serialized_name")` to rename a property and
/// `@CodingIgnored` to omit one.
@attached(member, names: named(CodingKeys))
public macro CodingKeys() = #externalMacro(module: "CodingKeysMacros", type: "CodingKeysMacro")

/// Renames the serialized key for a stored property in a `@CodingKeys` struct.
///
/// - Parameter name: The serialized key name to use.
@attached(peer)
public macro CodingKey(_ name: String) = #externalMacro(module: "CodingKeysMacros", type: "CodingKeyMacro")

/// Excludes a stored property from generated `CodingKeys` in a `@CodingKeys` struct.
@attached(peer)
public macro CodingIgnored() = #externalMacro(module: "CodingKeysMacros", type: "CodingIgnoredMacro")
