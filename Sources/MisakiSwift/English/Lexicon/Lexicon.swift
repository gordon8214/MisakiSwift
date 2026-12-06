import Foundation
import NaturalLanguage

final class Lexicon {
  static let usVocab: Set<Character> = Set("AIOWYbdfhijklmnpstuvwzæðŋɑɔəɛɜɡɪɹɾʃʊʌʒʤʧˈˌθᵊᵻʔ")
  static let gbVocab: Set<Character> = Set("AIQWYabdfhijklmnpstuvwzðŋɑɒɔəɛɜɡɪɹʃʊʌʒʤʧˈˌːθᵊ")
  static let lexiconOrdinals: [Int] = [39, 45] + Array(65...90) + Array(97...122)
  static let ordinals: Set<String> = Set(["st", "nd", "rd", "th"])

  static let addSymbols: [String: String] = [".": "dot", "/": "slash"]
  static let primaryStress: Character = "ˈ"
  static let secondaryStress: Character = "ˌ"
  static let vowelSet: Set<Character> = Set("AIOQWYaiuæɑɒɔəɛɜɪʊʌᵻ")
  static let symbolSet: [String: String] = ["%": "percent", "&": "and", "+": "plus", "@": "at"]
  static let usTaus: Set<Character> = Set("AIOWYiuæɑəɛɪɹʊʌ")
  static let currencies: [String: (String, String)] = [
      "$": ("dollar", "cent"),
      "£": ("pound", "pence"),
      "€": ("euro", "cent")
  ]
  
  private let british: Bool
  private let capStresses: (Double, Double) = (0.5, 2.0)
  private let num2Words = EnglishNum2Word()

  // Gold and silver dictionaries
  private let golds: [String: Any]
  private let silvers: [String: Any]
  private let vocab: Set<Character>
  let contractions: ContractionClitics

  init(british: Bool) {
    self.british = british
    // Load and grow dictionaries
    var rawGolds = DataResourcesUtil.loadGold(british: british)
    for key in Lexicon.truncatedCompoundGolds(british: british) { rawGolds.removeValue(forKey: key) }
    rawGolds.merge(Lexicon.supplementalGolds(british: british)) { _, supplement in supplement }
    // These entries describe the Greek nouns: `demos` is US dˈimˌɑs / GB
    // dˈiːmɒs and `Logos` is US lˈOɡˌOs / GB lˈɒɡɒs. Index them under
    // marked spellings so `stem_s` can derive the everyday inflections of
    // `demo` (dˈɛmOz / dˈɛmQz) and `logo` (lˈOɡOz / lˈQɡQz), matching
    // the existing readings of `demoes` and `logoes`.
    if let greekDemos = rawGolds.removeValue(forKey: "demos") {
      rawGolds["dēmos"] = greekDemos
      rawGolds["dêmos"] = greekDemos
    }
    if let greekLogos = rawGolds.removeValue(forKey: "Logos") {
      rawGolds["lógos"] = greekLogos
    }
    var rawSilvers = DataResourcesUtil.loadSilver(british: british)
    // Silver also carries the Greek `logos`; leaving it would beat stemming.
    rawSilvers.removeValue(forKey: "logos")
    // The ordinals of the two largest powers an `Int` holds. Gold has "millionth",
    // "billionth" and "trillionth"; without these a cardinal that names its
    // quadrillion has an ordinal that is spelled letter by letter.
    for power in ["quadrillion", "quintillion"] where rawGolds[power + "th"] == nil {
      if let reading = rawGolds[power] as? String { rawGolds[power + "th"] = reading + "θ" }
    }
    self.golds = Lexicon.growDictionary(rawGolds)
    self.silvers = Lexicon.growDictionary(rawSilvers)
    self.contractions = ContractionClitics(golds: self.golds)
  
    self.vocab = british ? Lexicon.gbVocab : Lexicon.usVocab
  }

  /// Gold compound entries that read fewer syllables than they spell, by the
  /// key the resource lists them under. Most lost a part outright:
  /// "Sub-Boreal" is `bˈɔːɹɪəl` ("boreal"), "Schleswig-Holstein" `hˈɒlstIn`,
  /// "post-bellum" `bˈɛləm`, American "washer-dryer" `wˈɔʃəɹ`. "post-chaises"
  /// carries its singular's reading and "muckety-muck" that of "muck-a-muck".
  ///
  /// Withdrawn rather than repaired: without its entry each reads part by
  /// part, in full, and there is no measured reading to put in its place,
  /// in capitals too (`holdsHyphenatedWord`).
  /// They were reachable all along, wherever the tagger let a hyphen stay in
  /// its group ("The post-bellum South." read `ðə bˈɛləm sˈWθ`), and
  /// `joinsListedCompound` would reach the ones with an unreadable part
  /// everywhere. Found by counting the vowels of every hyphenated gold entry
  /// against its part-by-part reading.
  static func truncatedCompoundGolds(british: Bool) -> Set<String> {
    british
      ? [
        "Benue-Congo", "Hubli-Dharwar", "Pretoria-Witwatersrand-Vereeniging", "Schleswig-Holstein",
        "Sub-Boreal", "concavo-concave", "muckety-muck", "post-bellum", "post-chaises"
      ]
      : ["washer-dryer"]
  }

  static func supplementalGolds(british: Bool) -> [String: Any] {
    let fiance = british ? "fiˈɒnsA" : "fiˈɑnsA"
    let naive = british ? "nIˈiːv" : "nɑˈiv"
    let robotaxi = british ? "ɹˌQbətˈaksi" : "ɹˌObətˈæksi"
    let robotaxis = british ? "ɹˌQbətˈaksiːz" : "ɹˌObətˈæksiz"
    let uberBrand = british ? "ˈuːbə" : "ˈubəɹ"
    let uberLowercase = british ? uberBrand : "ˈʌbəɹ"
    let ubers = british ? "ˈuːbəz" : "ˈubəɹz"
    let donald = british ? "dˈɒnᵊld" : "dˈɑnəld"
    let ronald = british ? "ɹˈɒnᵊld" : "ɹˈɑnəld"
    let immature = british ? "ˌɪməʧˈʊə" : "ˌɪməʧˈʊɹ"

    return [
      // Measured before: fiancé → US fiˈɑŋk, GB fɪˈaŋk;
      // fiancée → US fiˈænsɪə, GB fɪˈaŋki. The silver-tier
      // "fiancing" readings (US fiˈɑnsAɪŋ, GB fiˈɒnsAɪŋ) supply the
      // shared base without inventing a phoneme string. After, both spellings
      // read US fiˈɑnsA and GB fiˈɒnsA.
      "fiancé": fiance,
      "FIANCÉ": fiance,
      "fiancée": fiance,
      "FIANCÉE": fiance,
      // Measured before: naïve → US/GB nˈAv ("nave"). The existing
      // gold `naive` entry supplies both columns: US nɑˈiv, GB nIˈiːv.
      // Canonical composition in `transcribe` also makes this cover decomposed
      // diaeresis input without a second spelling-specific path.
      "naïve": naive,
      "NAÏVE": naive,
      // `robotaxi` is a missing common noun, while the final `-taxis` spelling
      // is already a large scientific family pronounced /tæksɪs/. Keep the
      // repair exact: the singular comes from Misaki's working Title-case
      // fallback; its plural ending comes from gold `taxis`. Measured before
      // Robotaxis → US ɹˌObətˈæksɪs, GB ɹˌQbətˈaksɪs; after it is
      // US ɹˌObətˈæksiz, GB ɹˌQbətˈaksiːz.
      "robotaxi": robotaxi,
      "robotaxis": robotaxis,
      // Missing from every lexicon tier, the brand fell through by casing:
      // Uber → US jˈubəɹ / GB jˈuːbə, while UBER spelled four letters. The
      // lowercase American adjective already read correctly as ˈʌbəɹ, so keep
      // that exact spelling while Title/all-caps brand forms use gold `goober`
      // without its /g/ onset. British uses the same /uː/ stem in both roles.
      "uber": uberLowercase,
      "Uber": uberBrand,
      "UBER": uberBrand,
      "ubers": ubers,
      "Ubers": ubers,
      "UBERS": ubers,
      // Measured before, the fallback gave the whole `-onald` name family
      // the GOAT vowel: Donald was US dˈOnᵊld / GB dˈQnᵊld and Ronald was
      // US ɹˈOnᵊld / GB ɹˈQnᵊld. `/usr/share/dict/words` contains exactly
      // those two `-onald` names. Gold `McDonald` supplies the dialect-specific
      // tail (US dˈɑnəld, GB dˈɒnᵊld); gold `Don` and `Ron` independently
      // confirm each onset. Lowercase keys let `growDictionary` derive Title
      // case, while the ordinary all-caps fallback reaches the same entries.
      "donald": donald,
      "ronald": ronald,
      // Prefer the affricated variants listed by Cambridge for both dialects.
      // The upstream family used US t / GB tj (immature: ˌɪmətˈʊɹ /
      // ˌɪmətjˈʊə). Keep each vowel and stress, and use the ʧ that gold
      // already uses in mature, maturity and prematurity.
      "immature": immature,
      "immaturely": immature + "li",
      "immaturity": british ? "ˌɪməʧˈʊəɹɪti" : "ˌɪməʧˈʊɹəɾi",
      // The cosponsor family lacks a base entry and its silver `cosponsoring`
      // is US kˈɑspənsəɹɪŋ / GB kˈɒspənsəɹɪŋ. Copy the measured
      // co-sponsor/co-sponsoring/co-sponsorship readings, including stress,
      // into gold so the bad silver form cannot outrank the corrected stem.
      // Other co- words retain their own lexical boundaries and readings.
      "cosponsor": british ? "kˌQspˈɒnsə" : "kˌOspˈɑnsəɹ",
      "cosponsoring": british ? "kˌQspˈɒnsəɹɪŋ" : "kˌOspˈɑnsəɹɪŋ",
      "cosponsorship": british ? "kˌQspˈɒnsəʃɪp" : "kˌOspˈɑnsəɹʃˌɪp",
      "niño": british ? "nˈiːnjQ" : "nˈinjO",
      // In no tier, so it was spelled: `ʤˌiˌAˌApˈi`. Said as a word it is
      // gold's `gap`. "Non-GAAP" used to reach that reading through the
      // fallback, which read the whole group (`nˌɑnɡˈæp`, British
      // `nɒnɡˈɑːp`); `holdsHyphenatedWord` now reads what follows "non-" as
      // it reads alone, so the entry is what keeps "non-GAAP" from being
      // "non" and four letters.
      "GAAP": british ? "ɡˈap" : "ɡˈæp"
    ]
  }
    
