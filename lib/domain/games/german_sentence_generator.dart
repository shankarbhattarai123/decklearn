import 'dart:math';

import '../models/models.dart';

/// A freshly generated, grammatically verified German ↔ English sentence pair
/// with its exact grammar rule, word-order structure, build explanation,
/// and confusable minimal-pair distractors for high-focus quizzes.
class GeneratedSentence {
  const GeneratedSentence({
    required this.german,
    required this.english,
    this.ruleTitle = 'V2 Word Order (Main Clause)',
    this.structure = 'Subject + Verb (Pos. 2) + Details',
    this.explanation = '',
    this.distractors = const [],
  });

  final String german;
  final String english;
  final String ruleTitle;
  final String structure;
  final String explanation;
  final List<String> distractors;
}

/// Grammar breakdown for any German sentence (generated or curated).
class SentenceBreakdown {
  const SentenceBreakdown({
    required this.ruleTitle,
    required this.structure,
    required this.explanation,
  });

  final String ruleTitle;
  final String structure;
  final String explanation;
}

class _Subject {
  const _Subject({
    required this.de,
    required this.en,
    required this.person,
    required this.enPlural,
  });

  final String de;
  final String en;

  /// `'1s'`, `'2s'`, `'3s'`, `'1p'`, `'3p'`.
  final String person;
  final bool enPlural;
}

class _TimeAdv {
  const _TimeAdv(this.de, this.en);
  final String de;
  final String en;
}

class _SemanticAction {
  const _SemanticAction({
    required this.dePresent1s,
    required this.dePresent2s,
    required this.dePresent3s,
    required this.dePresentPl,
    required this.enBase,
    required this.en3s,
    required this.objects,
    this.minTier = 1,
  });

  final String dePresent1s;
  final String dePresent2s;
  final String dePresent3s;
  final String dePresentPl;
  final String enBase;
  final String en3s;
  final List<(String deObj, String enObj)> objects;
  final int minTier;

  String verbDe(String person) => switch (person) {
        '1s' => dePresent1s,
        '2s' => dePresent2s,
        '3s' => dePresent3s,
        _ => dePresentPl,
      };

  String verbEn(bool isPlural, String person) =>
      (!isPlural && person == '3s') ? en3s : enBase;
}

/// Pure-Dart, 100% offline German sentence generator that produces unlimited
/// grammatically valid German ↔ English sentences on the fly for CEFR A1–C2.
///
/// Guarantees exact German case declension (Nominativ, Akkusativ, Dativ),
/// V2 / verb-final word order, verb conjugation, and English article agreement.
class GermanSentenceGenerator {
  const GermanSentenceGenerator();

  static int _tierForLevel(String levelCode) {
    return switch (levelCode.toUpperCase()) {
      'A1' => 1,
      'A2' => 2,
      'B1' => 3,
      'B2' => 4,
      'C1' => 5,
      'C2' => 6,
      _ => 1,
    };
  }

  /// Declines definite article (`der/die/das`) into Nominativ, Akkusativ, or Dativ.
  static String definiteArticle(String gender, String grammaticalCase) {
    final g = gender.trim().toLowerCase();
    return switch (grammaticalCase) {
      'akk' => g == 'der' ? 'den' : g,
      'dat' => switch (g) {
          'der' => 'dem',
          'das' => 'dem',
          'die' => 'der',
          _ => 'dem',
        },
      _ => g,
    };
  }

  /// Declines indefinite article (`ein/eine/ein`) into Nominativ, Akkusativ, or Dativ.
  static String indefiniteArticle(String gender, String grammaticalCase) {
    final g = gender.trim().toLowerCase();
    return switch (grammaticalCase) {
      'akk' => switch (g) {
          'der' => 'einen',
          'die' => 'eine',
          _ => 'ein',
        },
      'dat' => switch (g) {
          'die' => 'einer',
          _ => 'einem',
        },
      _ => g == 'die' ? 'eine' : 'ein',
    };
  }

  /// Declines possessive `mein` into Nominativ or Akkusativ.
  static String possessiveMein(String gender, String grammaticalCase) {
    final g = gender.trim().toLowerCase();
    if (grammaticalCase == 'akk') {
      return switch (g) {
        'der' => 'meinen',
        'die' => 'meine',
        _ => 'mein',
      };
    }
    return g == 'die' ? 'meine' : 'mein';
  }

  /// Returns `'a ...'` or `'an ...'` for an English noun gloss.
  static String englishIndefinite(String nounEn) {
    final clean = _cleanEnglishNoun(nounEn);
    if (clean.isEmpty) return 'a thing';
    final first = clean[0].toLowerCase();
    final useAn = 'aeiou'.contains(first) &&
        !clean.toLowerCase().startsWith('uni') &&
        !clean.toLowerCase().startsWith('use') &&
        !clean.toLowerCase().startsWith('euro');
    return '${useAn ? 'an' : 'a'} $clean';
  }

