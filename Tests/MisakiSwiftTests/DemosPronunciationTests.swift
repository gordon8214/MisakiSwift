import Testing
@testable import MisakiSwift

struct DemosPronunciationTests {
  @Test(arguments: [false, true])
  func demosUsesTheRegularInflectionUnlessContextIndicatesTheGreekNoun(british: Bool) throws {
    let g2p = try EnglishG2P(british: british, requireRemoteFrontendParity: true)
    let demo = british ? "dˈɛmQ" : "dˈɛmO"
    let plural = demo + "z"
    let greek = british ? "dˈiːmɒs" : "dˈimˌɑs"

    for spelling in ["demos", "Demos", "DEMOS", "demos'", "demos’", "demo's"] {
      #expect(g2p.phonemize(text: spelling).0 == plural, "\(spelling)")
    }
    for sentence in [
      "The volume of demos seeking review was too high.",
      "A crowded field of Steam demos.",
      "Demos are available.",
      "One of the demos is ready.",
      "The release of demos was delayed.",
      "She demos the game.",
      "The Athenian demos were shown at the festival.",
      "He is from Athens. Demos are available.",
      "Visit demos.com."
    ] {
      #expect(g2p.phonemize(text: sentence).0.contains(plural), "\(sentence)")
    }
    for sentence in [
      "The Athenian demos voted.",
      "The Greek demos",
      "The demos of Athens",
      "The demos was sovereign.",
      "Demos is a think tank.",
      "The Athenian dêmos voted.",
      "dēmos"
    ] {
      #expect(g2p.phonemize(text: sentence).0.contains(greek), "\(sentence)")
    }
    #expect(g2p.phonemize(text: "demo").0 == demo)
    #expect(g2p.phonemize(text: "demoed").0 == demo + "d")
    #expect(g2p.phonemize(text: "demoing").0 == demo + "ɪŋ")
    #expect(g2p.phonemize(text: "[demos](/bˈæk/)").0 == "bˈæk")
  }
}