  /// Grows a dictionary by adding capitalized / lowercase variants of existing word keys
  private static func growDictionary(_ d: [String: Any]) -> [String: Any] {
    // "Inefficient but correct."
    var e: [String: Any] = [:]
    
    for (k, v) in d {
      if k.count < 2 {
          continue
      }

      let lower = k.lowercased()
      if k == lower {
        if k != k.capitalized {
            e[k.capitalized] = v
        }
      } else if k == lower.capitalized {
        e[lower] = v
      } else if k.contains("-") {
        // A compound listed in a casing of its own: sentence case ("X-ray",
        // "Blu-ray", "Ku-band") or a lower-case head on a proper noun
        // ("un-American", "al-Qaeda"). Neither branch above keys anything for
        // it, so "x-ray" and "ku-band" missed, a run of capitals had no lower
        // case to fold to ("BLU-RAY" was spelled), and the casing that opens a
        // sentence or a headline missed too ("Un-American", "Blu-Ray"). Keyed
        // here in lower case, with its first letter raised and with every
        // part's first letter raised, the rest as the entry writes it. A key
        // set in capitals is one of these too ("CD-ROM", "MS-DOS"), so its
        // lower case now reads from it: "ms-dos" was `ˈɛmzdˈuz`. Empty parts
        // are kept, so a key that ends on a hyphen would keep it.
        e[lower] = v
        e[k.prefix(1).uppercased() + k.dropFirst()] = v
        e[k.split(separator: "-", omittingEmptySubsequences: false)
          .map { $0.prefix(1).uppercased() + $0.dropFirst() }
          .joined(separator: "-")] = v
        continue
      } else {
        continue
      }

      // `capitalized` raises every part of a hyphenated key ("sci-fi" to
      // "Sci-Fi"), where upstream's `capitalize()` raises the first alone.
      // That is the casing that opens a sentence ("Sci-fi is back."), and
      // `getWord` folds only an unhyphenated word to lower case, so a
      // compound needs the key itself. Where the dictionary lists both
      // casings the lower-case entry supplies it, whichever is met first.
      if k.contains("-"), k == lower || d[lower] == nil {
        e[lower.prefix(1).uppercased() + lower.dropFirst()] = v
      }
    }
    
    // Merge the new dictionary with the original, giving priority to original
    return e.merging(d) { (_, original) in original }
  }
  
  /// Applies stress modifications to phonetic strings
  static func applyStress(_ phoneticString: String?, stress: Double?) -> String? {
    func restress(_ ps: String) -> String {
      let characters = Array(ps)
      var indexedChars: [(Double, Character)] = characters.enumerated().map { (Double($0), $1) }
      
      // Find stress positions and their corresponding vowel positions
      var stressToVowel: [Int: Int] = [:]
      for (i, char) in characters.enumerated() {
        if stresses.contains(char) {
          // Find next vowel after this stress marker
          for j in (i + 1)..<characters.count {
            if Lexicon.vowelSet.contains(characters[j]) {
              stressToVowel[i] = j
              break
            }
          }
        }
      }
      
      // Reposition stress markers
      for (stressIndex, vowelIndex) in stressToVowel {
        let stressChar = indexedChars[stressIndex].1
        indexedChars[stressIndex] = (Double(vowelIndex) - 0.5, stressChar)
      }
      
      // Sort by position and extract characters
      return String(indexedChars.sorted { $0.0 < $1.0 }.map { $0.1 })
    }
    
    guard let phoneticString else { return nil }
    guard let stress else { return phoneticString }
    
    let stresses = Set<Character>([Lexicon.primaryStress, Lexicon.secondaryStress])
          
    if stress < -1 {
      return phoneticString.replacingOccurrences(of: String(Lexicon.primaryStress), with: "")
                           .replacingOccurrences(of: String(Lexicon.secondaryStress), with: "")
    } else if stress == -1 || (stress == 0 || stress == -0.5) && phoneticString.contains(Lexicon.primaryStress) {
      return phoneticString.replacingOccurrences(of: String(Lexicon.secondaryStress), with: "")
                            .replacingOccurrences(of: String(Lexicon.primaryStress), with: String(Lexicon.secondaryStress))
    } else if (stress == 0 || stress == 0.5 || stress == 1) && !phoneticString.contains(where: { stresses.contains($0) }) {
      if !phoneticString.contains(where: { Lexicon.vowelSet.contains($0) }) {
        return phoneticString
      }
      return restress(String(Lexicon.secondaryStress) + phoneticString)
    } else if stress >= 1 && !phoneticString.contains(Lexicon.primaryStress) && phoneticString.contains(Lexicon.secondaryStress) {
      return phoneticString.replacingOccurrences(of: String(Lexicon.secondaryStress), with: String(Lexicon.primaryStress))
    } else if stress > 1 && !phoneticString.contains(where: { stresses.contains($0) }) {
      if !phoneticString.contains(where: { Lexicon.vowelSet.contains($0) }) {
        return phoneticString
      }
      return restress(String(Lexicon.primaryStress) + phoneticString)
    }
    
    return phoneticString
  }
  
  func transcribe(_ token: MToken, pennTag: String?, ctx: TokenContext) -> (String?, Int?) {
    var word = token.text
    if let alias = token.`_`.alias { word = alias }
    word = word.replacingOccurrences(of: String(UnicodeScalar(8216)!), with: "'")
               .replacingOccurrences(of: String(UnicodeScalar(8217)!), with: "'")
    word = word.precomposedStringWithCompatibilityMapping
    
    word = String(word.map { unicodeNumericIfNeeded($0) } )
    
    let stress: Double? = (word == word.lowercased() ? nil : (word == word.uppercased() ? capStresses.1 : capStresses.0))
    let tag = EnglishPOSTag(lexicalClass: token.tag, penn: pennTag)
    let res = getWord(word, tag: tag, stress: stress, ctx: ctx, isHead: token.`_`.is_head)
    if let phoneme = res.phoneme {
      return (Lexicon.applyStress(appendCurrency(phoneme, currency: token.`_`.currency), stress: token.`_`.stress), res.rating)
    } else if isNumber(word: word, is_head: token.`_`.is_head) {
      let num = getNumber(word, currency: token.`_`.currency, is_head: token.`_`.is_head, num_flags: token.`_`.num_flags)
      return (Lexicon.applyStress(num.0, stress: token.`_`.stress), num.1)
    } else if !word.unicodeScalars.allSatisfy({ Lexicon.lexiconOrdinals.contains(Int($0.value)) }) {
      return (nil, nil)
    }
    
    return (nil, nil)
  }
  
  /// Converts Unicode digits to ASCII digits if needed
  private func unicodeNumericIfNeeded(_ c: Character) -> Character {
    guard c.isNumber else { return c }
    
    if let numericValue = c.wholeNumberValue {
      if numericValue >= 0 && numericValue <= 9 {
        return Character("\(numericValue)")
      }
    }
    
    return c
  }
    
