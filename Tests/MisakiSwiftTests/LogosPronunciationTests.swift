import Testing
@testable import MisakiSwift

struct LogosPronunciationTests {
  @Test(arguments: [false, true])
  func logosReadsAsThePluralOfLogoInBrandingContexts(british: Bool) throws {
    let g2p = try EnglishG2P(british: british, requireRemoteFrontendParity: true)
    let logo = british ? "lˈQɡQ" : "lˈOɡO"
    let plural = logo + "z"
    let greek = british ? "lˈɒɡɒs" : "lˈOɡˌOs"

    for spelling in ["logos", "Logos", "LOGOS", "logoes", "logos'", "logos’", "logo's"] {
      #expect(g2p.phonemize(text: spelling).0 == plural, "\(spelling)")
    }
    for sentence in [
      "The company logos are on the website.",
      "Company Logos",
      "They designed two logos.",
      "One of the logos is blue.",
      "The company logos, ethos, and culture are documented.",
      "The company logos in philosophy textbooks are tiny.",
      "Corporate logos in theology textbooks are rare.",
      "The Greek logos were printed yesterday.",
      "Visit logos.com."
    ] {
      #expect(g2p.phonemize(text: sentence).0.contains(plural), "\(sentence)")
    }
    for sentence in [
      "The Logos became flesh.",
      "The Logos took human form.",
      "In the beginning was the Logos.",
      "The Greek logos.",
      "The logos of reason.",
      "Logos in rhetoric",
      "Logos in philosophy",
      "Logos in theology",
      "The Stoic logos",
      "Aristotle taught ethos, pathos, and logos.",
      "Ethos, pathos, and logos are the three modes of persuasion.",
      "Aristotle appeals to logos.",
      "She contrasted mythos and logos.",
      "Logos, ethos, and pathos",
      "Logos Bible Software",
      "LOGOS BIBLE SOFTWARE",
      "lógos"
    ] {
      #expect(g2p.phonemize(text: sentence).0.contains(greek), "\(sentence)")
    }
    #expect(g2p.phonemize(text: "logo").0 == logo)
    #expect(g2p.phonemize(text: "[logos](/bˈæk/)").0 == "bˈæk")
  }
}
