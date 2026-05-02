# CodingKeys

`CodingKeys` provides macros that generate a `private enum CodingKeys: String, CodingKey` for your `Codable`, `Encodable`, or `Decodable` structs.

## Macros

- `@CodingKeys`: generates the `CodingKeys` enum for the struct.
- `@CodingKey("serialized_name")`: renames a stored property's serialized key.
- `@CodingIgnored`: omits a stored property from the generated `CodingKeys`.

## Example

```swift
@CodingKeys
struct User: Codable {
    let id: String
    @CodingKey("full_name") var name: String
    @CodingIgnored var temporary: String
}
```

Expands to:

```swift
struct User: Codable {
    let id: String
    var name: String
    var temporary: String

    private enum CodingKeys: String, CodingKey {
        case id
        case name = "full_name"
    }
}
```