  private func getWord(
    _ word: String,
    tag: EnglishPOSTag,
    stress: Double?,
    ctx: TokenContext,
    isHead: Bool = true
  ) -> (phoneme: String?, rating: Int?) {
    let sc = getSpecialCase(word, tag: tag, stress: stress, ctx: ctx, isHead: isHead)
    if sc.phoneme != nil { return sc }
    if let system = operatingSystemName(word, tag: tag, ctx: ctx, isHead: isHead) { return system }
    var candidate = word
    let wl = word.lowercased()
    let nameTagKeepsCase = tag.isProperNoun && word.count <= 7
    let clearsNameTag = nameTagKeepsCase && clearsTheAllCapsBound(word)

    // A token admitted only by `clearsTheAllCapsBound` may not rest on a bare
    // `-d` alone. `stem_ed` strips one from any known stem, which is how "SIMD"
    // and "WASD" would read as "sim" and "was" plus /d/ -- in prose, where both
    // are written in capitals. A regular past tense of a word is spelled -ED.
    // The cost is a word whose only derivation is that bare -d ("COLLARD",
    // "BACKEND"), which stays spelled, as it was before the bound existed.
    if word.count > 1,
       word.replacingOccurrences(of: "'", with: "").allSatisfy({ $0.isLetter }),
       word != word.lowercased(),
       (!nameTagKeepsCase || clearsNameTag),
       golds[word] == nil, silvers[word] == nil,
       (word == word.uppercased() || word.dropFirst().lowercased() == word.dropFirst()),
       (golds[wl] != nil || silvers[wl] != nil
         || [stem_s, stem_ing, stem_contraction].contains(where: { fn in fn(wl, tag, stress, ctx).0 != nil })
         || ((!clearsNameTag || wl.hasSuffix("ed")) && stem_ed(wl, tag: tag, stress: stress, ctx: ctx).0 != nil)
         || (wl.hasSuffix("'") && getWord(String(wl.dropLast()), tag: tag, stress: stress, ctx: ctx).phoneme != nil)) {
      candidate = wl
    }
    
    if isKnown(candidate) {
      return lookup(candidate, tag: tag, stress: stress, ctx: ctx)
    } else if candidate.hasSuffix("s'"), isKnown(String(candidate.dropLast(2)) + "'s") {
      return lookup(String(candidate.dropLast(2)) + "'s", tag: tag, stress: stress, ctx: ctx)
    } else if candidate.hasSuffix("'"), isKnown(String(candidate.dropLast())) {
      return lookup(String(candidate.dropLast()), tag: tag, stress: stress, ctx: ctx)
    }
    
    let s = stem_s(candidate, tag: tag, stress: stress, ctx: ctx)
    if s.phoneme != nil { return s }
    
    let ed = stem_ed(candidate, tag: tag, stress: stress, ctx: ctx)
    if ed.phoneme != nil { return ed }
    
    let ing = stem_ing(candidate, tag: tag, stress: (stress == nil ? 0.5 : stress), ctx: ctx)
    if ing.phoneme != nil { return ing }

    return stem_contraction(candidate, tag: tag, stress: stress, ctx: ctx)
  }
  
  /// The capitalized OS suffix of an operating-system name denotes letters,
  /// not gold's anatomical "os". At 3617c2d a tagger-selected adjective made
  /// visionOS/WatchOS end in `ˌɑs` / `ˌɒs`, and tvOS needed BART outright.
  /// Read the prefix by its lexicon entry (or a short initialism's letters),
  /// and the suffix by the same letter speller as standalone OS. Existing
  /// whole-word entries win, so CHAOS/pathOS and listed iOS stay untouched.
  private func operatingSystemName(
    _ word: String, tag: EnglishPOSTag, ctx: TokenContext, isHead: Bool
  ) -> (phoneme: String?, rating: Int?)? {
    var base = word
    var plural = false
    if base.hasSuffix("'s") {
      base = String(base.dropLast(2))
      plural = true
    } else if base.hasSuffix("OSes") {
      base = String(base.dropLast(2))
      plural = true
    }
    if base == "OS", isHead, let reading = getNNP(base).phoneme {
      return (reading + (plural ? sibilantSuffix(after: reading) : ""), 3)
    }
    guard base.hasSuffix("OS"), base.count > 2,
          base.allSatisfy(\.isLetter),
          golds[base] == nil, silvers[base] == nil,
          golds[base.lowercased()] == nil, silvers[base.lowercased()] == nil else { return nil }
    let wordTag = EnglishPOSTag(lexicalClass: .noun, penn: "NN")
    // A listed inflection is a word too (ZEROS, JUNOS), not an OS suffix.
    guard getWord(base.lowercased(), tag: wordTag, stress: nil, ctx: ctx).phoneme == nil else { return nil }
    let prefix = String(base.dropLast(2))
    // An uninterrupted all-caps spelling has no OS boundary: CHRONOS is a
    // Greek name too. Leave its existing whole-word/initialism path intact;
    // TVOS already spells correctly there, while tvOS supplies a boundary.
    guard prefix.contains(where: \.isLowercase) else { return nil }
    let lower = prefix.lowercased()
    var prefixReading: String?
    var rating: Int? = 3
    let letters = Array(prefix)
    if letters.count > 2, letters[1].isUppercase,
       letters.dropFirst(2).allSatisfy(\.isLowercase),
       let initial = getNNP(String(letters[0]).uppercased()).phoneme,
       let rest = getWord(String(prefix.dropFirst()).lowercased(), tag: tag, stress: nil, ctx: ctx).phoneme {
      // A camel-case initial followed by a word (iPadOS): keep the same
      // internal stress as the existing three-part group, not a stemmer's
      // lowercase reading of "ipad" (IPA plus a past-tense d).
      prefixReading = Self.applyStress(initial, stress: 0).map { $0 + rest }
    } else {
      let head = getWord(lower, tag: tag, stress: nil, ctx: ctx)
      rating = head.rating ?? 3
      if let headPhonemes = head.phoneme {
        prefixReading = Self.applyStress(headPhonemes, stress: -0.5)
      } else if prefix.count <= 3, let spelled = getNNP(prefix.uppercased() + "OS").phoneme {
        // Spell the short initialism and OS together, retaining every
        // letter's secondary stress (TVOS is the measured oracle for tvOS).
        return (spelled + (plural ? sibilantSuffix(after: spelled) : ""), 3)
      }
    }
    guard let prefixReading, let suffixReading = getNNP("OS").phoneme else { return nil }
    let reading = prefixReading + suffixReading
    return (reading + (plural ? sibilantSuffix(after: reading) : ""), rating)
  }

  /// Whether an all-caps token is no longer kept off `getWord`'s lowercase
  /// path by an NNP tag: four letters or more, counted before any apostrophe,
  /// or a contraction. The lowercase path still needs a lowercase reading to
  /// go to, exactly as for any other tag.
  ///
  /// spaCy's tagger is case-sensitive, and in all-caps text it tags nearly
  /// every token NNP ("HE RACED HOME" is PRP NNP NNP). Upstream lets an NNP
  /// reach the lowercase path only past seven letters. A shorter one stays
  /// capitalized, `isKnown` accepts any all-caps letter run, and `lookup`
  /// lowercases it with `isNNP` set. That skips silver, never reaches the
  /// stemmers, and spells a gold word that carries no primary stress. So
  /// "RACED" (silver) read R-A-C-E-D, and so did "DETAILS" (derived from
  /// "detail"), "SHOULD" (gold `ʃˌʊd`) and "YOU'RE" (gold `jʊɹ`).
  ///
  /// Three letters is where acronyms collide with the lexicon: "UPS", "IOS" and
  /// "SOS" derive from "up", "io" and "so", "WHO" is gold `who`, and silver
  /// lists "adp", "dod" and "ing". A three-letter token is therefore still the
  /// tagger's call -- which, inside a run of capitals, is made from the same
  /// text in lower case (`EnglishG2P.allCapsRunTags`), since the tagger calls
  /// almost everything in capitals NNP. Counting before the apostrophe gives a
  /// possessive the same answer as its base: "NASA'S" reads as NASA plus the
  /// clitic, and "ADP'S" stays with "ADP". Every other clitic proves a
  /// contraction, which no acronym takes, so "HE'D" and "YOU'RE" are admitted
  /// whatever their length. `'S` is left to the base because it is the
  /// possessive an acronym takes. It proves a contraction only where gold lists
  /// the whole form ("it's", "he's", "she's", "who's", "let's"). That matters
  /// because curly "IT’S" reaches here as one token, unlike straight "IT'S",
  /// which the tokenizer splits. The clitic is the text after the LAST
  /// apostrophe, so a double contraction ("HE'D'VE") proves one too.
  ///
  /// Measured over 9,208 article sentences uppercased whole: of 9,594
  /// American tokens spelled letter by letter, 4,817 now read as the word
  /// does in its original casing (2,792 plain words, 2,025 contractions and
  /// possessives), and no token that read correctly moved. The same sentences
  /// in their original casing are byte-identical, and so are the readings of
  /// the 2,073 tokens they already wrote in capitals. Known residual: a
  /// four-letter acronym the lexicon itself lists as a word. Silver has
  /// "cpus" and "leds". Prose writes those "CPUs" and "LEDs", which is not
  /// all caps, so only all-caps text reaches them.
  func clearsTheAllCapsBound(_ word: String) -> Bool {
    guard word == word.uppercased() else { return false }
    if let apostrophe = word.lastIndex(of: "'") {
      let clitic = String(word[word.index(after: apostrophe)...])
      if Lexicon.contractionClitics.contains(clitic) { return true }
      if clitic == "S", golds[word.lowercased()] != nil { return true }
    }
    return word.prefix { $0 != "'" }.filter(\.isLetter).count >= 4
  }