  static String _cleanEnglishNoun(String raw) {
    var s = raw.trim();
    // Take first meaning if slash/semicolon/comma separated.
    for (final sep in ['/', ';', ',']) {
      if (s.contains(sep)) {
        s = s.split(sep).first.trim();
      }
    }
    // Strip parenthetical clarifications.
    s = s.replaceAll(RegExp(r'\s*\([^)]*\)'), '').trim();
    // Strip leading "the " / "a " / "an " so we can prepend cleanly.
    s = s.replaceFirst(RegExp(r'^(?:the|a|an)\s+', caseSensitive: false), '');
    if (s.isEmpty) return '';
    // Keep proper nouns or acronyms capitalized, lowercase regular nouns.
    if (s.length > 1 && s == s.toUpperCase()) return s;
    return s[0].toLowerCase() + s.substring(1);
  }

  static bool _isCleanDeckNoun(Item item) {
    final art = item.article?.trim().toLowerCase();
    if (art != 'der' && art != 'die' && art != 'das') return false;
    final front = item.front.trim();
    // Single-word German noun (no slashes, spaces, or punctuation).
    if (front.isEmpty || front.contains(' ') || front.contains('/')) {
      return false;
    }
    if (front.length < 3 || front.length > 26) return false;
    final en = _cleanEnglishNoun(item.back);
    if (en.isEmpty || en.split(' ').length > 3) return false;
    return true;
  }

  static const _subjects = <_Subject>[
    _Subject(de: 'Ich', en: 'I', person: '1s', enPlural: true),
    _Subject(de: 'Mein Freund', en: 'My friend', person: '3s', enPlural: false),
    _Subject(de: 'Meine Schwester', en: 'My sister', person: '3s', enPlural: false),
    _Subject(de: 'Unser Lehrer', en: 'Our teacher', person: '3s', enPlural: false),
    _Subject(de: 'Anna', en: 'Anna', person: '3s', enPlural: false),
    _Subject(de: 'Lukas', en: 'Lukas', person: '3s', enPlural: false),
    _Subject(de: 'Wir', en: 'We', person: '1p', enPlural: true),
    _Subject(de: 'Die Studenten', en: 'The students', person: '3p', enPlural: true),
    _Subject(de: 'Meine Eltern', en: 'My parents', person: '3p', enPlural: true),
  ];

  static const _times = <_TimeAdv>[
    _TimeAdv('heute', 'today'),
    _TimeAdv('morgen', 'tomorrow'),
    _TimeAdv('jetzt', 'now'),
    _TimeAdv('am Montag', 'on Monday'),
    _TimeAdv('am Wochenende', 'on the weekend'),
    _TimeAdv('jeden Tag', 'every day'),
    _TimeAdv('am Abend', 'in the evening'),
    _TimeAdv('am Morgen', 'in the morning'),
    _TimeAdv('nach der Arbeit', 'after work'),
    _TimeAdv('diese Woche', 'this week'),
  ];

  static const _semanticActions = <_SemanticAction>[
    _SemanticAction(
      dePresent1s: 'trinke',
      dePresent2s: 'trinkst',
      dePresent3s: 'trinkt',
      dePresentPl: 'trinken',
      enBase: 'drink',
      en3s: 'drinks',
      objects: [
        ('einen heißen Kaffee', 'a hot coffee'),
        ('einen grünen Tee', 'a green tea'),
        ('ein Glas Wasser', 'a glass of water'),
        ('frischen Orangensaft', 'fresh orange juice'),
        ('eine Tasse Kakao', 'a cup of cocoa'),
      ],
    ),
    _SemanticAction(
      dePresent1s: 'esse',
      dePresent2s: 'isst',
      dePresent3s: 'isst',
      dePresentPl: 'essen',
      enBase: 'eat',
      en3s: 'eats',
      objects: [
        ('frisches Brot mit Käse', 'fresh bread with cheese'),
        ('eine warme Suppe', 'a warm soup'),
        ('einen knackigen Salat', 'a crisp salad'),
        ('einen roten Apfel', 'a red apple'),
        ('Nudeln mit Tomatensoße', 'pasta with tomato sauce'),
      ],
    ),
    _SemanticAction(
      dePresent1s: 'lerne',
      dePresent2s: 'lernst',
      dePresent3s: 'lernt',
      dePresentPl: 'lernen',
      enBase: 'study',
      en3s: 'studies',
      objects: [
        ('neue deutsche Wörter', 'new German words'),
        ('die deutsche Grammatik', 'German grammar'),
        ('für die nächste Prüfung', 'for the next exam'),
        ('in der Bibliothek', 'in the library'),
        ('sehr konzentriert zu Hause', 'with focus at home'),
      ],
    ),
    _SemanticAction(
      dePresent1s: 'fahre',
      dePresent2s: 'fährst',
      dePresent3s: 'fährt',
      dePresentPl: 'fahren',
      enBase: 'travel',
      en3s: 'travels',
      objects: [
        ('mit dem Zug nach Berlin', 'by train to Berlin'),
        ('mit dem Bus ins Zentrum', 'by bus to the city center'),
        ('mit dem Fahrrad zur Arbeit', 'by bicycle to work'),
        ('mit dem Auto nach München', 'by car to Munich'),
        ('mit der U-Bahn zum Bahnhof', 'by subway to the station'),
      ],
    ),
    _SemanticAction(
      dePresent1s: 'lese',
      dePresent2s: 'liest',
      dePresent3s: 'liest',
      dePresentPl: 'lesen',
      enBase: 'read',
      en3s: 'reads',
      objects: [
        ('ein interessantes Buch', 'an interesting book'),
        ('die aktuelle Zeitung', 'the current newspaper'),
        ('einen langen Artikel', 'a long article'),
        ('eine wichtige Nachricht', 'an important message'),
        ('einen kurzen Roman', 'a short novel'),
      ],
    ),
    _SemanticAction(
      dePresent1s: 'schreibe',
      dePresent2s: 'schreibst',
      dePresent3s: 'schreibt',
      dePresentPl: 'schreiben',
      enBase: 'write',
      en3s: 'writes',
      objects: [
        ('eine formelle E-Mail', 'a formal email'),
        ('einen kurzen Brief', 'a short letter'),
        ('einen ausführlichen Bericht', 'a detailed report'),
        ('wichtige Notizen ins Heft', 'important notes in the notebook'),
        ('eine Bewerbung für die Stelle', 'an application for the position'),
      ],
      minTier: 2,
    ),
    _SemanticAction(
      dePresent1s: 'plane',
      dePresent2s: 'planst',
      dePresent3s: 'plant',
      dePresentPl: 'planen',
      enBase: 'plan',
      en3s: 'plans',
      objects: [
        ('eine Reise in die Berge', 'a trip to the mountains'),
        ('ein neues Projekt im Team', 'a new project in the team'),
        ('eine kleine Feier mit Freunden', 'a small celebration with friends'),
        ('den nächsten Schritt sorgfältig', 'the next step carefully'),
      ],
      minTier: 2,
    ),
    _SemanticAction(
      dePresent1s: 'diskutiere',
      dePresent2s: 'diskutierst',
      dePresent3s: 'diskutiert',
      dePresentPl: 'diskutieren',
      enBase: 'discuss',
      en3s: 'discusses',
      objects: [
        ('über den Klimawandel', 'about climate change'),
        ('über neue Technologien', 'about new technologies'),
        ('über die aktuelle Politik', 'about current politics'),
        ('über verschiedene Lösungen', 'about different solutions'),
      ],
      minTier: 3,
    ),
  ];

