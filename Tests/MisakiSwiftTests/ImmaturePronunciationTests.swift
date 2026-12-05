import Testing
@testable import MisakiSwift

struct ImmaturePronunciationTests {
  @Test(arguments: [false, true])
  func immatureFamilyUsesTheSameAffricateAsMature(british: Bool) throws {
    let g2p = try EnglishG2P(british: british, requireRemoteFrontendParity: true)
    let stem = british ? "ˌɪməʧˈʊə" : "ˌɪməʧˈʊɹ"
    for spelling in ["immature", "Immature", "IMMATURE"] {
      #expect(g2p.phonemize(text: spelling).0 == stem)
    }
    for spelling in ["immatures", "immature's"] {
      #expect(g2p.phonemize(text: spelling).0 == stem + "z")
    }
    #expect(g2p.phonemize(text: "immaturely").0 == stem + "li")
    #expect(g2p.phonemize(text: "immaturity").0 == (british ? "ˌɪməʧˈʊəɹɪti" : "ˌɪməʧˈʊɹəTi"))
    #expect(g2p.phonemize(text: "mature").0 == (british ? "məʧˈʊə" : "məʧˈɜɹ"))
    #expect(g2p.phonemize(text: "prematurity").0 == (british ? "pɹɛməʧˈʊəɹɪti" : "pɹˌɛməʧˈʊɹəTi"))
  }
}