  /// Whether `token` is an all-caps word of four letters or more that the
  /// lexicon lists in lower case and not in capitals: "STOCKS", "LINEAR",
  /// but not "NASA" (a gold key of its own) or "GPUS". One is what shows that
  /// a run of capitals is text set in capitals rather than a row of
  /// initialisms.
  func listsAsLowercaseWord(_ token: String) -> Bool {
    guard token.count >= 4, token.allSatisfy(\.isLetter), token == token.uppercased(),
          golds[token] == nil else { return false }
    return listsWord(token.lowercased())
  }

  /// Whether gold or silver has an entry for `word` itself, rather than
  /// reaching it only through a stemmer.
  func listsWord(_ word: String) -> Bool {
    golds[word] != nil || silvers[word] != nil
  }

  /// Whether `getWord` reads the hyphenated `compound` whole, from an entry
  /// for the compound itself: in the casing it is written in, a variant
  /// `growDictionary` made of it, or its lower case under a run of capitals
  /// ("SCI-FI"). That last fold is `lookup`'s, which spells a reading with no
  /// primary stress letter by letter when the tag is NNP, so one is required.
  func listsCompound(_ compound: String) -> Bool {
    if golds[compound] != nil || silvers[compound] != nil { return true }
    guard compound == compound.uppercased(),
          compound.unicodeScalars.allSatisfy({ Lexicon.lexiconOrdinals.contains(Int($0.value)) }),
          let reading = golds[compound.lowercased()] as? String else { return false }
    return reading.contains(Lexicon.primaryStress)
  }

  /// Whether the lexicon reads `word` by itself under `tag`, from an entry or
  /// a stem, rather than leaving it to the fallback network. An unlisted run of
  /// capitals that comes back spelled letter by letter (`getNNP`) is not read:
  /// that is no reading of the word.
  ///
  /// The tag is the token's own because it decides that spelling. A run of
  /// capitals too short to clear the all-caps bound keeps its capitals under
  /// NNP, and `lookup` then folds it to gold alone and spells a reading with no
  /// primary stress: "TO" and "GO" are spelled as proper nouns ("SET-TO" read
  /// `sˈɛttˌiˈO`, "GO-BY" `ʤˌiˈObˌiwˈI`) and read as words under any other tag,
  /// as "AND" in "CUP-AND-RING" is. With no tag a run of capitals is judged as
  /// its lower case.
  func reads(_ word: String, tag: EnglishPOSTag = .none) -> Bool {
    guard let reading = getWord(word, tag: tag, stress: nil, ctx: TokenContext()).phoneme else { return false }
    guard word.count > 1, word != word.lowercased(), word == word.uppercased(), golds[word] == nil else {
      return true
    }
    return reading != getNNP(word).phoneme
  }

  /// Whether gold lists `token`'s capitals with a reading of their own that
  /// the lower-case word does not share: "AI" beside British "ai" (the
  /// sloth), "DOS" beside "dos", "GNU" beside "gnu". Not "NASA" or "POP",
  /// which read as their lower case does.
  func listsCapitalsApart(_ token: String) -> Bool {
    guard let capitals = golds[token] as? String else { return false }
    let lower = token.lowercased()
    guard let word = golds[lower] ?? silvers[lower] else { return false }
    return (word as? String) != capitals
  }

  /// Whether gold records `token` as an initialism as well as a word: an
  /// ALL-CAPS key that reads as a word unless tagged a noun ("US", "IT",
  /// "OS", "ID", "SAT"). A noun tag spells it.
  func isInitialismEntry(_ token: String) -> Bool {
    guard let senses = golds[token] as? [String: String?], let noun = senses["NOUN"] else { return false }
    return noun == nil
  }

  /// Whether gold keys `token`'s reading on its part of speech: a heteronym
  /// such as "use", "close" or "live", whose tag chooses between two words,
  /// or an initialism entry (`isInitialismEntry`), whose tag chooses between
  /// the word and its letters. A spelling gold lists in capitals as a plain
  /// string reads that string whatever its tag.
  func readsByPartOfSpeech(_ token: String) -> Bool {
    for key in [token, token.lowercased()] {
      guard let entry = golds[key] else { continue }
      guard let senses = entry as? [String: String?] else { return false }
      return senses.keys.contains { $0 != "DEFAULT" && $0 != "None" }
    }
    return false
  }

  /// The upper-cased text after a contraction's apostrophe: 'D, 'LL, 'M,
  /// 'RE, 'VE, and N'T's T. `'S` is deliberately absent.
  private static let contractionClitics: Set<String> = ["D", "LL", "M", "RE", "T", "VE"]