  /// Generates [count] unique, grammatically valid German ↔ English sentences
  /// tailored to [levelCode] (`A1`–`C2`) and the active [nounsPool] items.
  List<GeneratedSentence> generate({
    required List<Item> nounsPool,
    String levelCode = 'A1',
    int count = 8,
    Random? random,
  }) {
    final rng = random ?? Random();
    final tier = _tierForLevel(levelCode);
    final cleanNouns = nounsPool.where(_isCleanDeckNoun).toList()..shuffle(rng);

    final results = <GeneratedSentence>[];
    final seen = <String>{};

    var attempts = 0;
    while (results.length < count && attempts < count * 12) {
      attempts++;
      final useDeckNoun = cleanNouns.isNotEmpty && rng.nextDouble() < 0.65;
      final GeneratedSentence candidate = useDeckNoun
          ? _fromDeckNoun(
              cleanNouns[rng.nextInt(cleanNouns.length)],
              tier,
              rng,
            )
          : _fromSemanticAction(tier, rng);

      final key = candidate.german.toLowerCase();
      if (seen.add(key)) {
        results.add(candidate);
      }
    }
    return results;
  }

  GeneratedSentence _fromDeckNoun(Item item, int tier, Random rng) {
    final gender = item.article!.trim().toLowerCase();
    final nounDe = item.front.trim();
    final nounEn = _cleanEnglishNoun(item.back);

    final defNom = '${definiteArticle(gender, 'nom')} $nounDe';
    final defAkk = '${definiteArticle(gender, 'akk')} $nounDe';
    final defDat = '${definiteArticle(gender, 'dat')} $nounDe';
    final indefAkk = '${indefiniteArticle(gender, 'akk')} $nounDe';
    final meinNom = '${possessiveMein(gender, 'nom')} $nounDe';
    final enIndef = englishIndefinite(nounEn);

    final subj = _subjects[rng.nextInt(_subjects.length)];
    final time = _times[rng.nextInt(_times.length)];
    final altSubj = _subjects.firstWhere(
      (s) => s.en != subj.en,
      orElse: () => _subjects.first,
    );
    final altTime = _times.firstWhere(
      (t) => t.en != time.en,
      orElse: () => _times.first,
    );
    final altTime2 = _times.firstWhere(
      (t) => t.en != time.en && t.en != altTime.en,
      orElse: () => _times.last,
    );

    final akkNote = gender == 'der'
        ? '"der $nounDe" (masculine) changes to "$defAkk" in Akkusativ.'
        : '"$gender $nounDe" stays "$defAkk" in Akkusativ.';
    final indefAkkNote = gender == 'der'
        ? '"ein $nounDe" (masculine) changes to "$indefAkk" in Akkusativ.'
        : '"${indefiniteArticle(gender, 'nom')} $nounDe" stays "$indefAkk" in Akkusativ.';
    final datNote = switch (gender) {
      'der' => '"der $nounDe" (masculine) changes to "$defDat" in Dativ.',
      'das' => '"das $nounDe" (neuter) changes to "$defDat" in Dativ.',
      _ => '"die $nounDe" (feminine) changes to "$defDat" in Dativ.',
    };

    // Choose level-appropriate grammatically verified frames.
    final builders = <GeneratedSentence Function()>[
      // A1 / A2 frames
      () {
        final vDe = switch (subj.person) {
          '1s' => 'brauche',
          '3s' => 'braucht',
          _ => 'brauchen',
        };
        final vEn = (!subj.enPlural && subj.person == '3s') ? 'needs' : 'need';
        final altVEn =
            (!altSubj.enPlural && altSubj.person == '3s') ? 'needs' : 'need';
        final lookEn = (!subj.enPlural && subj.person == '3s')
            ? 'is looking for'
            : (subj.person == '1s' ? 'am looking for' : 'are looking for');
        final haveEn =
            (!subj.enPlural && subj.person == '3s') ? 'has' : 'have';
        return GeneratedSentence(
          german: '${subj.de} $vDe ${time.de} $defAkk.',
          english: '${subj.en} $vEn the $nounEn ${time.en}.',
          ruleTitle: 'V2 Word Order + Akkusativ Object',
          structure: 'Subject + Verb (Pos. 2) + Time + Akkusativ Object',
          explanation:
              'Conjugated verb "$vDe" stays in Position 2 matching "${subj.de}". Time ("${time.de}") comes before the direct object. "brauchen" takes Akkusativ, so $akkNote',
          distractors: [
            '${subj.en} $vEn $enIndef ${time.en}.',
            '${subj.en} $vEn the $nounEn ${altTime.en}.',
            '${altSubj.en} $altVEn the $nounEn ${time.en}.',
            '${subj.en} $lookEn the $nounEn ${time.en}.',
            '${subj.en} needed the $nounEn ${time.en}.',
            '${subj.en} $haveEn the $nounEn ${altTime2.en}.',
          ],
        );
      },
      () {
        final vDe = switch (subj.person) {
          '1s' => 'suche',
          '3s' => 'sucht',
          _ => 'suchen',
        };
        final vEn = (!subj.enPlural && subj.person == '3s')
            ? 'is looking for'
            : (subj.person == '1s' ? 'am looking for' : 'are looking for');
        final altVEn = (!altSubj.enPlural && altSubj.person == '3s')
            ? 'is looking for'
            : (altSubj.person == '1s' ? 'am looking for' : 'are looking for');
        final needEn =
            (!subj.enPlural && subj.person == '3s') ? 'needs' : 'need';
        return GeneratedSentence(
          german: '${subj.de} $vDe ${time.de} $indefAkk.',
          english: '${subj.en} $vEn $enIndef ${time.en}.',
          ruleTitle: 'V2 Word Order + Indefinite Akkusativ',
          structure: 'Subject + Verb (Pos. 2) + Time + Indefinite Akkusativ',
          explanation:
              'Verb "$vDe" sits in Position 2 and agrees with "${subj.de}". "suchen" takes a direct Akkusativ object, so $indefAkkNote',
          distractors: [
            '${subj.en} $vEn the $nounEn ${time.en}.',
            '${subj.en} $vEn $enIndef ${altTime.en}.',
            '${altSubj.en} $altVEn $enIndef ${time.en}.',
            '${subj.en} $needEn $enIndef ${time.en}.',
            '${subj.en} found $enIndef ${time.en}.',
            '${subj.en} $vEn $enIndef ${altTime2.en}.',
          ],
        );
      },
      () => GeneratedSentence(
            german: 'Wo ist $meinNom?',
            english: 'Where is my $nounEn?',
            ruleTitle: 'W-Frage (W-Question) + Nominativ',
            structure: 'W-Word (Pos. 1) + Verb (Pos. 2) + Nominativ Subject',
            explanation:
                'W-questions start with the question word ("Wo") followed immediately by the verb ("ist") in Position 2. After "sein" (ist), the noun stays in Nominativ: "$meinNom" (from "$gender $nounDe").',
            distractors: [
              'Where is the $nounEn?',
              'Where was my $nounEn?',
              'What is my $nounEn?',
              'Where is your $nounEn?',
              'Is this my $nounEn?',
              'Who has my $nounEn?',
            ],
          ),
      () => GeneratedSentence(
            german: 'Kannst du mir $defAkk zeigen?',
            english: 'Can you show me the $nounEn?',
            ruleTitle: 'Yes/No Question + Modal Verb Bracket (Satzklammer)',
            structure: 'Modal Verb (Pos. 1) + Subject + Dativ + Akkusativ + Infinitive (End)',
            explanation:
                'Yes/No questions start with the conjugated modal verb ("Kannst"). "mir" is the indirect object (Dativ = to me), "$defAkk" is the direct object (Akkusativ — $akkNote), and the main verb "zeigen" goes to the very end in infinitive form.',
            distractors: [
              'Can you give me the $nounEn?',
              'Can I show you the $nounEn?',
              'Can you show me $enIndef?',
              'Must you show me the $nounEn?',
              'Did you show me the $nounEn?',
              'Can you bring me the $nounEn?',
            ],
          ),
      () => GeneratedSentence(
            german: 'Wir sprechen ${time.de} über $defAkk.',
            english: 'We are talking about the $nounEn ${time.en}.',
            ruleTitle: 'Verb + Preposition "über" (Akkusativ)',
            structure: 'Subject + Verb (Pos. 2) + Time + über + Akkusativ',
            explanation:
                '"sprechen" is conjugated as "sprechen" for "Wir" in Position 2. The fixed expression "sprechen über" always requires Akkusativ, so $akkNote',
            distractors: [
              'We are talking about the $nounEn ${altTime.en}.',
              'We talked about the $nounEn ${time.en}.',
              'They are talking about the $nounEn ${time.en}.',
              'We are asking about the $nounEn ${time.en}.',
              'We are talking about $enIndef ${time.en}.',
              'I am talking about the $nounEn ${time.en}.',
            ],
          ),
      () => GeneratedSentence(
            german: 'Haben Sie $defAkk gesehen?',
            english: 'Have you seen the $nounEn?',
            ruleTitle: 'Perfekt Yes/No Question (Satzklammer)',
            structure: 'Auxiliary (Pos. 1) + Subject + Akkusativ Object + Participle (End)',
            explanation:
                'In a Yes/No Perfekt question, the auxiliary verb "Haben" comes first (matching formal "Sie"), and the past participle "gesehen" (from "sehen") moves to the very end. $akkNote',
            distractors: [
              'Have you found the $nounEn?',
              'Do you see the $nounEn?',
              'Have you seen $enIndef?',
              'Has she seen the $nounEn?',
              'Have we seen the $nounEn?',
              'Have you bought the $nounEn?',
            ],
          ),
      () => GeneratedSentence(
            german: 'Ich interessiere mich für $defAkk.',
            english: 'I am interested in the $nounEn.',
            ruleTitle: 'Reflexive Verb + Preposition "für" (Akkusativ)',
            structure: 'Subject + Verb (Pos. 2) + Reflexive Pronoun + für + Akkusativ',
            explanation:
                '"sich interessieren für" is a reflexive verb — "mich" matches "Ich" right after the Position-2 verb. The preposition "für" ALWAYS takes Akkusativ, so $akkNote',
            distractors: [
              'I am interested in $enIndef.',
              'We are interested in the $nounEn.',
              'I was interested in the $nounEn.',
              'I am looking for the $nounEn.',
              'He is interested in the $nounEn.',
              'I am waiting for the $nounEn.',
            ],
          ),
    ];

    if (tier >= 3) {
      // B1 / B2 frames
      builders.addAll([
        () => GeneratedSentence(
              german: 'Ich glaube, dass $defNom sehr wichtig ist.',
              english: 'I believe that the $nounEn is very important.',
              ruleTitle: 'Nebensatz with "dass" (Verb at End)',
              structure: 'Main Clause, dass + Nominativ Subject + Predicate + Verb (End)',
              explanation:
                  'The subordinating conjunction "dass" introduces a dependent clause after a comma and pushes the conjugated verb "ist" to the very end. "$defNom" is the subject of the subordinate clause (Nominativ).',
              distractors: [
                'I know that the $nounEn is very important.',
                'I believe that the $nounEn was very important.',
                'I believe that $enIndef is very important.',
                'We believe that the $nounEn is very important.',
                'I believe that the $nounEn is not important.',
                'I hope that the $nounEn is very important.',
              ],
            ),
        () => GeneratedSentence(
              german: 'Wir müssen $defAkk ${time.de} genauer prüfen.',
              english: 'We must examine the $nounEn more closely ${time.en}.',
              ruleTitle: 'Modal Verb Bracket (Satzklammer)',
              structure: 'Subject + Modal Verb (Pos. 2) + Akkusativ + Details + Infinitive (End)',
              explanation:
                  'The conjugated modal verb "müssen" sits in Position 2 and forms a bracket with the infinitive "prüfen" at the end of the sentence. $akkNote',
              distractors: [
                'We can examine the $nounEn more closely ${time.en}.',
                'We must examine the $nounEn more closely ${altTime.en}.',
                'We must explain the $nounEn more closely ${time.en}.',
                'They must examine the $nounEn more closely ${time.en}.',
                'We should examine $enIndef more closely ${time.en}.',
                'We examined the $nounEn more closely ${time.en}.',
              ],
            ),
        () => GeneratedSentence(
              german: 'Ich würde gern mehr über $defAkk erfahren.',
              english: 'I would like to learn more about the $nounEn.',
              ruleTitle: 'Konjunktiv II (Polite "würde + Infinitiv")',
              structure: 'Subject + würde (Pos. 2) + gern + über + Akkusativ + Infinitive (End)',
              explanation:
                  '"würde + gern + Infinitiv (erfahren)" expresses a polite wish ("would like to"). "würde" sits in Position 2 while "erfahren" moves to the end. "über" here takes Akkusativ, so $akkNote',
              distractors: [
                'I would like to talk more about the $nounEn.',
                'We would like to learn more about the $nounEn.',
                'I want to learn less about the $nounEn.',
                'I learned more about the $nounEn.',
                'I would like to learn more about $enIndef.',
                'She would like to learn more about the $nounEn.',
              ],
            ),
        () => GeneratedSentence(
              german: 'Ohne $defAkk können wir das Problem nicht lösen.',
              english: 'Without the $nounEn, we cannot solve the problem.',
              ruleTitle: 'Preposition "ohne" (Akkusativ) + V2 Inversion',
              structure: 'Ohne + Akkusativ (Pos. 1) + Modal Verb (Pos. 2) + Subject + ... + Infinitive (End)',
              explanation:
                  '"ohne" always takes Akkusativ ($akkNote). Because the phrase "Ohne $defAkk" occupies Position 1, the verb "können" must immediately follow in Position 2 (before "wir"), with infinitive "lösen" at the end.',
              distractors: [
                'With the $nounEn, we cannot solve the problem.',
                'Without the $nounEn, we can solve the problem.',
                'Without the $nounEn, they cannot solve the problem.',
                'Without $enIndef, we cannot find the problem.',
                'Without the $nounEn, we could not solve the problem.',
                'Despite the $nounEn, we cannot solve the problem.',
              ],
            ),
        () => GeneratedSentence(
              german:
                  'Obwohl wir über $defAkk gesprochen haben, bleiben Fragen offen.',
              english:
                  'Although we talked about the $nounEn, questions remain open.',
              ruleTitle: 'Concessive Clause "obwohl" + Verb-Comma-Verb Rule',
              structure: 'Obwohl + ... + Verb (End), Verb (Pos. 2) + Subject + Complement',
              explanation:
                  '"obwohl" sends the Perfekt verbs ("gesprochen haben") to the end of the first clause. Because that whole clause counts as Position 1, the main clause starts immediately with its verb "bleiben" after the comma (Verb-Comma-Verb). $akkNote',
              distractors: [
                'Because we talked about the $nounEn, questions remain open.',
                'Although we talked about the $nounEn, no questions remain open.',
                'Although they talked about the $nounEn, questions remain open.',
                'Although we are talking about the $nounEn, questions remain open.',
                'Before we talked about the $nounEn, questions remained open.',
                'Although we wrote about the $nounEn, questions remain open.',
              ],
            ),
      ]);
    }

    if (tier >= 5) {
      // C1 / C2 frames
      builders.addAll([
        () => GeneratedSentence(
              german:
                  'Im Hinblick auf $defAkk müssen wir eine klare Strategie entwickeln.',
              english:
                  'With regard to the $nounEn, we must develop a clear strategy.',
              ruleTitle: 'Formal Prepositional Phrase + V2 Inversion',
              structure: 'Im Hinblick auf + Akkusativ (Pos. 1) + Modal Verb (Pos. 2) + Subject + ... + Infinitive (End)',
              explanation:
                  'The formal C1 phrase "im Hinblick auf" takes Akkusativ ($akkNote). Placing it in Position 1 triggers V2 inversion ("müssen wir"), with the infinitive "entwickeln" closing the bracket at the end.',
              distractors: [
                'Regardless of the $nounEn, we must develop a clear strategy.',
                'With regard to the $nounEn, we can develop a clear strategy.',
                'With regard to the $nounEn, we must change a clear strategy.',
                'With regard to the $nounEn, they must develop a clear strategy.',
                'With regard to $enIndef, we developed a clear strategy.',
                'In contrast to the $nounEn, we must develop a clear strategy.',
              ],
            ),
        () => GeneratedSentence(
              german:
                  'In der heutigen Diskussion spielt $defNom eine zentrale Rolle.',
              english:
                  "In today's discussion, the $nounEn plays a central role.",
              ruleTitle: 'Dativ Location Phrase (Pos. 1) + V2 Inversion',
              structure: 'Prepositional Phrase (Pos. 1) + Verb (Pos. 2) + Nominativ Subject + Object',
              explanation:
                  '"In der heutigen Diskussion" (Dativ feminine) occupies Position 1, so the conjugated verb "spielt" immediately takes Position 2 before the Nominativ subject "$defNom".',
              distractors: [
                "In yesterday's discussion, the $nounEn played a central role.",
                "In today's discussion, the $nounEn plays a minor role.",
                "In today's presentation, the $nounEn plays a central role.",
                "In today's discussion, $enIndef plays a central role.",
                "In today's discussion, the $nounEn does not play a role.",
                "In tomorrow's discussion, the $nounEn will play a central role.",
              ],
            ),
        () => GeneratedSentence(
              german:
                  'Man sollte die Bedeutung von $defDat nicht unterschätzen.',
              english:
                  'One should not underestimate the importance of the $nounEn.',
              ruleTitle: 'Preposition "von" (Dativ) + Modal Verb Bracket',
              structure: 'Subject + Modal Verb (Pos. 2) + Object + von + Dativ + nicht + Infinitive (End)',
              explanation:
                  '"von" ALWAYS takes Dativ, so $datNote The modal verb "sollte" stays in Position 2 while "nicht unterschätzen" closes the sentence bracket at the end.',
              distractors: [
                'One should not overestimate the importance of the $nounEn.',
                'One should underestimate the importance of the $nounEn.',
                'We must not forget the importance of the $nounEn.',
                'One should not underestimate the impact of the $nounEn.',
                'One should not underestimate the importance of $enIndef.',
                'One cannot ignore the importance of the $nounEn.',
              ],
            ),
        () => GeneratedSentence(
              german:
                  'Es ist entscheidend, $defAkk kritisch zu hinterfragen.',
              english:
                  'It is crucial to critically question the $nounEn.',
              ruleTitle: 'Infinitive Clause with "zu" (Infinitivsatz)',
              structure: 'Es ist + Adjective, Akkusativ Object + Adverb + zu + Infinitive (End)',
              explanation:
                  'After evaluative expressions like "Es ist entscheidend,", German uses a comma followed by an infinitive clause with "zu + Infinitiv" ("zu hinterfragen") at the very end. $akkNote',
              distractors: [
                'It is crucial to quickly accept the $nounEn.',
                'It is difficult to critically question the $nounEn.',
                'It is crucial to critically analyze the $nounEn.',
                'It is not necessary to critically question the $nounEn.',
                'It is crucial to critically question $enIndef.',
                'It was crucial to critically question the $nounEn.',
              ],
            ),
      ]);
    }

    // Bias toward higher-tier frames when studying B1–C2.
    if (tier >= 5 && builders.length > 4 && rng.nextDouble() < 0.7) {
      return builders[builders.length - 1 - rng.nextInt(4)]();
    }
    if (tier >= 3 && builders.length > 7 && rng.nextDouble() < 0.65) {
      return builders[7 + rng.nextInt(builders.length - 7)]();
    }
    return builders[rng.nextInt(builders.length)]();
  }