  private func getSpecialCase(
    _ word: String,
    tag: EnglishPOSTag,
    stress: Double?,
    ctx: TokenContext,
    isHead: Bool
  ) -> (phoneme: String?, rating: Int?) {
    if tag.lexicalClass == .punctuation, let target = Lexicon.addSymbols[word] {
      return lookup(target, tag: .none, stress: -0.5, ctx: ctx)
    } else if let sym = Lexicon.symbolSet[word] {
      return lookup(sym, tag: .none, stress: nil, ctx: ctx)
    } else if word.contains(where: { $0.isLetter }),
              word.trimmingCharacters(in: CharacterSet(charactersIn: ".")).contains(".") {
      // Acronyms like "M.R.C.S." or "C.C.H." — each dot-separated chunk is
      // short. Requires at least one letter so decimal numbers ("25.10",
      // "6.17") fall through to getNumber instead of being silently
      // mapped to an empty phoneme by getNNP.
      if Lexicon.isDottedAcronym(word) {
        return getDottedAcronym(word, isHead: isHead)
      }
    } else if word == "a" || word == "A" {
      // Upstream misaki reads a bare "a"/"A" as the LETTER NAME unless spaCy
      // tagged it DT (en.py:174-175, `return 'ɐ' if tag == 'DT' else 'ˈA', 4`).
      // "A" is /eɪ/ in this alphabet, so that else branch is a primary-stressed
      // "AY" — which is exactly how English marks an *emphatic* article, and so
      // reads to a listener as misplaced emphasis rather than as a wrong vowel.
      //
      // spaCy earns that strict test. NLTagger does not: it is coarse enough
      // that this port already pins one such miss with withKnownIssue
      // (past-tense "read"), and `.nameTypeOrLexicalClass` is a HYBRID scheme —
      // whenever Apple's NER claims a span it returns a name-type tag INSTEAD
      // of the lexical class, so an article swallowed by an entity can never be
      // `.determiner`. On-device Kokoro voiced the article as "AY" throughout
      // an article while the server (same misaki, spaCy tags) did not.
      //
      // Deliberate divergence from upstream: invert which reading needs proof.
      // Default to the article and require POSITIVE evidence for the letter
      // name, instead of defaulting to the letter name and treating one tag
      // value as the only escape. The evidence is a capitalized "A" carrying
      // the LEXICAL tag `.noun`.
      //
      // Two properties do the work, and both are about which way the tagger
      // fails rather than about it being right:
      //
      //   * `.noun` is a lexical class, so NLTagger only reports it when NER
      //     did NOT claim the span. The name-type values — the ones that
      //     shadow the lexical class — are therefore not evidence, which is
      //     precisely the swallowed-article case above. Do NOT widen this to
      //     `isProperNoun`.
      //   * Every OTHER tag now reads as the article, where upstream read all
      //     of them as the letter name. A lowercase "a" can never take the
      //     letter reading at all. So a tagger that is merely *wrong* lands on
      //     "ɐ", and only a tagger that is confidently, specifically nominal
      //     lands on "ˈA".
      //
      // Measured over the corpus in DeterminerTagTests, this is never worse
      // than upstream on any input and strictly better on several: it fixes
      // every article followed by a mid-phrase mark, which an earlier attempt
      // at this rule (evidence = `ctx.futureVowel == nil`) got wrong, because
      // `tokenContext` clears futureVowel for ANY of `; : , . ! ? — …` and not
      // just for a terminator — so `A “smart” speaker` and `A — rare —
      // solution` were voiced with the emphatic article this branch exists to
      // remove.
      //
      // Two costs, both shared with upstream rather than introduced here:
      //
      //   * A letter name NLTagger calls `.determiner` reads as the article
      //     ("Vitamin A", "Section A", "Team A"). Pinned with withKnownIssue in
      //     DeterminerTagTests, so it fires if a finer POS source ever lands —
      //     the same wall as past-tense "read".
      //   * A period with no following space fuses in NLTagger ("thing.A" comes
      //     back as ONE `.noun` token) and `retokenize` copies that tag onto the
      //     subtokens, so the "A" is read as the letter. Also pinned.
      //
      // Either way a caller can force the reading with a `[A](/ˈA/)` override,
      // which resolves at rating 5 and never reaches this lexicon at all.
      if let penn = tag.penn {
        return penn == "DT" ? ("ɐ", 4) : ("ˈA", 4)
      }
      if word == "A" && tag.lexicalClass == .noun { return ("ˈA", 4) }
      return ("ɐ", 4)
    } else if ["am", "Am", "AM"].contains(word) {
      if tag.resolvedPenn(for: word)?.hasPrefix("NN") == true {
        return getNNP(word)
      }
      
      if ctx.futureVowel == nil || word != "am" || (stress != nil && stress! > 0) {
        if let v = golds["am"] as? String { return (v, 4) }
      }
      return ("ɐm", 4)
    } else if ["an", "An", "AN"].contains(word) {
      if word == "AN", tag.resolvedPenn(for: word)?.hasPrefix("NN") == true {
        return getNNP(word)
      }
      return ("ɐn", 4)
    } else if word == "I", let lexicalClass = tag.lexicalClass,
              isPersonalPrononun(tag: lexicalClass, token: word) {
      return (String(Lexicon.secondaryStress) + "I", 4)
    } else if ["by", "By", "BY"].contains(word), getParentTag(tag, token: word) == "ADV" {
      return ("bˈI", 4)
    } else if ["to", "To"].contains(word) || (word == "TO" && tag.lexicalClass == .preposition) {
      let chosen: String
      if ctx.futureVowel == nil {
        chosen = (golds["to"] as? String) ?? "to"
      } else if ctx.futureVowel == false {
        chosen = "tə"
      } else {
        chosen = "tʊ"
      }
      return (chosen, 4)
    } else if ["in", "In"].contains(word) || (word == "IN" && !tag.isProperNoun) {
      let s = (ctx.futureVowel == nil || tag.lexicalClass != .preposition) ? String(Lexicon.primaryStress) : ""
      return (s + "ɪn", 4)
    } else if ["the", "The"].contains(word) || (word == "THE" && tag.lexicalClass == .determiner) {
      return (ctx.futureVowel == true ? "ði" : "ðə", 4)
    } else if tag.lexicalClass == .preposition,
              word.range(of: "(?i)vs\\.?$", options: .regularExpression) != nil {
      return lookup("versus", tag: .none, stress: nil, ctx: ctx)
    } else if ["used", "Used", "USED"].contains(word) {
      if (tag.lexicalClass == .verb || tag.lexicalClass == .adjective) && ctx.futureTo {
        if let m = golds["used"] as? [String: String?], let v = m["VBD"] as? String { return (v, 4) }
      }
      if let m = golds["used"] as? [String: String?], let v = m["DEFAULT"] as? String { return (v, 4) }
    }
    
    return (nil, nil)
  }
    
  private func lookup(
    _ w: String,
    tag: EnglishPOSTag,
    stress: Double?,
    ctx: TokenContext?
  ) -> (phoneme: String?, rating: Int?) {
    var word = w
    var isNNP: Bool? = nil
    if word == word.uppercased(), golds[word] == nil {
      word = word.lowercased()
      isNNP = tag.isProperNoun
    }
    var phoneticString: Any? = golds[word]
    var rating = 4
    if phoneticString == nil, isNNP != true {
      phoneticString = silvers[word]
      rating = 3
    }
    
    if let phonemeDict = phoneticString as? [String: String?] {
      // Mirrors misaki en.py:229-238:
      //
      //   if ctx and ctx.future_vowel is None and 'None' in ps: tag = 'None'
      //   elif tag not in ps:                                   tag = get_parent_tag(tag)
      //   ps = ps.get(tag, ps['DEFAULT'])
      //
      // Two bugs previously lived here. The pre-pause branch assigned "XX",
      // which is `getParentTag`'s *nil-tag* sentinel and matches no lexicon
      // key, so it silently fell through to DEFAULT — costing the stressed
      // phrase-final form of the 32 gold entries that carry a "None" variant
      // (be/have/this/there/will/would/can/could/…). And `getParentTag` was
      // applied unconditionally, collapsing VBD/VBN/VBP to VERB *before*
      // lookup, so homographs keyed on the raw Penn tag — read, wound,
      // reread, that — could never resolve.
      let resolvedTag: String?
      if let ctx = ctx, ctx.futureVowel == nil, phonemeDict["None"] != nil {
        resolvedTag = "None"
      } else if let rawTag = tag.resolvedPenn(for: w), phonemeDict[rawTag] != nil {
        resolvedTag = rawTag
      } else {
        resolvedTag = getParentTag(tag, token: w)
      }
      phoneticString = phonemeDict[resolvedTag ?? "DEFAULT"] ?? phonemeDict["DEFAULT"] ?? nil
    }
    
    if phoneticString == nil || (isNNP == true && !(phoneticString as? String ?? "").contains(Lexicon.primaryStress)) {
      let nn = getNNP(word)
      if nn.phoneme != nil { return nn }
    }
    
    let applied = Lexicon.applyStress(phoneticString as? String, stress: stress)
    return (applied, rating)
  }
  
  private func getParentTag(_ tag: EnglishPOSTag, token: String?) -> String? {
    guard let pennTag = tag.resolvedPenn(for: token) else { return "XX" }
    if pennTag.hasPrefix("VB") { return "VERB" }
    if pennTag.hasPrefix("NN") { return "NOUN" }
    if pennTag.hasPrefix("ADV") || pennTag.hasPrefix("RB") { return "ADV" }
    if pennTag.hasPrefix("ADJ") || pennTag.hasPrefix("JJ") { return "ADJ" }
    return "XX"
  }
  
  /// Whether `word` has a dotted acronym's shape, "M.R.C.S." or "e.g.": a
  /// letter in it, a dot inside it and no more than two characters between
  /// dots. The one test for both callers: `EnglishG2P.retokenize` keeps such
  /// a token whole, and `getSpecialCase` reads it, and every slice of a
  /// subtoken group that has the shape, through `getDottedAcronym`.
  ///
  /// The shape is wider than an acronym. Upstream asks for letters alone
  /// (`word.replace('.', '').isalpha()`); here a figure beside a letter has
  /// it too ("v0.5", "No.5", the slice "1.5e" of "1.5e5"), and so does an
  /// acronym with a hyphen, an apostrophe or an ampersand in it ("C.-C.",
  /// "O.K.'d", "S.&P."). Narrowed to upstream's, those would be subtokenized,
  /// which in this port makes a mark of every dot and hands a part the
  /// lexicon cannot read to the fallback with its whole group: "S.&P." read
  /// `ˈɛs.ænd pˈi.` and "Ch.3" `ʧˈɑŋ`. So the shape is kept, and what is read
  /// in it is widened instead.
  static func isDottedAcronym(_ word: String) -> Bool {
    guard word.contains(where: \.isLetter),
          word.trimmingCharacters(in: CharacterSet(charactersIn: ".")).contains(".") else { return false }
    return word.split(separator: ".").allSatisfy { $0.count < 3 }
  }

  /// Reads a word of a dotted acronym's shape: its letters spelled, and what
  /// stands among them that has a reading of its own read too, a figure and
  /// a symbol the lexicon has a word for.
  ///
  /// `getNNP` spells a word by its letters and drops every other character
  /// without a trace, and it was handed the whole word. So a figure beside a
  /// letter was that letter and nothing more: "v0.5" was `vˈi`, "0.5x" `ˈɛks`,
  /// "No.5" `ˌɛnˈO`, "F.2" `ˈɛf`, and the slice "1.5e" made `ˈi fˈIv` of
  /// "1.5e5". A "%" or an "&" went the same way ("XX.X%", "S.&P.").
  ///
  /// The word is cut as the subtokenizer cuts it. A figure is read as
  /// `getNumber` reads one, as a head only where the word is one and nothing
  /// read stands in front of the figure. A symbol in `symbolSet` is read as
  /// its word. Everything else is a stretch of letters, dots and marks,
  /// which `getNNP` spells as it always did, so a word with neither a figure
  /// nor such a symbol in it reads exactly as before. A figure `getNumber`
  /// has no reading for is passed over, as every figure was.
  private func getDottedAcronym(_ word: String, isHead: Bool) -> (phoneme: String?, rating: Int?) {
    guard word.contains(where: { $0.isNumber || Lexicon.symbolSet[String($0)] != nil }) else {
      return getNNP(word)
    }
    var readings: [(phoneme: String, rating: Int)] = []
    var letters = ""
    func spellLetters() {
      if let spelled = getNNP(letters).phoneme { readings.append((spelled, 3)) }
      letters = ""
    }

    let text = word as NSString
    let pieces = EnglishG2P.subtokenizeRegex.matches(in: word, range: NSRange(location: 0, length: text.length))
      .map { text.substring(with: $0.range) }
    for piece in pieces {
      if piece.contains(where: \.isNumber) {
        spellLetters()
        // The figure heads where the word does and nothing read stands in
        // front of it ("~.5x" is "point five", "No.5" is "five"). A hyphen in
        // front is its sign only there, as `isNumber` has it. In a slice
        // that opens on one it is a joiner: "-0.6b", tried on the way through
        // "parakeet-en-0.6b".
        let heads = isHead && readings.isEmpty
        let digits = piece.hasPrefix("-") && !heads ? String(piece.dropFirst()) : piece
        let figure = getNumber(digits, currency: nil, is_head: heads, num_flags: "")
        if let phoneme = figure.0, let rating = figure.1 { readings.append((phoneme, rating)) }
      } else if let symbol = Lexicon.symbolSet[piece],
                let spoken = lookup(symbol, tag: .none, stress: nil, ctx: nil).phoneme {
        spellLetters()
        readings.append((spoken, 4))
      } else {
        letters += piece
      }
    }
    spellLetters()

    guard !readings.isEmpty else { return (nil, nil) }
    return (readings.map(\.phoneme).joined(separator: " "), readings.map(\.rating).min())
  }

  /// Spells out acronyms, abbreviations and proper nouns letter-by-letter
  private func getNNP(_ word: String) -> (phoneme: String?, rating: Int?) {
    let pieces: [String?] = word.compactMap { ch in
      if ch.isLetter {
        let s = String(ch).uppercased()
        if let v = golds[s] as? String { return v }
      }
      return nil
    }
    
    if pieces.isEmpty || pieces.contains(where: { $0 == nil }) { return (nil, nil) }

    let joined = Lexicon.applyStress(pieces.compactMap{ $0 }.joined(separator: ""), stress: 0)
    if let joined {
      let ps = joined.replacingLastOccurrence(of: Lexicon.secondaryStress, with: Lexicon.primaryStress)
      return (ps, 3)
    }
  
    return (nil, nil)
  }
  
  /// The most parts a hyphenated run is judged by: gold's longest hyphenated
  /// key has seven. A longer run of capitals is a letter run, as it always
  /// was. Without the bound a run one subtoken group holds whole falls to the
  /// group's part-by-part walk, which is cubic: 400 parts joined by "'-" took
  /// 59 s, and 0.009 s as letters.
  private static let longestHyphenatedRun = 7

  /// Whether `word` is hyphenated and is more than a run of letters: it holds
  /// a word of four letters or more that the lexicon lists, or it opens on a
  /// hyphen that is a separator.
  ///
  /// `isKnown` takes any run of capitals for a letter run, hyphens and all,
  /// and `getNNP` then spells every part of it: "POST-BELLUM" read
  /// P-O-S-T-B-E-L-L-U-M, "NON-SPEECH" nine letters, and "COVID-19" and
  /// "NASDAQ-100" C-O-V-I-D and N-A-S-D-A-Q, since each opens on such a run.
  /// With a word in it the run is a compound the lexicon does not list, and
  /// unknown it falls to its parts. Four letters is the bound
  /// `clearsTheAllCapsBound` draws, for its reason: a shorter run of capitals
  /// is where initialisms collide with words, so "ELM-270M" and "CC-BY" stay
  /// letters, as they were. The word is one the lexicon LISTS, in capitals or
  /// in lower case. A stem is not enough: "simd" reads as "sim" and a past
  /// tense, and "SIMD-128" came out "simmed".
  ///
  /// A hyphen in front is a separator, not a letter: "-WI-FI", "-U-S-",
  /// "-NATO" and "-A", each tried on the way to what follows the hyphen, were
  /// spelled, which stranded the "non" before them and sent the whole group
  /// to the fallback ("non-WI-FI" `nˌɑnwˌI`, "non-U-S-" `nˌɑnjus`), and
  /// spelled "pro-NATO". The exception is the same short run: two or three
  /// capitals the lexicon also reads as a word are an initialism here, and
  /// spelling them with the hyphen is what reads "pre-CO2" and "anti-ICE"
  /// as letters rather than as "co" and "ice".
  ///
  /// Single letters between hyphens are still a run: "U-S-" is how a caller
  /// that has replaced an acronym's periods writes "U.S.", and read as two
  /// parts it takes its stress on the first (`jˈuˌɛs` for `jˌuˈɛs`); "e-" is
  /// how the "e" of "2.3e-5" is reached, and without it the figure before it
  /// was lost. A run with no word in it is still letters too ("LS-EEND").
  private func holdsHyphenatedWord(_ word: String) -> Bool {
    guard word.contains("-") else { return false }
    let parts = word.split(separator: "-")
    guard parts.count <= Lexicon.longestHyphenatedRun else { return false }
    if word.hasPrefix("-") {
      let rest = word.dropFirst()
      return !((2...3).contains(rest.count) && rest.allSatisfy(\.isLetter) && reads(rest.lowercased()))
    }
    return parts.contains { $0.count > 3 && (golds[String($0)] != nil || listsWord($0.lowercased())) }
  }

  private func isKnown(_ word: String) -> Bool {
    if golds[word] != nil || Lexicon.symbolSet[word] != nil || silvers[word] != nil { return true }
    
    if !word.allSatisfy({ ch in
      if let v = ch.unicodeScalars.first?.value {
        return Lexicon.lexiconOrdinals.contains(Int(v))
      }
      return false
    }) {
      return false
    }
    
    if word.count == 1 { return true }
    if word == word.uppercased(), golds[word.lowercased()] != nil { return true }
    let idx = word.index(after: word.startIndex)
    return word[idx...].uppercased() == word[idx...] && !holdsHyphenatedWord(word)
  }
  
  private func stem_s(
    _ word: String,
    tag: EnglishPOSTag,
    stress: Double?,
    ctx: TokenContext?
  ) -> (phoneme: String?, rating: Int?) {
    guard word.count >= 3, word.hasSuffix("s") else { return (nil, nil) }
    var stem: String?
    
    // A possessive clitic must lose both apostrophe and `s` before the generic
    // plural path is considered. For an all-caps word such as `NASA's`,
    // `isKnown("NASA'")` accepts the capitalized fallback shape; looking that
    // pseudo-stem up then spells N-A-S-A. Resolving the explicit possessive
    // first preserves the base lexicon reading and only pluralizes its final
    // phoneme, matching the deployed Python frontend (`nˈæsə` → `nˈæsəz`).
    if word.hasSuffix("'s"), isKnown(String(word.dropLast(2))) {
      stem = String(word.dropLast(2))
    } else if !word.hasSuffix("ss"), isKnown(String(word.dropLast())) {
      stem = String(word.dropLast())
    } else if word.count > 4 && word.hasSuffix("es") && !word.hasSuffix("ies"),
              isKnown(String(word.dropLast(2))) {
      stem = String(word.dropLast(2))
    } else if word.count > 4 && word.hasSuffix("ies"), isKnown(String(word.dropLast(3)) + "y") {
      stem = String(word.dropLast(3)) + "y"
    }
    
    guard let s = stem else { return (nil, nil) }
    let looked = lookup(s, tag: tag, stress: stress, ctx: ctx)
    return (pluralizeS(looked.0), looked.1)
  }
  
  /// The `s` / `z` / `ᵻz` choice, by voicing assimilation onto whatever
  /// precedes it. Factored out of `pluralizeS` so the forced-phoneme path in
  /// `EnglishG2P` can reach the same rule instead of carrying a second copy —
  /// a clitic split off from its stem is the one place this has to be applied
  /// from outside the stemmers.
  func sibilantSuffix(after stem: String) -> String {
    if let last = stem.last, "ptkfθ".contains(last) { return "s" }
    if let last = stem.last, "szʃʒʧʤ".contains(last) { return (british ? "ɪ" : "ᵻ") + "z" }
    return "z"
  }

  private func pluralizeS(_ stem: String?) -> String? {
    guard let stem = stem, !stem.isEmpty else { return nil }
    return stem + sibilantSuffix(after: stem)
  }
  