  GeneratedSentence _fromSemanticAction(int tier, Random rng) {
    final eligible =
        _semanticActions.where((a) => a.minTier <= tier).toList();
    final action = eligible[rng.nextInt(eligible.length)];
    final subj = _subjects[rng.nextInt(_subjects.length)];
    final time = _times[rng.nextInt(_times.length)];
    final (objDe, objEn) = action.objects[rng.nextInt(action.objects.length)];

    final verbDe = action.verbDe(subj.person);
    final verbEn = action.verbEn(subj.enPlural, subj.person);
    final altSubj = _subjects.firstWhere(
      (s) => s.en != subj.en,
      orElse: () => _subjects.first,
    );
    final altSubj2 = _subjects.firstWhere(
      (s) => s.en != subj.en && s.en != altSubj.en,
      orElse: () => _subjects.last,
    );
    final altTime = _times.firstWhere(
      (t) => t.en != time.en,
      orElse: () => _times.first,
    );
    final altTime2 = _times.firstWhere(
      (t) => t.en != time.en && t.en != altTime.en,
      orElse: () => _times.last,
    );
    final (_, altObjEn) = action.objects.firstWhere(
      (o) => o.$2 != objEn,
      orElse: () => action.objects.first,
    );
    final altVerbEn = action.verbEn(altSubj.enPlural, altSubj.person);
    final altVerbEn2 = action.verbEn(altSubj2.enPlural, altSubj2.person);

    // 50% standard SVO order, 50% German V2 time-first inversion!
    if (rng.nextBool()) {
      final capTimeDe = time.de[0].toUpperCase() + time.de.substring(1);
      final subjLowerDe =
          (subj.de == 'Ich' || subj.de == 'Wir') ? subj.de.toLowerCase() : subj.de;
      final capTimeEn = time.en[0].toUpperCase() + time.en.substring(1);
      final altCapTimeEn =
          altTime.en[0].toUpperCase() + altTime.en.substring(1);
      final altCapTimeEn2 =
          altTime2.en[0].toUpperCase() + altTime2.en.substring(1);
      final subjEn = subj.en == 'I' ? 'I' : subj.en[0].toLowerCase() + subj.en.substring(1);
      final altSubjEn = altSubj.en == 'I'
          ? 'I'
          : altSubj.en[0].toLowerCase() + altSubj.en.substring(1);
      final altSubjEn2 = altSubj2.en == 'I'
          ? 'I'
          : altSubj2.en[0].toLowerCase() + altSubj2.en.substring(1);
      return GeneratedSentence(
        german: '$capTimeDe $verbDe $subjLowerDe $objDe.',
        english: '$capTimeEn, $subjEn $verbEn $objEn.',
        ruleTitle: 'V2 Inversion (Time First)',
        structure: 'Time (Pos. 1) + Verb (Pos. 2) + Subject + Object/Details',
        explanation:
            'In German main clauses, the conjugated verb MUST stay in Position 2. Because the time expression "$capTimeDe" takes Position 1, the verb "$verbDe" comes immediately next and the subject "$subjLowerDe" moves right after the verb.',
        distractors: [
          '$altCapTimeEn, $subjEn $verbEn $objEn.',
          '$capTimeEn, $altSubjEn $altVerbEn $objEn.',
          '$capTimeEn, $subjEn $verbEn $altObjEn.',
          '$altCapTimeEn2, $subjEn $verbEn $objEn.',
          '$capTimeEn, $altSubjEn2 $altVerbEn2 $objEn.',
          '$capTimeEn, $subjEn do not ${action.enBase} $objEn.',
        ],
      );
    }

    return GeneratedSentence(
      german: '${subj.de} $verbDe ${time.de} $objDe.',
      english: '${subj.en} $verbEn $objEn ${time.en}.',
      ruleTitle: 'Standard V2 Main Clause (Time Before Object)',
      structure: 'Subject (Pos. 1) + Verb (Pos. 2) + Time + Object/Details',
      explanation:
          'Standard German main-clause order: "${subj.de}" is the subject in Position 1, "$verbDe" is conjugated to match it in Position 2, and the time expression ("${time.de}") sits before the object ("$objDe").',
      distractors: [
        '${subj.en} $verbEn $objEn ${altTime.en}.',
        '${altSubj.en} $altVerbEn $objEn ${time.en}.',
        '${subj.en} $verbEn $altObjEn ${time.en}.',
        '${subj.en} $verbEn $objEn ${altTime2.en}.',
        '${altSubj2.en} $altVerbEn2 $objEn ${time.en}.',
        '${subj.en} cannot ${action.enBase} $objEn ${time.en}.',
      ],
    );
  }