  private func pastEd(_ stem: String?) -> String? {
    guard let stem = stem, !stem.isEmpty else { return nil }
    if let last = stem.last, "pkfθʃsʧ".contains(last) { return stem + "t" }
    if stem.hasSuffix("d") { return stem + (british ? "ɪ" : "ᵻ") + "d" }
    if !stem.hasSuffix("t") { return stem + "d" }
    if british || stem.count < 2 { return stem + "ɪd" }
    if let penult = stem.dropLast().last, Lexicon.usTaus.contains(penult) { return String(stem.dropLast()) + "ɾᵻd" }
    return stem + "ᵻd"
  }

  private func stem_ed(
    _ word: String,
    tag: EnglishPOSTag,
    stress: Double?,
    ctx: TokenContext?
  ) -> (phoneme: String?, rating: Int?) {
    guard word.count >= 4, word.hasSuffix("d") else { return (nil, nil) }
    var stem: String?
    
    if !word.hasSuffix("dd"), isKnown(String(word.dropLast())) {
      stem = String(word.dropLast())
    } else if word.count > 4 && word.hasSuffix("ed") && !word.hasSuffix("eed"), isKnown(String(word.dropLast(2))) {
      stem = String(word.dropLast(2))
    } else if word.count > 4 && word.hasSuffix("ied"), isKnown(String(word.dropLast(3)) + "y") {
      // The `-ies` counterpart `stem_s` already has. Without it no branch above
      // can reach a `-y` verb's past tense: "copied" offers only "copie" and
      // "copi", neither a word, so the whole form fell through to the BART
      // fallback -- which reads a SPELLING and answered `kˈOpid`, the
      // "cope" vowel. Most `-ied` spellings the network happens to guess right,
      // which is why this went unnoticed; "copied" is the one where a silent-e
      // cousin ("cope", "coped") is what the spelling most resembles.
      //
      // Bounded by the same guard as `stem_s`: the `-y` stem must itself be
      // known, so a word that merely ends in "ied" without being a `-y` past
      // tense ("monied") declines here and falls through exactly as before. The
      // `count > 4` floor keeps the one-syllable set ("died", "tied", "vied",
      // "lied") out, where dropping three characters leaves no stem at all.
      stem = String(word.dropLast(3)) + "y"
    }
    
    guard let s = stem else { return (nil, nil) }
    let looked = lookup(s, tag: tag, stress: stress, ctx: ctx)
    return (pastEd(looked.0), looked.1)
  }
  
  private func progIng(_ stem: String?) -> String? {
    guard let stem = stem, !stem.isEmpty else { return nil }
    
    if british {
      if let last = stem.last, "əː".contains(last) { return nil }
    } else {
      if stem.count > 1, stem.hasSuffix("t"), let penult = stem.dropLast().last, Lexicon.usTaus.contains(penult) {
        return String(stem.dropLast()) + "ɾɪŋ"
      }
    }
    
    return stem + "ɪŋ"
  }

  private func stem_ing(
    _ word: String,
    tag: EnglishPOSTag,
    stress: Double?,
    ctx: TokenContext?
  ) -> (phoneme: String?, rating: Int?) {
    guard word.count >= 5, word.hasSuffix("ing") else { return (nil, nil) }
    var stem: String?
    
    // The silent-e stem is tried FIRST, which is the reverse of the order the
    // other two stemmers use, because English orthography makes the two
    // candidates asymmetric rather than merely alternative. A bare stem keeps
    // its own spelling before `-ing` only when its final syllable is
    // unstressed ("benefit" -> "benefiting"); a stressed one doubles its final
    // consonant ("automat" -> "automatting"), and a silent `e` is itself a
    // stress-and-tense-vowel marker, so a known `Xe` is strong evidence that
    // `Xing` is that verb rather than `X`.
    //
    // Order only decides anything when BOTH stems are known, and there the
    // bare stem was wrong: "automating" resolved through "automat" -- the
    // vending-machine restaurant, a real gold entry -- and read
    // "auto-MATT-ing", and "curing" resolved through "cur", the mongrel dog,
    // and read `kˈɜɹɪŋ` instead of `kjˈʊɹɪŋ`. Where only one stem is known
    // nothing moves, which is why the ordinary unstressed-final set
    // ("targeting", "marketing", "focusing") is untouched: they have no `-e`
    // counterpart to find.
    //
    // The doubled-consonant branch stays last. It is the spelling that already
    // says the bare stem was meant, so it can only be reached once neither of
    // the two single-consonant readings resolved.
    if isKnown(String(word.dropLast(3)) + "e") {
      stem = String(word.dropLast(3)) + "e"
    } else if word.count > 5, isKnown(String(word.dropLast(3))) {
      stem = String(word.dropLast(3))
    } else if word.count > 5, word.range(of: #"([bcdgklmnprstvxz])\1ing$|cking$"#, options: .regularExpression) != nil, isKnown(String(word.dropLast(4))) {
      stem = String(word.dropLast(4))
    }
    
    guard let s = stem else { return (nil, nil) }
    let looked = lookup(s, tag: tag, stress: stress, ctx: ctx)
    return (progIng(looked.phoneme), looked.rating)
  }

  /// A contraction the lexicon does not list whole, read as its host followed
  /// by the clitic `ContractionClitics` derives for that host's final sound.
  ///
  /// It runs on the grouped word before the grouped-word loop tries the clitic
  /// alone, which is what keeps "'re" off the gold word "re", and it is what an
  /// all-caps contraction reaches at all, since spaCy leaves "SHOULD'VE" one
  /// token. The host is read in full, so "he'd've" rests on gold "he'd".
  ///
  /// Before a listed clitic the host is read as the grouped-word loop read
  /// it, after the clitic: a following sound, never a pause, so "there'll"
  /// keeps the reading it always had. A derived clitic had no earlier reading
  /// to keep, and there a host before a pause takes its pre-pause variant, as
  /// the whole gold form does: "than I could've." is `kˈʊdəv`, and "than I
  /// would've." is now `wˈʊdəv` rather than an unstressed `wʊdəv`.
  ///
  /// Known residuals, both in all caps only. A host gold lists only in
  /// capitals ("FEMA", "HIPAA") is read from its lowercase and misses, so
  /// "FEMA'LL" is still spelled. And a clitic proves a word to
  /// `clearsTheAllCapsBound` whatever its host, so a three-letter acronym
  /// whose lowercase is a word ("UPS'LL") reads as that word plus the clitic,
  /// where it used to be spelled with the clitic's letters.
  private func stem_contraction(
    _ word: String,
    tag: EnglishPOSTag,
    stress: Double?,
    ctx: TokenContext?
  ) -> (phoneme: String?, rating: Int?) {
    guard let (host, clitic) = ContractionClitics.split(word) else { return (nil, nil) }
    let beforePause = ctx?.futureVowel == nil && !contractions.isListed(clitic)
    let hostContext = TokenContext(futureVowel: beforePause ? nil : false)
    let hostReading = getWord(host, tag: tag, stress: stress, ctx: hostContext)
    guard let phonemes = hostReading.phoneme,
          let whole = contractions.reading(of: clitic, afterHost: host, phonemes: phonemes, british: british) else {
      return (nil, nil)
    }
    return (whole, hostReading.rating)
  }

  private func isCurrency(_ word: String) -> Bool {
    if !word.contains(".") { return true }
    if word.filter({ $0 == "." }).count > 1 { return false }
    if let cents = word.split(separator: ".").last { return cents.count < 3 || Set(cents) == Set(["0"]) }
    
    return false
  }
  
  private func appendCurrency(_ phoneme: String?, currency: String?) -> String? {
    guard let phoneme, let currency else { return phoneme }
    
    if let pair = Lexicon.currencies[currency] {
      if let plural = stem_s(pair.0 + "s", tag: .none, stress: nil, ctx: nil).phoneme {
        return phoneme + " " + plural
      }
    }
    
    return phoneme
  }
  
  private func isNumber(word: String, is_head: Bool) -> Bool {
    if word.allSatisfy({ !$0.isNumber }) { return false }    
    let suffixes: [String] = ["ing", "'d", "ed", "'s"] + Lexicon.ordinals + ["s"]
    var core = word
    for s in suffixes {
      if core.hasSuffix(s) {
        core = String(core.dropLast(s.count))
        break
      }
    }
    
    return core.enumerated().allSatisfy { (i, c) in
        return c.isNumber || c == "," || c == "." || (is_head && i == 0 && c == "-")
    }
  }
    
  /// Helper function to check if a string contains only digits
  private func isPlainDigits(_ string: String) -> Bool {
    return !string.isEmpty && string.allSatisfy { $0.isNumber }
  }

  /// Whether a figure that is not the head of its subtoken group is a decimal
  /// and is read as one: digits on both sides of one point ("0.12",
  /// "1,234.5"; its commas are dropped, as the head's are) that
  /// `convert(decimalText:)` has a reading for.
  ///
  /// It is what keeps a decimal out of `getNumber`'s dotted-run branch.
  /// Upstream sends every figure that is not a head there
  /// (`word.count('.') > 1 or not is_head`), and that branch reads the parts
  /// between the dots as numbers of their own, with no "point": after a
  /// sign, a hyphen or a letter, "+0.12" was "plus zero twelve", "GPT-4.5"
  /// "four five", "+6.77x" "six seventy seven" and "v10.25" "ten twenty
  /// five". A decimal is the same figure wherever it stands in its group, so
  /// it is read as the head of one is, to the head's bound: a fraction stops
  /// at its twenty-fourth digit, where the dotted run read every one. Except
  /// as an amount: the currency branch of `getNumber` is still the head's.
  ///
  /// Three shapes stay dotted runs, read as they were. A point with no digit
  /// in front closes an abbreviation after a letter more often than it opens
  /// a fraction ("H.264"), so "+.5" is still "plus five". A whole part
  /// written with a zero in front of it is a code and not a value ("E08.9",
  /// "S01.5", "+00.5"), and a decimal reads no such zero: "E eight point
  /// nine" is another code. And what the reader refuses has no reading as a
  /// decimal, so that sent on as one it would take its whole group to the
  /// fallback: a whole part past `Int`, and a numeric character that is not
  /// one of the ten digits.
  private func isDecimal(_ word: String) -> Bool {
    let digits = word.replacingOccurrences(of: ",", with: "")
    let whole = digits.prefix(while: { $0 != "." })
    if whole.count > 1, whole.first == "0" { return false }
    return num2Words.convert(decimalText: digits) != nil
  }
  
  private func getNumber(_ input: String, currency: String?, is_head: Bool, num_flags: String) -> (String?, Int?) {
    var result: [(String, Int)] = []

    func appendLookup(_ w: String, s: Double?) {
      let looked = lookup(w, tag: .none, stress: s, ctx: nil)
      if let p = looked.0, let r = looked.1 { result.append((p, r)) }
    }
    
    func extend_num(_ num: String, first: Bool = true, escape: Bool = false) {
      let splits: [String]
      if escape {
        splits = num.split(whereSeparator: { !$0.isLetter }).map(String.init)
      } else {
        if let val = Decimal(string: num) {
          // num2Words emits hyphenated compounds for 21–99 ("twenty-five"),
          // which aren't in the lexicon and would fall through to getNNP's
          // letter-by-letter spelling once getNNP silently drops the hyphen.
          // Split on any non-letter so the components ("twenty", "five") get
          // looked up individually, mirroring the `escape: true` branch above.
          splits = num2Words.convert(val).split(whereSeparator: { !$0.isLetter }).map(String.init)
        } else {
          splits = num.split(whereSeparator: { !$0.isLetter }).map(String.init)
        }
      }
      
      for (i, w) in splits.enumerated() {
        if w != "and" || num_flags.contains("&") {
          if first && i == 0 && splits.count > 1 && w == "one" && num_flags.contains("a") {
            result.append(("ə", 4))
          } else {
            let s = (w == "point") ? -2.0 : nil
            appendLookup(w, s: s)
          }
        } else if w == "and" && num_flags.contains("n") && !result.isEmpty {
          let last = result.removeLast()
          result.append((last.0 + "ən", last.1))
        }
      }
    }
    
    var word = input
    var suffix: String? = nil
    if let m = word.range(of: "[a-z']+$", options: .regularExpression) {
      suffix = String(word[m])
      word.removeSubrange(m)
    }
        
    if word.hasPrefix("-") {
      appendLookup("minus", s: nil)
      word.removeFirst()
    }
    
    if isPlainDigits(word), let sf = suffix, Lexicon.ordinals.contains(sf) {
      if let n = Int(word) {
        extend_num(num2Words.convert(Decimal(n), to: .ordinal), escape: true)
      }
    } else if result.isEmpty, word.count == 4, !Lexicon.currencies.contains(where: { currency == $0.key }), isPlainDigits(word) {
      if let n = Int(word) {
        extend_num(num2Words.convert(Decimal(n), to: .year), escape: true)
      }
    } else if !is_head && !word.contains(".") {
      let num = word.replacingOccurrences(of: ",", with: "")
      if num.first == "0" || num.count > 3 {
        for n in num { extend_num(String(n), first: false) }
      } else if num.count == 3 && !num.hasSuffix("00") {
        extend_num(String(num.first!))
        if num[num.index(num.startIndex, offsetBy: 1)] == "0" {
          result.append(lookup("O", tag: .none, stress: -2, ctx: nil) as! (String, Int))
          extend_num(String(num.last!), first: false)
        } else {
          extend_num(String(num.suffix(2)), first: false)
        }
      } else {
        extend_num(num)
      }
    } else if word.filter({ $0 == "." }).count > 1 || (!is_head && !isDecimal(word)) {
      var first = true
      for num in word.replacingOccurrences(of: ",", with: "").split(separator: ".").map(String.init) {
        if num.isEmpty {}
        else if num.first == "0" || (num.count != 2 && num.dropFirst().contains(where: { $0 != "0" })) {
          for n in num {
            extend_num(String(n), first: false)
          }
        } else {
          extend_num(num, first: first)
        }
        first = false
      }
    } else if is_head, let curr = currency, let units = Lexicon.currencies[curr], isCurrency(word) {
          // Only for the head of a group, which is all that ever came here: a
          // figure that is not one was a dotted run, and a whole number that
          // is not one is still read by the branch above, with no currency.
          // So a decimal among those is read as a decimal and not as an
          // amount: "$US105.5" is "one hundred five point five" and "$NZ3.20"
          // "three point two zero", as "$US105" is "one oh five".
          // The whole part may be empty and is kept: "$.50" is fifty cents.
          // Dropped, as `split` drops an empty part unless told otherwise,
          // the fraction was taken for the whole part, "fifty dollars";
          // upstream's `split('.')` keeps it. And one digit of a fraction is
          // tenths: "$1.5" was "one dollar and five cents", as it is
          // upstream.
          var pairs: [(Int, String)] = []
          let parts = word.replacingOccurrences(of: ",", with: "")
            .split(separator: ".", omittingEmptySubsequences: false)
          let a = parts.indices.contains(0) ? Int(parts[0]) ?? 0 : 0
          let tenths = parts.indices.contains(1) && parts[1].count == 1
          let b = parts.indices.contains(1) ? (Int(parts[1]) ?? 0) * (tenths ? 10 : 1) : 0
          pairs = [(a, units.0), (b, units.1)].filter { _ in true }
          if pairs.count > 1 {
              if pairs[1].0 == 0 { pairs = Array(pairs.prefix(1)) }
              else if pairs[0].0 == 0 { pairs = Array(pairs.suffix(1)) }
          }
      
          for (i, (num, unit)) in pairs.enumerated() {
              if i > 0 { appendLookup("and", s: nil) }
              extend_num(String(num), first: i == 0)
              if abs(num) != 1 && unit != "pence" {
                  if let s = stem_s(unit + "s", tag: .none, stress: nil, ctx: nil).0 {
                    result.append((s, 4))
                  }
              } else {
                  appendLookup(unit, s: nil)
              }
          }
      } else {
        if isPlainDigits(word) {
          if let n = Int(word) { word = num2Words.convert(Decimal(n), to: .decimal) }
        } else if !word.contains(".") {
            let num = word.replacingOccurrences(of: ",", with: "")
          if let n = Int(num) {
            word = num2Words.convert(Decimal(n),
                                     to: (suffix != nil && Lexicon.ordinals.contains(suffix!)) ? .ordinal : .decimal)
          }
        } else {
            let num = word.replacingOccurrences(of: ",", with: "")
            if num.first == "." {
                let tail = num.dropFirst().compactMap { Int(String($0)) }.map { num2Words.convert(Decimal($0)) }.joined(separator: " ")
                word = "point " + tail
            } else {
              // From its digits, never through a `Double`: see `convert(decimalText:)`.
              if let spelled = num2Words.convert(decimalText: num) { word = spelled }
            }
        }
        
        extend_num(word, escape: true)
    }
  
    if result.isEmpty { return (nil, nil) }
    
    var text = result.map { $0.0 }.joined(separator: " ")
    let rating = result.map { $0.1 }.min() ?? 4
    
    if let s = suffix, s == "s" || s == "'s" {
      text = pluralizeS(text) ?? text
    } else if let s = suffix, s == "ed" || s == "'d" {
      text = pastEd(text) ?? text
    } else if suffix == "ing" {
      text = progIng(text) ?? text
    }
    
    return (text, rating)
  }
}