  /// Provides a clear grammar rule and word-order breakdown for curated deck
  /// sentences that were not produced by [generate].
  static SentenceBreakdown explainSentence(String german) {
    final trimmed = german.trim();
    final lower = trimmed.toLowerCase();
    final words = trimmed
        .replaceAll(RegExp(r'[.?!,;:]'), '')
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    final first = words.isNotEmpty ? words.first.toLowerCase() : '';

    if (trimmed.endsWith('?')) {
      const wWords = {
        'wer', 'was', 'wo', 'woher', 'wohin', 'wann', 'wie', 'warum', 'welche',
        'welcher', 'welches', 'wessen', 'wen', 'wem', 'wieviel',
      };
      if (wWords.contains(first)) {
        final v = words.length > 1 ? words[1] : 'the verb';
        return SentenceBreakdown(
          ruleTitle: 'W-Frage (W-Question Word Order)',
          structure: 'W-Word (Pos. 1) + Conjugated Verb (Pos. 2) + Subject + Rest?',
          explanation:
              'W-questions begin with the question word ("${words.first}"), followed immediately by the conjugated verb ("$v") in Position 2, then the subject and remaining details.',
        );
      }
      return SentenceBreakdown(
        ruleTitle: 'Ja/Nein-Frage (Yes/No Question)',
        structure: 'Conjugated Verb (Pos. 1) + Subject + Details?',
        explanation:
            'German Yes/No questions place the conjugated verb ("${words.isNotEmpty ? words.first : ''}") directly in Position 1, followed immediately by the subject.',
      );
    }

    final subMatch = RegExp(
      r',\s*(weil|dass|obwohl|wenn|bevor|nachdem|damit|während|ob)\b',
    ).firstMatch(lower);
    if (subMatch != null) {
      final conj = subMatch.group(1)!;
      return SentenceBreakdown(
        ruleTitle: 'Nebensatz with "$conj" (Verb at End)',
        structure: 'Main Clause, $conj + Subject + Details + Conjugated Verb (End)',
        explanation:
            'The subordinating conjunction "$conj" comes after a comma and pushes the conjugated verb of that clause to the very end.',
      );
    }

    final modalMatch = RegExp(
      r'\b(kann|kannst|können|muss|musst|müssen|will|willst|wollen|darf|darfst|dürfen|soll|sollst|sollen|möchte|möchtest|möchten|würde|würden)\b',
    ).firstMatch(lower);
    if (modalMatch != null && words.length >= 3) {
      final modal = modalMatch.group(1)!;
      return SentenceBreakdown(
        ruleTitle: 'Modal Verb Bracket (Satzklammer)',
        structure: 'Subject + Modal Verb (Pos. 2) + Details + Infinitive (End)',
        explanation:
            'The conjugated modal verb ("$modal") sits in Position 2 while the main action verb moves to the end of the sentence in its infinitive form ("${words.last}").',
      );
    }

    if (RegExp(r'\b(habe|hast|hat|haben|bin|bist|ist|sind)\b')
            .hasMatch(lower) &&
        words.length >= 3 &&
        (words.last.toLowerCase().startsWith('ge') ||
            words.last.toLowerCase().endsWith('iert'))) {
      return SentenceBreakdown(
        ruleTitle: 'Perfekt Tense (Satzklammer)',
        structure: 'Subject + haben/sein (Pos. 2) + Details + Past Participle (End)',
        explanation:
            'Conversational past tense (Perfekt) uses "haben" or "sein" in Position 2 and places the past participle ("${words.last}") at the very end.',
      );
    }

    if (RegExp(r'\b(nicht|kein|keine|keinen|keinem|keiner)\b')
        .hasMatch(lower)) {
      return const SentenceBreakdown(
        ruleTitle: 'V2 Main Clause with Negation',
        structure: 'Subject (Pos. 1) + Verb (Pos. 2) + Negation / Details',
        explanation:
            'The conjugated verb stays in Position 2. Use "kein-" directly before nouns (declined for gender & case) and "nicht" to negate verbs, adjectives, or specific phrases.',
      );
    }

    return SentenceBreakdown(
      ruleTitle: 'German V2 Word Order (Main Clause)',
      structure: 'Position 1 (Topic/Subject) + Conjugated Verb (Pos. 2) + Details',
      explanation:
          'In German statements, the conjugated verb always occupies Position 2${words.length > 1 ? ' ("${words[1]}")' : ''}, with time/manner/place details and objects following in natural order.',
    );
  }

  /// Wraps a [GeneratedSentence] into a synthetic [Item] so existing game
  /// screens (`SentenceBuilderScreen`, `FillBlankScreen`) work seamlessly.
  static Item toSyntheticItem(GeneratedSentence sentence, int index) {
    return Item(
      id: -10000 - index,
      deckId: 0,
      topicId: 0,
      sectionId: 0,
      orderIndex: index,
      front: sentence.german,
      back: sentence.english,
    );
  }
}
