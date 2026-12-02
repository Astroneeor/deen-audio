// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class HadithSearch extends Table
    with
        TableInfo<HadithSearch, HadithSearchData>,
        VirtualTableInfo<HadithSearch, HadithSearchData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  HadithSearch(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _arabicMeta = const VerificationMeta('arabic');
  late final GeneratedColumn<String> arabic = GeneratedColumn<String>(
    'arabic',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: '',
  );
  static const VerificationMeta _englishMeta = const VerificationMeta(
    'english',
  );
  late final GeneratedColumn<String> english = GeneratedColumn<String>(
    'english',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [arabic, english];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'hadith_search';
  @override
  VerificationContext validateIntegrity(
    Insertable<HadithSearchData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('arabic')) {
      context.handle(
        _arabicMeta,
        arabic.isAcceptableOrUnknown(data['arabic']!, _arabicMeta),
      );
    } else if (isInserting) {
      context.missing(_arabicMeta);
    }
    if (data.containsKey('english')) {
      context.handle(
        _englishMeta,
        english.isAcceptableOrUnknown(data['english']!, _englishMeta),
      );
    } else if (isInserting) {
      context.missing(_englishMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => const {};
  @override
  HadithSearchData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return HadithSearchData(
      arabic: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}arabic'],
      )!,
      english: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}english'],
      )!,
    );
  }

  @override
  HadithSearch createAlias(String alias) {
    return HadithSearch(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
  @override
  String get moduleAndArgs =>
      'fts5(arabic, english, tokenize = \'unicode61 remove_diacritics 2\', prefix = \'2 3\')';
}

class HadithSearchData extends DataClass
    implements Insertable<HadithSearchData> {
  final String arabic;
  final String english;
  const HadithSearchData({required this.arabic, required this.english});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['arabic'] = Variable<String>(arabic);
    map['english'] = Variable<String>(english);
    return map;
  }

  HadithSearchCompanion toCompanion(bool nullToAbsent) {
    return HadithSearchCompanion(
      arabic: Value(arabic),
      english: Value(english),
    );
  }

  factory HadithSearchData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return HadithSearchData(
      arabic: serializer.fromJson<String>(json['arabic']),
      english: serializer.fromJson<String>(json['english']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'arabic': serializer.toJson<String>(arabic),
      'english': serializer.toJson<String>(english),
    };
  }

  HadithSearchData copyWith({String? arabic, String? english}) =>
      HadithSearchData(
        arabic: arabic ?? this.arabic,
        english: english ?? this.english,
      );
  HadithSearchData copyWithCompanion(HadithSearchCompanion data) {
    return HadithSearchData(
      arabic: data.arabic.present ? data.arabic.value : this.arabic,
      english: data.english.present ? data.english.value : this.english,
    );
  }

  @override
  String toString() {
    return (StringBuffer('HadithSearchData(')
          ..write('arabic: $arabic, ')
          ..write('english: $english')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(arabic, english);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is HadithSearchData &&
          other.arabic == this.arabic &&
          other.english == this.english);
}

class HadithSearchCompanion extends UpdateCompanion<HadithSearchData> {
  final Value<String> arabic;
  final Value<String> english;
  final Value<int> rowid;
  const HadithSearchCompanion({
    this.arabic = const Value.absent(),
    this.english = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  HadithSearchCompanion.insert({
    required String arabic,
    required String english,
    this.rowid = const Value.absent(),
  }) : arabic = Value(arabic),
       english = Value(english);
  static Insertable<HadithSearchData> custom({
    Expression<String>? arabic,
    Expression<String>? english,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (arabic != null) 'arabic': arabic,
      if (english != null) 'english': english,
      if (rowid != null) 'rowid': rowid,
    });
  }

  HadithSearchCompanion copyWith({
    Value<String>? arabic,
    Value<String>? english,
    Value<int>? rowid,
  }) {
    return HadithSearchCompanion(
      arabic: arabic ?? this.arabic,
      english: english ?? this.english,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (arabic.present) {
      map['arabic'] = Variable<String>(arabic.value);
    }
    if (english.present) {
      map['english'] = Variable<String>(english.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('HadithSearchCompanion(')
          ..write('arabic: $arabic, ')
          ..write('english: $english, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $HadithsTable extends Hadiths with TableInfo<$HadithsTable, HadithRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $HadithsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _collectionIdMeta = const VerificationMeta(
    'collectionId',
  );
  @override
  late final GeneratedColumn<String> collectionId = GeneratedColumn<String>(
    'collection_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _hadithKeyMeta = const VerificationMeta(
    'hadithKey',
  );
  @override
  late final GeneratedColumn<String> hadithKey = GeneratedColumn<String>(
    'hadith_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _numberMeta = const VerificationMeta('number');
  @override
  late final GeneratedColumn<String> number = GeneratedColumn<String>(
    'number',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sectionIdMeta = const VerificationMeta(
    'sectionId',
  );
  @override
  late final GeneratedColumn<int> sectionId = GeneratedColumn<int>(
    'section_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _titleArabicMeta = const VerificationMeta(
    'titleArabic',
  );
  @override
  late final GeneratedColumn<String> titleArabic = GeneratedColumn<String>(
    'title_arabic',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _textArabicMeta = const VerificationMeta(
    'textArabic',
  );
  @override
  late final GeneratedColumn<String> textArabic = GeneratedColumn<String>(
    'text_arabic',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _textEnglishMeta = const VerificationMeta(
    'textEnglish',
  );
  @override
  late final GeneratedColumn<String> textEnglish = GeneratedColumn<String>(
    'text_english',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _explanationMeta = const VerificationMeta(
    'explanation',
  );
  @override
  late final GeneratedColumn<String> explanation = GeneratedColumn<String>(
    'explanation',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _explanationArabicMeta = const VerificationMeta(
    'explanationArabic',
  );
  @override
  late final GeneratedColumn<String> explanationArabic =
      GeneratedColumn<String>(
        'explanation_arabic',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _benefitsMeta = const VerificationMeta(
    'benefits',
  );
  @override
  late final GeneratedColumn<String> benefits = GeneratedColumn<String>(
    'benefits',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _benefitsArabicMeta = const VerificationMeta(
    'benefitsArabic',
  );
  @override
  late final GeneratedColumn<String> benefitsArabic = GeneratedColumn<String>(
    'benefits_arabic',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _gradeMeta = const VerificationMeta('grade');
  @override
  late final GeneratedColumn<String> grade = GeneratedColumn<String>(
    'grade',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _gradeArabicMeta = const VerificationMeta(
    'gradeArabic',
  );
  @override
  late final GeneratedColumn<String> gradeArabic = GeneratedColumn<String>(
    'grade_arabic',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _gradesJsonMeta = const VerificationMeta(
    'gradesJson',
  );
  @override
  late final GeneratedColumn<String> gradesJson = GeneratedColumn<String>(
    'grades_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _takhrijMeta = const VerificationMeta(
    'takhrij',
  );
  @override
  late final GeneratedColumn<String> takhrij = GeneratedColumn<String>(
    'takhrij',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _takhrijArabicMeta = const VerificationMeta(
    'takhrijArabic',
  );
  @override
  late final GeneratedColumn<String> takhrijArabic = GeneratedColumn<String>(
    'takhrij_arabic',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _linkMeta = const VerificationMeta('link');
  @override
  late final GeneratedColumn<String> link = GeneratedColumn<String>(
    'link',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    collectionId,
    hadithKey,
    number,
    sortOrder,
    sectionId,
    title,
    titleArabic,
    textArabic,
    textEnglish,
    explanation,
    explanationArabic,
    benefits,
    benefitsArabic,
    grade,
    gradeArabic,
    gradesJson,
    takhrij,
    takhrijArabic,
    link,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'hadiths';
  @override
  VerificationContext validateIntegrity(
    Insertable<HadithRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('collection_id')) {
      context.handle(
        _collectionIdMeta,
        collectionId.isAcceptableOrUnknown(
          data['collection_id']!,
          _collectionIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_collectionIdMeta);
    }
    if (data.containsKey('hadith_key')) {
      context.handle(
        _hadithKeyMeta,
        hadithKey.isAcceptableOrUnknown(data['hadith_key']!, _hadithKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_hadithKeyMeta);
    }
    if (data.containsKey('number')) {
      context.handle(
        _numberMeta,
        number.isAcceptableOrUnknown(data['number']!, _numberMeta),
      );
    } else if (isInserting) {
      context.missing(_numberMeta);
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    } else if (isInserting) {
      context.missing(_sortOrderMeta);
    }
    if (data.containsKey('section_id')) {
      context.handle(
        _sectionIdMeta,
        sectionId.isAcceptableOrUnknown(data['section_id']!, _sectionIdMeta),
      );
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    }
    if (data.containsKey('title_arabic')) {
      context.handle(
        _titleArabicMeta,
        titleArabic.isAcceptableOrUnknown(
          data['title_arabic']!,
          _titleArabicMeta,
        ),
      );
    }
    if (data.containsKey('text_arabic')) {
      context.handle(
        _textArabicMeta,
        textArabic.isAcceptableOrUnknown(data['text_arabic']!, _textArabicMeta),
      );
    }
    if (data.containsKey('text_english')) {
      context.handle(
        _textEnglishMeta,
        textEnglish.isAcceptableOrUnknown(
          data['text_english']!,
          _textEnglishMeta,
        ),
      );
    }
    if (data.containsKey('explanation')) {
      context.handle(
        _explanationMeta,
        explanation.isAcceptableOrUnknown(
          data['explanation']!,
          _explanationMeta,
        ),
      );
    }
    if (data.containsKey('explanation_arabic')) {
      context.handle(
        _explanationArabicMeta,
        explanationArabic.isAcceptableOrUnknown(
          data['explanation_arabic']!,
          _explanationArabicMeta,
        ),
      );
    }
    if (data.containsKey('benefits')) {
      context.handle(
        _benefitsMeta,
        benefits.isAcceptableOrUnknown(data['benefits']!, _benefitsMeta),
      );
    }
    if (data.containsKey('benefits_arabic')) {
      context.handle(
        _benefitsArabicMeta,
        benefitsArabic.isAcceptableOrUnknown(
          data['benefits_arabic']!,
          _benefitsArabicMeta,
        ),
      );
    }
    if (data.containsKey('grade')) {
      context.handle(
        _gradeMeta,
        grade.isAcceptableOrUnknown(data['grade']!, _gradeMeta),
      );
    }
    if (data.containsKey('grade_arabic')) {
      context.handle(
        _gradeArabicMeta,
        gradeArabic.isAcceptableOrUnknown(
          data['grade_arabic']!,
          _gradeArabicMeta,
        ),
      );
    }
    if (data.containsKey('grades_json')) {
      context.handle(
        _gradesJsonMeta,
        gradesJson.isAcceptableOrUnknown(data['grades_json']!, _gradesJsonMeta),
      );
    }
    if (data.containsKey('takhrij')) {
      context.handle(
        _takhrijMeta,
        takhrij.isAcceptableOrUnknown(data['takhrij']!, _takhrijMeta),
      );
    }
    if (data.containsKey('takhrij_arabic')) {
      context.handle(
        _takhrijArabicMeta,
        takhrijArabic.isAcceptableOrUnknown(
          data['takhrij_arabic']!,
          _takhrijArabicMeta,
        ),
      );
    }
    if (data.containsKey('link')) {
      context.handle(
        _linkMeta,
        link.isAcceptableOrUnknown(data['link']!, _linkMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  HadithRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return HadithRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      collectionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}collection_id'],
      )!,
      hadithKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}hadith_key'],
      )!,
      number: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}number'],
      )!,
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
      sectionId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}section_id'],
      ),
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      ),
      titleArabic: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title_arabic'],
      ),
      textArabic: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}text_arabic'],
      ),
      textEnglish: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}text_english'],
      ),
      explanation: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}explanation'],
      ),
      explanationArabic: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}explanation_arabic'],
      ),
      benefits: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}benefits'],
      ),
      benefitsArabic: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}benefits_arabic'],
      ),
      grade: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}grade'],
      ),
      gradeArabic: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}grade_arabic'],
      ),
      gradesJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}grades_json'],
      ),
      takhrij: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}takhrij'],
      ),
      takhrijArabic: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}takhrij_arabic'],
      ),
      link: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}link'],
      ),
    );
  }

  @override
  $HadithsTable createAlias(String alias) {
    return $HadithsTable(attachedDatabase, alias);
  }
}

class HadithRow extends DataClass implements Insertable<HadithRow> {
  final int id;
  final String collectionId;
  final String hadithKey;

  /// The source's own number, as displayed.
  final String number;
  final int sortOrder;

  /// Book section (Arabic editions).
  final int? sectionId;
  final String? title;
  final String? titleArabic;
  final String? textArabic;
  final String? textEnglish;
  final String? explanation;
  final String? explanationArabic;

  /// Benefits, one per line, as published.
  final String? benefits;
  final String? benefitsArabic;
  final String? grade;
  final String? gradeArabic;

  /// Scholars' grades as JSON `[{"name": …, "grade": …}]` (Arabic editions).
  final String? gradesJson;
  final String? takhrij;
  final String? takhrijArabic;

  /// The hadith's page at the source.
  final String? link;
  const HadithRow({
    required this.id,
    required this.collectionId,
    required this.hadithKey,
    required this.number,
    required this.sortOrder,
    this.sectionId,
    this.title,
    this.titleArabic,
    this.textArabic,
    this.textEnglish,
    this.explanation,
    this.explanationArabic,
    this.benefits,
    this.benefitsArabic,
    this.grade,
    this.gradeArabic,
    this.gradesJson,
    this.takhrij,
    this.takhrijArabic,
    this.link,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['collection_id'] = Variable<String>(collectionId);
    map['hadith_key'] = Variable<String>(hadithKey);
    map['number'] = Variable<String>(number);
    map['sort_order'] = Variable<int>(sortOrder);
    if (!nullToAbsent || sectionId != null) {
      map['section_id'] = Variable<int>(sectionId);
    }
    if (!nullToAbsent || title != null) {
      map['title'] = Variable<String>(title);
    }
    if (!nullToAbsent || titleArabic != null) {
      map['title_arabic'] = Variable<String>(titleArabic);
    }
    if (!nullToAbsent || textArabic != null) {
      map['text_arabic'] = Variable<String>(textArabic);
    }
    if (!nullToAbsent || textEnglish != null) {
      map['text_english'] = Variable<String>(textEnglish);
    }
    if (!nullToAbsent || explanation != null) {
      map['explanation'] = Variable<String>(explanation);
    }
    if (!nullToAbsent || explanationArabic != null) {
      map['explanation_arabic'] = Variable<String>(explanationArabic);
    }
    if (!nullToAbsent || benefits != null) {
      map['benefits'] = Variable<String>(benefits);
    }
    if (!nullToAbsent || benefitsArabic != null) {
      map['benefits_arabic'] = Variable<String>(benefitsArabic);
    }
    if (!nullToAbsent || grade != null) {
      map['grade'] = Variable<String>(grade);
    }
    if (!nullToAbsent || gradeArabic != null) {
      map['grade_arabic'] = Variable<String>(gradeArabic);
    }
    if (!nullToAbsent || gradesJson != null) {
      map['grades_json'] = Variable<String>(gradesJson);
    }
    if (!nullToAbsent || takhrij != null) {
      map['takhrij'] = Variable<String>(takhrij);
    }
    if (!nullToAbsent || takhrijArabic != null) {
      map['takhrij_arabic'] = Variable<String>(takhrijArabic);
    }
    if (!nullToAbsent || link != null) {
      map['link'] = Variable<String>(link);
    }
    return map;
  }

  HadithsCompanion toCompanion(bool nullToAbsent) {
    return HadithsCompanion(
      id: Value(id),
      collectionId: Value(collectionId),
      hadithKey: Value(hadithKey),
      number: Value(number),
      sortOrder: Value(sortOrder),
      sectionId: sectionId == null && nullToAbsent
          ? const Value.absent()
          : Value(sectionId),
      title: title == null && nullToAbsent
          ? const Value.absent()
          : Value(title),
      titleArabic: titleArabic == null && nullToAbsent
          ? const Value.absent()
          : Value(titleArabic),
      textArabic: textArabic == null && nullToAbsent
          ? const Value.absent()
          : Value(textArabic),
      textEnglish: textEnglish == null && nullToAbsent
          ? const Value.absent()
          : Value(textEnglish),
      explanation: explanation == null && nullToAbsent
          ? const Value.absent()
          : Value(explanation),
      explanationArabic: explanationArabic == null && nullToAbsent
          ? const Value.absent()
          : Value(explanationArabic),
      benefits: benefits == null && nullToAbsent
          ? const Value.absent()
          : Value(benefits),
      benefitsArabic: benefitsArabic == null && nullToAbsent
          ? const Value.absent()
          : Value(benefitsArabic),
      grade: grade == null && nullToAbsent
          ? const Value.absent()
          : Value(grade),
      gradeArabic: gradeArabic == null && nullToAbsent
          ? const Value.absent()
          : Value(gradeArabic),
      gradesJson: gradesJson == null && nullToAbsent
          ? const Value.absent()
          : Value(gradesJson),
      takhrij: takhrij == null && nullToAbsent
          ? const Value.absent()
          : Value(takhrij),
      takhrijArabic: takhrijArabic == null && nullToAbsent
          ? const Value.absent()
          : Value(takhrijArabic),
      link: link == null && nullToAbsent ? const Value.absent() : Value(link),
    );
  }

  factory HadithRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return HadithRow(
      id: serializer.fromJson<int>(json['id']),
      collectionId: serializer.fromJson<String>(json['collectionId']),
      hadithKey: serializer.fromJson<String>(json['hadithKey']),
      number: serializer.fromJson<String>(json['number']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
      sectionId: serializer.fromJson<int?>(json['sectionId']),
      title: serializer.fromJson<String?>(json['title']),
      titleArabic: serializer.fromJson<String?>(json['titleArabic']),
      textArabic: serializer.fromJson<String?>(json['textArabic']),
      textEnglish: serializer.fromJson<String?>(json['textEnglish']),
      explanation: serializer.fromJson<String?>(json['explanation']),
      explanationArabic: serializer.fromJson<String?>(
        json['explanationArabic'],
      ),
      benefits: serializer.fromJson<String?>(json['benefits']),
      benefitsArabic: serializer.fromJson<String?>(json['benefitsArabic']),
      grade: serializer.fromJson<String?>(json['grade']),
      gradeArabic: serializer.fromJson<String?>(json['gradeArabic']),
      gradesJson: serializer.fromJson<String?>(json['gradesJson']),
      takhrij: serializer.fromJson<String?>(json['takhrij']),
      takhrijArabic: serializer.fromJson<String?>(json['takhrijArabic']),
      link: serializer.fromJson<String?>(json['link']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'collectionId': serializer.toJson<String>(collectionId),
      'hadithKey': serializer.toJson<String>(hadithKey),
      'number': serializer.toJson<String>(number),
      'sortOrder': serializer.toJson<int>(sortOrder),
      'sectionId': serializer.toJson<int?>(sectionId),
      'title': serializer.toJson<String?>(title),
      'titleArabic': serializer.toJson<String?>(titleArabic),
      'textArabic': serializer.toJson<String?>(textArabic),
      'textEnglish': serializer.toJson<String?>(textEnglish),
      'explanation': serializer.toJson<String?>(explanation),
      'explanationArabic': serializer.toJson<String?>(explanationArabic),
      'benefits': serializer.toJson<String?>(benefits),
      'benefitsArabic': serializer.toJson<String?>(benefitsArabic),
      'grade': serializer.toJson<String?>(grade),
      'gradeArabic': serializer.toJson<String?>(gradeArabic),
      'gradesJson': serializer.toJson<String?>(gradesJson),
      'takhrij': serializer.toJson<String?>(takhrij),
      'takhrijArabic': serializer.toJson<String?>(takhrijArabic),
      'link': serializer.toJson<String?>(link),
    };
  }

  HadithRow copyWith({
    int? id,
    String? collectionId,
    String? hadithKey,
    String? number,
    int? sortOrder,
    Value<int?> sectionId = const Value.absent(),
    Value<String?> title = const Value.absent(),
    Value<String?> titleArabic = const Value.absent(),
    Value<String?> textArabic = const Value.absent(),
    Value<String?> textEnglish = const Value.absent(),
    Value<String?> explanation = const Value.absent(),
    Value<String?> explanationArabic = const Value.absent(),
    Value<String?> benefits = const Value.absent(),
    Value<String?> benefitsArabic = const Value.absent(),
    Value<String?> grade = const Value.absent(),
    Value<String?> gradeArabic = const Value.absent(),
    Value<String?> gradesJson = const Value.absent(),
    Value<String?> takhrij = const Value.absent(),
    Value<String?> takhrijArabic = const Value.absent(),
    Value<String?> link = const Value.absent(),
  }) => HadithRow(
    id: id ?? this.id,
    collectionId: collectionId ?? this.collectionId,
    hadithKey: hadithKey ?? this.hadithKey,
    number: number ?? this.number,
    sortOrder: sortOrder ?? this.sortOrder,
    sectionId: sectionId.present ? sectionId.value : this.sectionId,
    title: title.present ? title.value : this.title,
    titleArabic: titleArabic.present ? titleArabic.value : this.titleArabic,
    textArabic: textArabic.present ? textArabic.value : this.textArabic,
    textEnglish: textEnglish.present ? textEnglish.value : this.textEnglish,
    explanation: explanation.present ? explanation.value : this.explanation,
    explanationArabic: explanationArabic.present
        ? explanationArabic.value
        : this.explanationArabic,
    benefits: benefits.present ? benefits.value : this.benefits,
    benefitsArabic: benefitsArabic.present
        ? benefitsArabic.value
        : this.benefitsArabic,
    grade: grade.present ? grade.value : this.grade,
    gradeArabic: gradeArabic.present ? gradeArabic.value : this.gradeArabic,
    gradesJson: gradesJson.present ? gradesJson.value : this.gradesJson,
    takhrij: takhrij.present ? takhrij.value : this.takhrij,
    takhrijArabic: takhrijArabic.present
        ? takhrijArabic.value
        : this.takhrijArabic,
    link: link.present ? link.value : this.link,
  );
  HadithRow copyWithCompanion(HadithsCompanion data) {
    return HadithRow(
      id: data.id.present ? data.id.value : this.id,
      collectionId: data.collectionId.present
          ? data.collectionId.value
          : this.collectionId,
      hadithKey: data.hadithKey.present ? data.hadithKey.value : this.hadithKey,
      number: data.number.present ? data.number.value : this.number,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      sectionId: data.sectionId.present ? data.sectionId.value : this.sectionId,
      title: data.title.present ? data.title.value : this.title,
      titleArabic: data.titleArabic.present
          ? data.titleArabic.value
          : this.titleArabic,
      textArabic: data.textArabic.present
          ? data.textArabic.value
          : this.textArabic,
      textEnglish: data.textEnglish.present
          ? data.textEnglish.value
          : this.textEnglish,
      explanation: data.explanation.present
          ? data.explanation.value
          : this.explanation,
      explanationArabic: data.explanationArabic.present
          ? data.explanationArabic.value
          : this.explanationArabic,
      benefits: data.benefits.present ? data.benefits.value : this.benefits,
      benefitsArabic: data.benefitsArabic.present
          ? data.benefitsArabic.value
          : this.benefitsArabic,
      grade: data.grade.present ? data.grade.value : this.grade,
      gradeArabic: data.gradeArabic.present
          ? data.gradeArabic.value
          : this.gradeArabic,
      gradesJson: data.gradesJson.present
          ? data.gradesJson.value
          : this.gradesJson,
      takhrij: data.takhrij.present ? data.takhrij.value : this.takhrij,
      takhrijArabic: data.takhrijArabic.present
          ? data.takhrijArabic.value
          : this.takhrijArabic,
      link: data.link.present ? data.link.value : this.link,
    );
  }

  @override
  String toString() {
    return (StringBuffer('HadithRow(')
          ..write('id: $id, ')
          ..write('collectionId: $collectionId, ')
          ..write('hadithKey: $hadithKey, ')
          ..write('number: $number, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('sectionId: $sectionId, ')
          ..write('title: $title, ')
          ..write('titleArabic: $titleArabic, ')
          ..write('textArabic: $textArabic, ')
          ..write('textEnglish: $textEnglish, ')
          ..write('explanation: $explanation, ')
          ..write('explanationArabic: $explanationArabic, ')
          ..write('benefits: $benefits, ')
          ..write('benefitsArabic: $benefitsArabic, ')
          ..write('grade: $grade, ')
          ..write('gradeArabic: $gradeArabic, ')
          ..write('gradesJson: $gradesJson, ')
          ..write('takhrij: $takhrij, ')
          ..write('takhrijArabic: $takhrijArabic, ')
          ..write('link: $link')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    collectionId,
    hadithKey,
    number,
    sortOrder,
    sectionId,
    title,
    titleArabic,
    textArabic,
    textEnglish,
    explanation,
    explanationArabic,
    benefits,
    benefitsArabic,
    grade,
    gradeArabic,
    gradesJson,
    takhrij,
    takhrijArabic,
    link,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is HadithRow &&
          other.id == this.id &&
          other.collectionId == this.collectionId &&
          other.hadithKey == this.hadithKey &&
          other.number == this.number &&
          other.sortOrder == this.sortOrder &&
          other.sectionId == this.sectionId &&
          other.title == this.title &&
          other.titleArabic == this.titleArabic &&
          other.textArabic == this.textArabic &&
          other.textEnglish == this.textEnglish &&
          other.explanation == this.explanation &&
          other.explanationArabic == this.explanationArabic &&
          other.benefits == this.benefits &&
          other.benefitsArabic == this.benefitsArabic &&
          other.grade == this.grade &&
          other.gradeArabic == this.gradeArabic &&
          other.gradesJson == this.gradesJson &&
          other.takhrij == this.takhrij &&
          other.takhrijArabic == this.takhrijArabic &&
          other.link == this.link);
}

class HadithsCompanion extends UpdateCompanion<HadithRow> {
  final Value<int> id;
  final Value<String> collectionId;
  final Value<String> hadithKey;
  final Value<String> number;
  final Value<int> sortOrder;
  final Value<int?> sectionId;
  final Value<String?> title;
  final Value<String?> titleArabic;
  final Value<String?> textArabic;
  final Value<String?> textEnglish;
  final Value<String?> explanation;
  final Value<String?> explanationArabic;
  final Value<String?> benefits;
  final Value<String?> benefitsArabic;
  final Value<String?> grade;
  final Value<String?> gradeArabic;
  final Value<String?> gradesJson;
  final Value<String?> takhrij;
  final Value<String?> takhrijArabic;
  final Value<String?> link;
  const HadithsCompanion({
    this.id = const Value.absent(),
    this.collectionId = const Value.absent(),
    this.hadithKey = const Value.absent(),
    this.number = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.sectionId = const Value.absent(),
    this.title = const Value.absent(),
    this.titleArabic = const Value.absent(),
    this.textArabic = const Value.absent(),
    this.textEnglish = const Value.absent(),
    this.explanation = const Value.absent(),
    this.explanationArabic = const Value.absent(),
    this.benefits = const Value.absent(),
    this.benefitsArabic = const Value.absent(),
    this.grade = const Value.absent(),
    this.gradeArabic = const Value.absent(),
    this.gradesJson = const Value.absent(),
    this.takhrij = const Value.absent(),
    this.takhrijArabic = const Value.absent(),
    this.link = const Value.absent(),
  });
  HadithsCompanion.insert({
    this.id = const Value.absent(),
    required String collectionId,
    required String hadithKey,
    required String number,
    required int sortOrder,
    this.sectionId = const Value.absent(),
    this.title = const Value.absent(),
    this.titleArabic = const Value.absent(),
    this.textArabic = const Value.absent(),
    this.textEnglish = const Value.absent(),
    this.explanation = const Value.absent(),
    this.explanationArabic = const Value.absent(),
    this.benefits = const Value.absent(),
    this.benefitsArabic = const Value.absent(),
    this.grade = const Value.absent(),
    this.gradeArabic = const Value.absent(),
    this.gradesJson = const Value.absent(),
    this.takhrij = const Value.absent(),
    this.takhrijArabic = const Value.absent(),
    this.link = const Value.absent(),
  }) : collectionId = Value(collectionId),
       hadithKey = Value(hadithKey),
       number = Value(number),
       sortOrder = Value(sortOrder);
  static Insertable<HadithRow> custom({
    Expression<int>? id,
    Expression<String>? collectionId,
    Expression<String>? hadithKey,
    Expression<String>? number,
    Expression<int>? sortOrder,
    Expression<int>? sectionId,
    Expression<String>? title,
    Expression<String>? titleArabic,
    Expression<String>? textArabic,
    Expression<String>? textEnglish,
    Expression<String>? explanation,
    Expression<String>? explanationArabic,
    Expression<String>? benefits,
    Expression<String>? benefitsArabic,
    Expression<String>? grade,
    Expression<String>? gradeArabic,
    Expression<String>? gradesJson,
    Expression<String>? takhrij,
    Expression<String>? takhrijArabic,
    Expression<String>? link,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (collectionId != null) 'collection_id': collectionId,
      if (hadithKey != null) 'hadith_key': hadithKey,
      if (number != null) 'number': number,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (sectionId != null) 'section_id': sectionId,
      if (title != null) 'title': title,
      if (titleArabic != null) 'title_arabic': titleArabic,
      if (textArabic != null) 'text_arabic': textArabic,
      if (textEnglish != null) 'text_english': textEnglish,
      if (explanation != null) 'explanation': explanation,
      if (explanationArabic != null) 'explanation_arabic': explanationArabic,
      if (benefits != null) 'benefits': benefits,
      if (benefitsArabic != null) 'benefits_arabic': benefitsArabic,
      if (grade != null) 'grade': grade,
      if (gradeArabic != null) 'grade_arabic': gradeArabic,
      if (gradesJson != null) 'grades_json': gradesJson,
      if (takhrij != null) 'takhrij': takhrij,
      if (takhrijArabic != null) 'takhrij_arabic': takhrijArabic,
      if (link != null) 'link': link,
    });
  }

  HadithsCompanion copyWith({
    Value<int>? id,
    Value<String>? collectionId,
    Value<String>? hadithKey,
    Value<String>? number,
    Value<int>? sortOrder,
    Value<int?>? sectionId,
    Value<String?>? title,
    Value<String?>? titleArabic,
    Value<String?>? textArabic,
    Value<String?>? textEnglish,
    Value<String?>? explanation,
    Value<String?>? explanationArabic,
    Value<String?>? benefits,
    Value<String?>? benefitsArabic,
    Value<String?>? grade,
    Value<String?>? gradeArabic,
    Value<String?>? gradesJson,
    Value<String?>? takhrij,
    Value<String?>? takhrijArabic,
    Value<String?>? link,
  }) {
    return HadithsCompanion(
      id: id ?? this.id,
      collectionId: collectionId ?? this.collectionId,
      hadithKey: hadithKey ?? this.hadithKey,
      number: number ?? this.number,
      sortOrder: sortOrder ?? this.sortOrder,
      sectionId: sectionId ?? this.sectionId,
      title: title ?? this.title,
      titleArabic: titleArabic ?? this.titleArabic,
      textArabic: textArabic ?? this.textArabic,
      textEnglish: textEnglish ?? this.textEnglish,
      explanation: explanation ?? this.explanation,
      explanationArabic: explanationArabic ?? this.explanationArabic,
      benefits: benefits ?? this.benefits,
      benefitsArabic: benefitsArabic ?? this.benefitsArabic,
      grade: grade ?? this.grade,
      gradeArabic: gradeArabic ?? this.gradeArabic,
      gradesJson: gradesJson ?? this.gradesJson,
      takhrij: takhrij ?? this.takhrij,
      takhrijArabic: takhrijArabic ?? this.takhrijArabic,
      link: link ?? this.link,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (collectionId.present) {
      map['collection_id'] = Variable<String>(collectionId.value);
    }
    if (hadithKey.present) {
      map['hadith_key'] = Variable<String>(hadithKey.value);
    }
    if (number.present) {
      map['number'] = Variable<String>(number.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (sectionId.present) {
      map['section_id'] = Variable<int>(sectionId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (titleArabic.present) {
      map['title_arabic'] = Variable<String>(titleArabic.value);
    }
    if (textArabic.present) {
      map['text_arabic'] = Variable<String>(textArabic.value);
    }
    if (textEnglish.present) {
      map['text_english'] = Variable<String>(textEnglish.value);
    }
    if (explanation.present) {
      map['explanation'] = Variable<String>(explanation.value);
    }
    if (explanationArabic.present) {
      map['explanation_arabic'] = Variable<String>(explanationArabic.value);
    }
    if (benefits.present) {
      map['benefits'] = Variable<String>(benefits.value);
    }
    if (benefitsArabic.present) {
      map['benefits_arabic'] = Variable<String>(benefitsArabic.value);
    }
    if (grade.present) {
      map['grade'] = Variable<String>(grade.value);
    }
    if (gradeArabic.present) {
      map['grade_arabic'] = Variable<String>(gradeArabic.value);
    }
    if (gradesJson.present) {
      map['grades_json'] = Variable<String>(gradesJson.value);
    }
    if (takhrij.present) {
      map['takhrij'] = Variable<String>(takhrij.value);
    }
    if (takhrijArabic.present) {
      map['takhrij_arabic'] = Variable<String>(takhrijArabic.value);
    }
    if (link.present) {
      map['link'] = Variable<String>(link.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('HadithsCompanion(')
          ..write('id: $id, ')
          ..write('collectionId: $collectionId, ')
          ..write('hadithKey: $hadithKey, ')
          ..write('number: $number, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('sectionId: $sectionId, ')
          ..write('title: $title, ')
          ..write('titleArabic: $titleArabic, ')
          ..write('textArabic: $textArabic, ')
          ..write('textEnglish: $textEnglish, ')
          ..write('explanation: $explanation, ')
          ..write('explanationArabic: $explanationArabic, ')
          ..write('benefits: $benefits, ')
          ..write('benefitsArabic: $benefitsArabic, ')
          ..write('grade: $grade, ')
          ..write('gradeArabic: $gradeArabic, ')
          ..write('gradesJson: $gradesJson, ')
          ..write('takhrij: $takhrij, ')
          ..write('takhrijArabic: $takhrijArabic, ')
          ..write('link: $link')
          ..write(')'))
        .toString();
  }
}

class $HadithCollectionsTable extends HadithCollections
    with TableInfo<$HadithCollectionsTable, HadithCollectionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $HadithCollectionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleArabicMeta = const VerificationMeta(
    'titleArabic',
  );
  @override
  late final GeneratedColumn<String> titleArabic = GeneratedColumn<String>(
    'title_arabic',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _languageMeta = const VerificationMeta(
    'language',
  );
  @override
  late final GeneratedColumn<String> language = GeneratedColumn<String>(
    'language',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, title, titleArabic, language];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'hadith_collections';
  @override
  VerificationContext validateIntegrity(
    Insertable<HadithCollectionRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('title_arabic')) {
      context.handle(
        _titleArabicMeta,
        titleArabic.isAcceptableOrUnknown(
          data['title_arabic']!,
          _titleArabicMeta,
        ),
      );
    }
    if (data.containsKey('language')) {
      context.handle(
        _languageMeta,
        language.isAcceptableOrUnknown(data['language']!, _languageMeta),
      );
    } else if (isInserting) {
      context.missing(_languageMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  HadithCollectionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return HadithCollectionRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      titleArabic: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title_arabic'],
      ),
      language: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}language'],
      )!,
    );
  }

  @override
  $HadithCollectionsTable createAlias(String alias) {
    return $HadithCollectionsTable(attachedDatabase, alias);
  }
}

class HadithCollectionRow extends DataClass
    implements Insertable<HadithCollectionRow> {
  /// The pack id.
  final String id;
  final String title;
  final String? titleArabic;

  /// en (HadeethEnc English) or ar (Arabic-only editions).
  final String language;
  const HadithCollectionRow({
    required this.id,
    required this.title,
    this.titleArabic,
    required this.language,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['title'] = Variable<String>(title);
    if (!nullToAbsent || titleArabic != null) {
      map['title_arabic'] = Variable<String>(titleArabic);
    }
    map['language'] = Variable<String>(language);
    return map;
  }

  HadithCollectionsCompanion toCompanion(bool nullToAbsent) {
    return HadithCollectionsCompanion(
      id: Value(id),
      title: Value(title),
      titleArabic: titleArabic == null && nullToAbsent
          ? const Value.absent()
          : Value(titleArabic),
      language: Value(language),
    );
  }

  factory HadithCollectionRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return HadithCollectionRow(
      id: serializer.fromJson<String>(json['id']),
      title: serializer.fromJson<String>(json['title']),
      titleArabic: serializer.fromJson<String?>(json['titleArabic']),
      language: serializer.fromJson<String>(json['language']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'title': serializer.toJson<String>(title),
      'titleArabic': serializer.toJson<String?>(titleArabic),
      'language': serializer.toJson<String>(language),
    };
  }

  HadithCollectionRow copyWith({
    String? id,
    String? title,
    Value<String?> titleArabic = const Value.absent(),
    String? language,
  }) => HadithCollectionRow(
    id: id ?? this.id,
    title: title ?? this.title,
    titleArabic: titleArabic.present ? titleArabic.value : this.titleArabic,
    language: language ?? this.language,
  );
  HadithCollectionRow copyWithCompanion(HadithCollectionsCompanion data) {
    return HadithCollectionRow(
      id: data.id.present ? data.id.value : this.id,
      title: data.title.present ? data.title.value : this.title,
      titleArabic: data.titleArabic.present
          ? data.titleArabic.value
          : this.titleArabic,
      language: data.language.present ? data.language.value : this.language,
    );
  }

  @override
  String toString() {
    return (StringBuffer('HadithCollectionRow(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('titleArabic: $titleArabic, ')
          ..write('language: $language')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, title, titleArabic, language);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is HadithCollectionRow &&
          other.id == this.id &&
          other.title == this.title &&
          other.titleArabic == this.titleArabic &&
          other.language == this.language);
}

class HadithCollectionsCompanion extends UpdateCompanion<HadithCollectionRow> {
  final Value<String> id;
  final Value<String> title;
  final Value<String?> titleArabic;
  final Value<String> language;
  final Value<int> rowid;
  const HadithCollectionsCompanion({
    this.id = const Value.absent(),
    this.title = const Value.absent(),
    this.titleArabic = const Value.absent(),
    this.language = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  HadithCollectionsCompanion.insert({
    required String id,
    required String title,
    this.titleArabic = const Value.absent(),
    required String language,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       title = Value(title),
       language = Value(language);
  static Insertable<HadithCollectionRow> custom({
    Expression<String>? id,
    Expression<String>? title,
    Expression<String>? titleArabic,
    Expression<String>? language,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (title != null) 'title': title,
      if (titleArabic != null) 'title_arabic': titleArabic,
      if (language != null) 'language': language,
      if (rowid != null) 'rowid': rowid,
    });
  }

  HadithCollectionsCompanion copyWith({
    Value<String>? id,
    Value<String>? title,
    Value<String?>? titleArabic,
    Value<String>? language,
    Value<int>? rowid,
  }) {
    return HadithCollectionsCompanion(
      id: id ?? this.id,
      title: title ?? this.title,
      titleArabic: titleArabic ?? this.titleArabic,
      language: language ?? this.language,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (titleArabic.present) {
      map['title_arabic'] = Variable<String>(titleArabic.value);
    }
    if (language.present) {
      map['language'] = Variable<String>(language.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('HadithCollectionsCompanion(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('titleArabic: $titleArabic, ')
          ..write('language: $language, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ContentPacksTable extends ContentPacks
    with TableInfo<$ContentPacksTable, ContentPackRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ContentPacksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _languageMeta = const VerificationMeta(
    'language',
  );
  @override
  late final GeneratedColumn<String> language = GeneratedColumn<String>(
    'language',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _versionMeta = const VerificationMeta(
    'version',
  );
  @override
  late final GeneratedColumn<String> version = GeneratedColumn<String>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _attributionMeta = const VerificationMeta(
    'attribution',
  );
  @override
  late final GeneratedColumn<String> attribution = GeneratedColumn<String>(
    'attribution',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceUrlMeta = const VerificationMeta(
    'sourceUrl',
  );
  @override
  late final GeneratedColumn<String> sourceUrl = GeneratedColumn<String>(
    'source_url',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updateCheckUrlMeta = const VerificationMeta(
    'updateCheckUrl',
  );
  @override
  late final GeneratedColumn<String> updateCheckUrl = GeneratedColumn<String>(
    'update_check_url',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> installedAt =
      GeneratedColumn<int>(
        'installed_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($ContentPacksTable.$converterinstalledAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> checkedAt =
      GeneratedColumn<int>(
        'checked_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($ContentPacksTable.$convertercheckedAtn);
  static const VerificationMeta _latestVersionMeta = const VerificationMeta(
    'latestVersion',
  );
  @override
  late final GeneratedColumn<String> latestVersion = GeneratedColumn<String>(
    'latest_version',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _syncTokenMeta = const VerificationMeta(
    'syncToken',
  );
  @override
  late final GeneratedColumn<String> syncToken = GeneratedColumn<String>(
    'sync_token',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    kind,
    title,
    language,
    version,
    attribution,
    sourceUrl,
    updateCheckUrl,
    installedAt,
    checkedAt,
    latestVersion,
    syncToken,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'content_packs';
  @override
  VerificationContext validateIntegrity(
    Insertable<ContentPackRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('language')) {
      context.handle(
        _languageMeta,
        language.isAcceptableOrUnknown(data['language']!, _languageMeta),
      );
    }
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    } else if (isInserting) {
      context.missing(_versionMeta);
    }
    if (data.containsKey('attribution')) {
      context.handle(
        _attributionMeta,
        attribution.isAcceptableOrUnknown(
          data['attribution']!,
          _attributionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_attributionMeta);
    }
    if (data.containsKey('source_url')) {
      context.handle(
        _sourceUrlMeta,
        sourceUrl.isAcceptableOrUnknown(data['source_url']!, _sourceUrlMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceUrlMeta);
    }
    if (data.containsKey('update_check_url')) {
      context.handle(
        _updateCheckUrlMeta,
        updateCheckUrl.isAcceptableOrUnknown(
          data['update_check_url']!,
          _updateCheckUrlMeta,
        ),
      );
    }
    if (data.containsKey('latest_version')) {
      context.handle(
        _latestVersionMeta,
        latestVersion.isAcceptableOrUnknown(
          data['latest_version']!,
          _latestVersionMeta,
        ),
      );
    }
    if (data.containsKey('sync_token')) {
      context.handle(
        _syncTokenMeta,
        syncToken.isAcceptableOrUnknown(data['sync_token']!, _syncTokenMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ContentPackRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ContentPackRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      language: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}language'],
      ),
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}version'],
      )!,
      attribution: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}attribution'],
      )!,
      sourceUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_url'],
      )!,
      updateCheckUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}update_check_url'],
      ),
      installedAt: $ContentPacksTable.$converterinstalledAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}installed_at'],
        )!,
      ),
      checkedAt: $ContentPacksTable.$convertercheckedAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}checked_at'],
        ),
      ),
      latestVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}latest_version'],
      ),
      syncToken: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_token'],
      ),
    );
  }

  @override
  $ContentPacksTable createAlias(String alias) {
    return $ContentPacksTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $converterinstalledAt =
      const UtcDateTimeConverter();
  static TypeConverter<DateTime, int> $convertercheckedAt =
      const UtcDateTimeConverter();
  static TypeConverter<DateTime?, int?> $convertercheckedAtn =
      NullAwareTypeConverter.wrap($convertercheckedAt);
}

class ContentPackRow extends DataClass implements Insertable<ContentPackRow> {
  /// Catalog pack id (`hadeethenc-en`) or `qf-<group>-<id>` for Quran
  /// Foundation resources.
  final String id;

  /// `PackKind` name: hadithCollection | quranTranslation | tafsir |
  /// wordByWord.
  final String kind;
  final String title;
  final String? language;

  /// The source's version of what was imported (e.g. `1.25.0`).
  final String version;

  /// The credit the source asks for, shown wherever the content is.
  final String attribution;
  final String sourceUrl;

  /// Where a newer version is announced (HadeethEnc check page); null when
  /// the source is pinned or synced another way.
  final String? updateCheckUrl;
  final DateTime installedAt;

  /// Last update check or Content Sync run (UTC).
  final DateTime? checkedAt;

  /// Newest version the last update check reported, if newer.
  final String? latestVersion;

  /// Quran Foundation Content Sync checkpoint (`next_sync_token`).
  final String? syncToken;
  const ContentPackRow({
    required this.id,
    required this.kind,
    required this.title,
    this.language,
    required this.version,
    required this.attribution,
    required this.sourceUrl,
    this.updateCheckUrl,
    required this.installedAt,
    this.checkedAt,
    this.latestVersion,
    this.syncToken,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['kind'] = Variable<String>(kind);
    map['title'] = Variable<String>(title);
    if (!nullToAbsent || language != null) {
      map['language'] = Variable<String>(language);
    }
    map['version'] = Variable<String>(version);
    map['attribution'] = Variable<String>(attribution);
    map['source_url'] = Variable<String>(sourceUrl);
    if (!nullToAbsent || updateCheckUrl != null) {
      map['update_check_url'] = Variable<String>(updateCheckUrl);
    }
    {
      map['installed_at'] = Variable<int>(
        $ContentPacksTable.$converterinstalledAt.toSql(installedAt),
      );
    }
    if (!nullToAbsent || checkedAt != null) {
      map['checked_at'] = Variable<int>(
        $ContentPacksTable.$convertercheckedAtn.toSql(checkedAt),
      );
    }
    if (!nullToAbsent || latestVersion != null) {
      map['latest_version'] = Variable<String>(latestVersion);
    }
    if (!nullToAbsent || syncToken != null) {
      map['sync_token'] = Variable<String>(syncToken);
    }
    return map;
  }

  ContentPacksCompanion toCompanion(bool nullToAbsent) {
    return ContentPacksCompanion(
      id: Value(id),
      kind: Value(kind),
      title: Value(title),
      language: language == null && nullToAbsent
          ? const Value.absent()
          : Value(language),
      version: Value(version),
      attribution: Value(attribution),
      sourceUrl: Value(sourceUrl),
      updateCheckUrl: updateCheckUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(updateCheckUrl),
      installedAt: Value(installedAt),
      checkedAt: checkedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(checkedAt),
      latestVersion: latestVersion == null && nullToAbsent
          ? const Value.absent()
          : Value(latestVersion),
      syncToken: syncToken == null && nullToAbsent
          ? const Value.absent()
          : Value(syncToken),
    );
  }

  factory ContentPackRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ContentPackRow(
      id: serializer.fromJson<String>(json['id']),
      kind: serializer.fromJson<String>(json['kind']),
      title: serializer.fromJson<String>(json['title']),
      language: serializer.fromJson<String?>(json['language']),
      version: serializer.fromJson<String>(json['version']),
      attribution: serializer.fromJson<String>(json['attribution']),
      sourceUrl: serializer.fromJson<String>(json['sourceUrl']),
      updateCheckUrl: serializer.fromJson<String?>(json['updateCheckUrl']),
      installedAt: serializer.fromJson<DateTime>(json['installedAt']),
      checkedAt: serializer.fromJson<DateTime?>(json['checkedAt']),
      latestVersion: serializer.fromJson<String?>(json['latestVersion']),
      syncToken: serializer.fromJson<String?>(json['syncToken']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'kind': serializer.toJson<String>(kind),
      'title': serializer.toJson<String>(title),
      'language': serializer.toJson<String?>(language),
      'version': serializer.toJson<String>(version),
      'attribution': serializer.toJson<String>(attribution),
      'sourceUrl': serializer.toJson<String>(sourceUrl),
      'updateCheckUrl': serializer.toJson<String?>(updateCheckUrl),
      'installedAt': serializer.toJson<DateTime>(installedAt),
      'checkedAt': serializer.toJson<DateTime?>(checkedAt),
      'latestVersion': serializer.toJson<String?>(latestVersion),
      'syncToken': serializer.toJson<String?>(syncToken),
    };
  }

  ContentPackRow copyWith({
    String? id,
    String? kind,
    String? title,
    Value<String?> language = const Value.absent(),
    String? version,
    String? attribution,
    String? sourceUrl,
    Value<String?> updateCheckUrl = const Value.absent(),
    DateTime? installedAt,
    Value<DateTime?> checkedAt = const Value.absent(),
    Value<String?> latestVersion = const Value.absent(),
    Value<String?> syncToken = const Value.absent(),
  }) => ContentPackRow(
    id: id ?? this.id,
    kind: kind ?? this.kind,
    title: title ?? this.title,
    language: language.present ? language.value : this.language,
    version: version ?? this.version,
    attribution: attribution ?? this.attribution,
    sourceUrl: sourceUrl ?? this.sourceUrl,
    updateCheckUrl: updateCheckUrl.present
        ? updateCheckUrl.value
        : this.updateCheckUrl,
    installedAt: installedAt ?? this.installedAt,
    checkedAt: checkedAt.present ? checkedAt.value : this.checkedAt,
    latestVersion: latestVersion.present
        ? latestVersion.value
        : this.latestVersion,
    syncToken: syncToken.present ? syncToken.value : this.syncToken,
  );
  ContentPackRow copyWithCompanion(ContentPacksCompanion data) {
    return ContentPackRow(
      id: data.id.present ? data.id.value : this.id,
      kind: data.kind.present ? data.kind.value : this.kind,
      title: data.title.present ? data.title.value : this.title,
      language: data.language.present ? data.language.value : this.language,
      version: data.version.present ? data.version.value : this.version,
      attribution: data.attribution.present
          ? data.attribution.value
          : this.attribution,
      sourceUrl: data.sourceUrl.present ? data.sourceUrl.value : this.sourceUrl,
      updateCheckUrl: data.updateCheckUrl.present
          ? data.updateCheckUrl.value
          : this.updateCheckUrl,
      installedAt: data.installedAt.present
          ? data.installedAt.value
          : this.installedAt,
      checkedAt: data.checkedAt.present ? data.checkedAt.value : this.checkedAt,
      latestVersion: data.latestVersion.present
          ? data.latestVersion.value
          : this.latestVersion,
      syncToken: data.syncToken.present ? data.syncToken.value : this.syncToken,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ContentPackRow(')
          ..write('id: $id, ')
          ..write('kind: $kind, ')
          ..write('title: $title, ')
          ..write('language: $language, ')
          ..write('version: $version, ')
          ..write('attribution: $attribution, ')
          ..write('sourceUrl: $sourceUrl, ')
          ..write('updateCheckUrl: $updateCheckUrl, ')
          ..write('installedAt: $installedAt, ')
          ..write('checkedAt: $checkedAt, ')
          ..write('latestVersion: $latestVersion, ')
          ..write('syncToken: $syncToken')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    kind,
    title,
    language,
    version,
    attribution,
    sourceUrl,
    updateCheckUrl,
    installedAt,
    checkedAt,
    latestVersion,
    syncToken,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ContentPackRow &&
          other.id == this.id &&
          other.kind == this.kind &&
          other.title == this.title &&
          other.language == this.language &&
          other.version == this.version &&
          other.attribution == this.attribution &&
          other.sourceUrl == this.sourceUrl &&
          other.updateCheckUrl == this.updateCheckUrl &&
          other.installedAt == this.installedAt &&
          other.checkedAt == this.checkedAt &&
          other.latestVersion == this.latestVersion &&
          other.syncToken == this.syncToken);
}

class ContentPacksCompanion extends UpdateCompanion<ContentPackRow> {
  final Value<String> id;
  final Value<String> kind;
  final Value<String> title;
  final Value<String?> language;
  final Value<String> version;
  final Value<String> attribution;
  final Value<String> sourceUrl;
  final Value<String?> updateCheckUrl;
  final Value<DateTime> installedAt;
  final Value<DateTime?> checkedAt;
  final Value<String?> latestVersion;
  final Value<String?> syncToken;
  final Value<int> rowid;
  const ContentPacksCompanion({
    this.id = const Value.absent(),
    this.kind = const Value.absent(),
    this.title = const Value.absent(),
    this.language = const Value.absent(),
    this.version = const Value.absent(),
    this.attribution = const Value.absent(),
    this.sourceUrl = const Value.absent(),
    this.updateCheckUrl = const Value.absent(),
    this.installedAt = const Value.absent(),
    this.checkedAt = const Value.absent(),
    this.latestVersion = const Value.absent(),
    this.syncToken = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ContentPacksCompanion.insert({
    required String id,
    required String kind,
    required String title,
    this.language = const Value.absent(),
    required String version,
    required String attribution,
    required String sourceUrl,
    this.updateCheckUrl = const Value.absent(),
    required DateTime installedAt,
    this.checkedAt = const Value.absent(),
    this.latestVersion = const Value.absent(),
    this.syncToken = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       kind = Value(kind),
       title = Value(title),
       version = Value(version),
       attribution = Value(attribution),
       sourceUrl = Value(sourceUrl),
       installedAt = Value(installedAt);
  static Insertable<ContentPackRow> custom({
    Expression<String>? id,
    Expression<String>? kind,
    Expression<String>? title,
    Expression<String>? language,
    Expression<String>? version,
    Expression<String>? attribution,
    Expression<String>? sourceUrl,
    Expression<String>? updateCheckUrl,
    Expression<int>? installedAt,
    Expression<int>? checkedAt,
    Expression<String>? latestVersion,
    Expression<String>? syncToken,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (kind != null) 'kind': kind,
      if (title != null) 'title': title,
      if (language != null) 'language': language,
      if (version != null) 'version': version,
      if (attribution != null) 'attribution': attribution,
      if (sourceUrl != null) 'source_url': sourceUrl,
      if (updateCheckUrl != null) 'update_check_url': updateCheckUrl,
      if (installedAt != null) 'installed_at': installedAt,
      if (checkedAt != null) 'checked_at': checkedAt,
      if (latestVersion != null) 'latest_version': latestVersion,
      if (syncToken != null) 'sync_token': syncToken,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ContentPacksCompanion copyWith({
    Value<String>? id,
    Value<String>? kind,
    Value<String>? title,
    Value<String?>? language,
    Value<String>? version,
    Value<String>? attribution,
    Value<String>? sourceUrl,
    Value<String?>? updateCheckUrl,
    Value<DateTime>? installedAt,
    Value<DateTime?>? checkedAt,
    Value<String?>? latestVersion,
    Value<String?>? syncToken,
    Value<int>? rowid,
  }) {
    return ContentPacksCompanion(
      id: id ?? this.id,
      kind: kind ?? this.kind,
      title: title ?? this.title,
      language: language ?? this.language,
      version: version ?? this.version,
      attribution: attribution ?? this.attribution,
      sourceUrl: sourceUrl ?? this.sourceUrl,
      updateCheckUrl: updateCheckUrl ?? this.updateCheckUrl,
      installedAt: installedAt ?? this.installedAt,
      checkedAt: checkedAt ?? this.checkedAt,
      latestVersion: latestVersion ?? this.latestVersion,
      syncToken: syncToken ?? this.syncToken,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (language.present) {
      map['language'] = Variable<String>(language.value);
    }
    if (version.present) {
      map['version'] = Variable<String>(version.value);
    }
    if (attribution.present) {
      map['attribution'] = Variable<String>(attribution.value);
    }
    if (sourceUrl.present) {
      map['source_url'] = Variable<String>(sourceUrl.value);
    }
    if (updateCheckUrl.present) {
      map['update_check_url'] = Variable<String>(updateCheckUrl.value);
    }
    if (installedAt.present) {
      map['installed_at'] = Variable<int>(
        $ContentPacksTable.$converterinstalledAt.toSql(installedAt.value),
      );
    }
    if (checkedAt.present) {
      map['checked_at'] = Variable<int>(
        $ContentPacksTable.$convertercheckedAtn.toSql(checkedAt.value),
      );
    }
    if (latestVersion.present) {
      map['latest_version'] = Variable<String>(latestVersion.value);
    }
    if (syncToken.present) {
      map['sync_token'] = Variable<String>(syncToken.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ContentPacksCompanion(')
          ..write('id: $id, ')
          ..write('kind: $kind, ')
          ..write('title: $title, ')
          ..write('language: $language, ')
          ..write('version: $version, ')
          ..write('attribution: $attribution, ')
          ..write('sourceUrl: $sourceUrl, ')
          ..write('updateCheckUrl: $updateCheckUrl, ')
          ..write('installedAt: $installedAt, ')
          ..write('checkedAt: $checkedAt, ')
          ..write('latestVersion: $latestVersion, ')
          ..write('syncToken: $syncToken, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $HadithCategoriesTable extends HadithCategories
    with TableInfo<$HadithCategoriesTable, HadithCategoryRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $HadithCategoriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _collectionIdMeta = const VerificationMeta(
    'collectionId',
  );
  @override
  late final GeneratedColumn<String> collectionId = GeneratedColumn<String>(
    'collection_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _parentIdMeta = const VerificationMeta(
    'parentId',
  );
  @override
  late final GeneratedColumn<int> parentId = GeneratedColumn<int>(
    'parent_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _hadithCountMeta = const VerificationMeta(
    'hadithCount',
  );
  @override
  late final GeneratedColumn<int> hadithCount = GeneratedColumn<int>(
    'hadith_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    collectionId,
    id,
    parentId,
    title,
    hadithCount,
    sortOrder,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'hadith_categories';
  @override
  VerificationContext validateIntegrity(
    Insertable<HadithCategoryRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('collection_id')) {
      context.handle(
        _collectionIdMeta,
        collectionId.isAcceptableOrUnknown(
          data['collection_id']!,
          _collectionIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_collectionIdMeta);
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('parent_id')) {
      context.handle(
        _parentIdMeta,
        parentId.isAcceptableOrUnknown(data['parent_id']!, _parentIdMeta),
      );
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('hadith_count')) {
      context.handle(
        _hadithCountMeta,
        hadithCount.isAcceptableOrUnknown(
          data['hadith_count']!,
          _hadithCountMeta,
        ),
      );
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {collectionId, id};
  @override
  HadithCategoryRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return HadithCategoryRow(
      collectionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}collection_id'],
      )!,
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      parentId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}parent_id'],
      ),
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      hadithCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}hadith_count'],
      )!,
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
    );
  }

  @override
  $HadithCategoriesTable createAlias(String alias) {
    return $HadithCategoriesTable(attachedDatabase, alias);
  }
}

class HadithCategoryRow extends DataClass
    implements Insertable<HadithCategoryRow> {
  final String collectionId;
  final int id;
  final int? parentId;
  final String title;
  final int hadithCount;
  final int sortOrder;
  const HadithCategoryRow({
    required this.collectionId,
    required this.id,
    this.parentId,
    required this.title,
    required this.hadithCount,
    required this.sortOrder,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['collection_id'] = Variable<String>(collectionId);
    map['id'] = Variable<int>(id);
    if (!nullToAbsent || parentId != null) {
      map['parent_id'] = Variable<int>(parentId);
    }
    map['title'] = Variable<String>(title);
    map['hadith_count'] = Variable<int>(hadithCount);
    map['sort_order'] = Variable<int>(sortOrder);
    return map;
  }

  HadithCategoriesCompanion toCompanion(bool nullToAbsent) {
    return HadithCategoriesCompanion(
      collectionId: Value(collectionId),
      id: Value(id),
      parentId: parentId == null && nullToAbsent
          ? const Value.absent()
          : Value(parentId),
      title: Value(title),
      hadithCount: Value(hadithCount),
      sortOrder: Value(sortOrder),
    );
  }

  factory HadithCategoryRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return HadithCategoryRow(
      collectionId: serializer.fromJson<String>(json['collectionId']),
      id: serializer.fromJson<int>(json['id']),
      parentId: serializer.fromJson<int?>(json['parentId']),
      title: serializer.fromJson<String>(json['title']),
      hadithCount: serializer.fromJson<int>(json['hadithCount']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'collectionId': serializer.toJson<String>(collectionId),
      'id': serializer.toJson<int>(id),
      'parentId': serializer.toJson<int?>(parentId),
      'title': serializer.toJson<String>(title),
      'hadithCount': serializer.toJson<int>(hadithCount),
      'sortOrder': serializer.toJson<int>(sortOrder),
    };
  }

  HadithCategoryRow copyWith({
    String? collectionId,
    int? id,
    Value<int?> parentId = const Value.absent(),
    String? title,
    int? hadithCount,
    int? sortOrder,
  }) => HadithCategoryRow(
    collectionId: collectionId ?? this.collectionId,
    id: id ?? this.id,
    parentId: parentId.present ? parentId.value : this.parentId,
    title: title ?? this.title,
    hadithCount: hadithCount ?? this.hadithCount,
    sortOrder: sortOrder ?? this.sortOrder,
  );
  HadithCategoryRow copyWithCompanion(HadithCategoriesCompanion data) {
    return HadithCategoryRow(
      collectionId: data.collectionId.present
          ? data.collectionId.value
          : this.collectionId,
      id: data.id.present ? data.id.value : this.id,
      parentId: data.parentId.present ? data.parentId.value : this.parentId,
      title: data.title.present ? data.title.value : this.title,
      hadithCount: data.hadithCount.present
          ? data.hadithCount.value
          : this.hadithCount,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
    );
  }

  @override
  String toString() {
    return (StringBuffer('HadithCategoryRow(')
          ..write('collectionId: $collectionId, ')
          ..write('id: $id, ')
          ..write('parentId: $parentId, ')
          ..write('title: $title, ')
          ..write('hadithCount: $hadithCount, ')
          ..write('sortOrder: $sortOrder')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(collectionId, id, parentId, title, hadithCount, sortOrder);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is HadithCategoryRow &&
          other.collectionId == this.collectionId &&
          other.id == this.id &&
          other.parentId == this.parentId &&
          other.title == this.title &&
          other.hadithCount == this.hadithCount &&
          other.sortOrder == this.sortOrder);
}

class HadithCategoriesCompanion extends UpdateCompanion<HadithCategoryRow> {
  final Value<String> collectionId;
  final Value<int> id;
  final Value<int?> parentId;
  final Value<String> title;
  final Value<int> hadithCount;
  final Value<int> sortOrder;
  final Value<int> rowid;
  const HadithCategoriesCompanion({
    this.collectionId = const Value.absent(),
    this.id = const Value.absent(),
    this.parentId = const Value.absent(),
    this.title = const Value.absent(),
    this.hadithCount = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  HadithCategoriesCompanion.insert({
    required String collectionId,
    required int id,
    this.parentId = const Value.absent(),
    required String title,
    this.hadithCount = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : collectionId = Value(collectionId),
       id = Value(id),
       title = Value(title);
  static Insertable<HadithCategoryRow> custom({
    Expression<String>? collectionId,
    Expression<int>? id,
    Expression<int>? parentId,
    Expression<String>? title,
    Expression<int>? hadithCount,
    Expression<int>? sortOrder,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (collectionId != null) 'collection_id': collectionId,
      if (id != null) 'id': id,
      if (parentId != null) 'parent_id': parentId,
      if (title != null) 'title': title,
      if (hadithCount != null) 'hadith_count': hadithCount,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (rowid != null) 'rowid': rowid,
    });
  }

  HadithCategoriesCompanion copyWith({
    Value<String>? collectionId,
    Value<int>? id,
    Value<int?>? parentId,
    Value<String>? title,
    Value<int>? hadithCount,
    Value<int>? sortOrder,
    Value<int>? rowid,
  }) {
    return HadithCategoriesCompanion(
      collectionId: collectionId ?? this.collectionId,
      id: id ?? this.id,
      parentId: parentId ?? this.parentId,
      title: title ?? this.title,
      hadithCount: hadithCount ?? this.hadithCount,
      sortOrder: sortOrder ?? this.sortOrder,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (collectionId.present) {
      map['collection_id'] = Variable<String>(collectionId.value);
    }
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (parentId.present) {
      map['parent_id'] = Variable<int>(parentId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (hadithCount.present) {
      map['hadith_count'] = Variable<int>(hadithCount.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('HadithCategoriesCompanion(')
          ..write('collectionId: $collectionId, ')
          ..write('id: $id, ')
          ..write('parentId: $parentId, ')
          ..write('title: $title, ')
          ..write('hadithCount: $hadithCount, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $HadithCategoryLinksTable extends HadithCategoryLinks
    with TableInfo<$HadithCategoryLinksTable, HadithCategoryLinkRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $HadithCategoryLinksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _collectionIdMeta = const VerificationMeta(
    'collectionId',
  );
  @override
  late final GeneratedColumn<String> collectionId = GeneratedColumn<String>(
    'collection_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta(
    'categoryId',
  );
  @override
  late final GeneratedColumn<int> categoryId = GeneratedColumn<int>(
    'category_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _hadithKeyMeta = const VerificationMeta(
    'hadithKey',
  );
  @override
  late final GeneratedColumn<String> hadithKey = GeneratedColumn<String>(
    'hadith_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [collectionId, categoryId, hadithKey];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'hadith_category_links';
  @override
  VerificationContext validateIntegrity(
    Insertable<HadithCategoryLinkRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('collection_id')) {
      context.handle(
        _collectionIdMeta,
        collectionId.isAcceptableOrUnknown(
          data['collection_id']!,
          _collectionIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_collectionIdMeta);
    }
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryIdMeta);
    }
    if (data.containsKey('hadith_key')) {
      context.handle(
        _hadithKeyMeta,
        hadithKey.isAcceptableOrUnknown(data['hadith_key']!, _hadithKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_hadithKeyMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {collectionId, categoryId, hadithKey};
  @override
  HadithCategoryLinkRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return HadithCategoryLinkRow(
      collectionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}collection_id'],
      )!,
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}category_id'],
      )!,
      hadithKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}hadith_key'],
      )!,
    );
  }

  @override
  $HadithCategoryLinksTable createAlias(String alias) {
    return $HadithCategoryLinksTable(attachedDatabase, alias);
  }
}

class HadithCategoryLinkRow extends DataClass
    implements Insertable<HadithCategoryLinkRow> {
  final String collectionId;
  final int categoryId;
  final String hadithKey;
  const HadithCategoryLinkRow({
    required this.collectionId,
    required this.categoryId,
    required this.hadithKey,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['collection_id'] = Variable<String>(collectionId);
    map['category_id'] = Variable<int>(categoryId);
    map['hadith_key'] = Variable<String>(hadithKey);
    return map;
  }

  HadithCategoryLinksCompanion toCompanion(bool nullToAbsent) {
    return HadithCategoryLinksCompanion(
      collectionId: Value(collectionId),
      categoryId: Value(categoryId),
      hadithKey: Value(hadithKey),
    );
  }

  factory HadithCategoryLinkRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return HadithCategoryLinkRow(
      collectionId: serializer.fromJson<String>(json['collectionId']),
      categoryId: serializer.fromJson<int>(json['categoryId']),
      hadithKey: serializer.fromJson<String>(json['hadithKey']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'collectionId': serializer.toJson<String>(collectionId),
      'categoryId': serializer.toJson<int>(categoryId),
      'hadithKey': serializer.toJson<String>(hadithKey),
    };
  }

  HadithCategoryLinkRow copyWith({
    String? collectionId,
    int? categoryId,
    String? hadithKey,
  }) => HadithCategoryLinkRow(
    collectionId: collectionId ?? this.collectionId,
    categoryId: categoryId ?? this.categoryId,
    hadithKey: hadithKey ?? this.hadithKey,
  );
  HadithCategoryLinkRow copyWithCompanion(HadithCategoryLinksCompanion data) {
    return HadithCategoryLinkRow(
      collectionId: data.collectionId.present
          ? data.collectionId.value
          : this.collectionId,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
      hadithKey: data.hadithKey.present ? data.hadithKey.value : this.hadithKey,
    );
  }

  @override
  String toString() {
    return (StringBuffer('HadithCategoryLinkRow(')
          ..write('collectionId: $collectionId, ')
          ..write('categoryId: $categoryId, ')
          ..write('hadithKey: $hadithKey')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(collectionId, categoryId, hadithKey);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is HadithCategoryLinkRow &&
          other.collectionId == this.collectionId &&
          other.categoryId == this.categoryId &&
          other.hadithKey == this.hadithKey);
}

class HadithCategoryLinksCompanion
    extends UpdateCompanion<HadithCategoryLinkRow> {
  final Value<String> collectionId;
  final Value<int> categoryId;
  final Value<String> hadithKey;
  final Value<int> rowid;
  const HadithCategoryLinksCompanion({
    this.collectionId = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.hadithKey = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  HadithCategoryLinksCompanion.insert({
    required String collectionId,
    required int categoryId,
    required String hadithKey,
    this.rowid = const Value.absent(),
  }) : collectionId = Value(collectionId),
       categoryId = Value(categoryId),
       hadithKey = Value(hadithKey);
  static Insertable<HadithCategoryLinkRow> custom({
    Expression<String>? collectionId,
    Expression<int>? categoryId,
    Expression<String>? hadithKey,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (collectionId != null) 'collection_id': collectionId,
      if (categoryId != null) 'category_id': categoryId,
      if (hadithKey != null) 'hadith_key': hadithKey,
      if (rowid != null) 'rowid': rowid,
    });
  }

  HadithCategoryLinksCompanion copyWith({
    Value<String>? collectionId,
    Value<int>? categoryId,
    Value<String>? hadithKey,
    Value<int>? rowid,
  }) {
    return HadithCategoryLinksCompanion(
      collectionId: collectionId ?? this.collectionId,
      categoryId: categoryId ?? this.categoryId,
      hadithKey: hadithKey ?? this.hadithKey,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (collectionId.present) {
      map['collection_id'] = Variable<String>(collectionId.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<int>(categoryId.value);
    }
    if (hadithKey.present) {
      map['hadith_key'] = Variable<String>(hadithKey.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('HadithCategoryLinksCompanion(')
          ..write('collectionId: $collectionId, ')
          ..write('categoryId: $categoryId, ')
          ..write('hadithKey: $hadithKey, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $QuranTranslationsTable extends QuranTranslations
    with TableInfo<$QuranTranslationsTable, QuranTranslationRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $QuranTranslationsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _resourceIdMeta = const VerificationMeta(
    'resourceId',
  );
  @override
  late final GeneratedColumn<int> resourceId = GeneratedColumn<int>(
    'resource_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _recordIdMeta = const VerificationMeta(
    'recordId',
  );
  @override
  late final GeneratedColumn<int> recordId = GeneratedColumn<int>(
    'record_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _surahMeta = const VerificationMeta('surah');
  @override
  late final GeneratedColumn<int> surah = GeneratedColumn<int>(
    'surah',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ayahMeta = const VerificationMeta('ayah');
  @override
  late final GeneratedColumn<int> ayah = GeneratedColumn<int>(
    'ayah',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bodyMeta = const VerificationMeta('body');
  @override
  late final GeneratedColumn<String> body = GeneratedColumn<String>(
    'body',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _footnotesJsonMeta = const VerificationMeta(
    'footnotesJson',
  );
  @override
  late final GeneratedColumn<String> footnotesJson = GeneratedColumn<String>(
    'footnotes_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    resourceId,
    recordId,
    surah,
    ayah,
    body,
    footnotesJson,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'quran_translations';
  @override
  VerificationContext validateIntegrity(
    Insertable<QuranTranslationRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('resource_id')) {
      context.handle(
        _resourceIdMeta,
        resourceId.isAcceptableOrUnknown(data['resource_id']!, _resourceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_resourceIdMeta);
    }
    if (data.containsKey('record_id')) {
      context.handle(
        _recordIdMeta,
        recordId.isAcceptableOrUnknown(data['record_id']!, _recordIdMeta),
      );
    } else if (isInserting) {
      context.missing(_recordIdMeta);
    }
    if (data.containsKey('surah')) {
      context.handle(
        _surahMeta,
        surah.isAcceptableOrUnknown(data['surah']!, _surahMeta),
      );
    } else if (isInserting) {
      context.missing(_surahMeta);
    }
    if (data.containsKey('ayah')) {
      context.handle(
        _ayahMeta,
        ayah.isAcceptableOrUnknown(data['ayah']!, _ayahMeta),
      );
    } else if (isInserting) {
      context.missing(_ayahMeta);
    }
    if (data.containsKey('body')) {
      context.handle(
        _bodyMeta,
        body.isAcceptableOrUnknown(data['body']!, _bodyMeta),
      );
    } else if (isInserting) {
      context.missing(_bodyMeta);
    }
    if (data.containsKey('footnotes_json')) {
      context.handle(
        _footnotesJsonMeta,
        footnotesJson.isAcceptableOrUnknown(
          data['footnotes_json']!,
          _footnotesJsonMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {resourceId, recordId};
  @override
  QuranTranslationRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return QuranTranslationRow(
      resourceId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}resource_id'],
      )!,
      recordId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}record_id'],
      )!,
      surah: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}surah'],
      )!,
      ayah: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}ayah'],
      )!,
      body: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}body'],
      )!,
      footnotesJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}footnotes_json'],
      ),
    );
  }

  @override
  $QuranTranslationsTable createAlias(String alias) {
    return $QuranTranslationsTable(attachedDatabase, alias);
  }
}

class QuranTranslationRow extends DataClass
    implements Insertable<QuranTranslationRow> {
  final int resourceId;

  /// The record's id at Quran Foundation (`record_key`).
  final int recordId;
  final int surah;
  final int ayah;
  final String body;

  /// `foot_notes` as JSON, when there are any.
  final String? footnotesJson;
  const QuranTranslationRow({
    required this.resourceId,
    required this.recordId,
    required this.surah,
    required this.ayah,
    required this.body,
    this.footnotesJson,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['resource_id'] = Variable<int>(resourceId);
    map['record_id'] = Variable<int>(recordId);
    map['surah'] = Variable<int>(surah);
    map['ayah'] = Variable<int>(ayah);
    map['body'] = Variable<String>(body);
    if (!nullToAbsent || footnotesJson != null) {
      map['footnotes_json'] = Variable<String>(footnotesJson);
    }
    return map;
  }

  QuranTranslationsCompanion toCompanion(bool nullToAbsent) {
    return QuranTranslationsCompanion(
      resourceId: Value(resourceId),
      recordId: Value(recordId),
      surah: Value(surah),
      ayah: Value(ayah),
      body: Value(body),
      footnotesJson: footnotesJson == null && nullToAbsent
          ? const Value.absent()
          : Value(footnotesJson),
    );
  }

  factory QuranTranslationRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return QuranTranslationRow(
      resourceId: serializer.fromJson<int>(json['resourceId']),
      recordId: serializer.fromJson<int>(json['recordId']),
      surah: serializer.fromJson<int>(json['surah']),
      ayah: serializer.fromJson<int>(json['ayah']),
      body: serializer.fromJson<String>(json['body']),
      footnotesJson: serializer.fromJson<String?>(json['footnotesJson']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'resourceId': serializer.toJson<int>(resourceId),
      'recordId': serializer.toJson<int>(recordId),
      'surah': serializer.toJson<int>(surah),
      'ayah': serializer.toJson<int>(ayah),
      'body': serializer.toJson<String>(body),
      'footnotesJson': serializer.toJson<String?>(footnotesJson),
    };
  }

  QuranTranslationRow copyWith({
    int? resourceId,
    int? recordId,
    int? surah,
    int? ayah,
    String? body,
    Value<String?> footnotesJson = const Value.absent(),
  }) => QuranTranslationRow(
    resourceId: resourceId ?? this.resourceId,
    recordId: recordId ?? this.recordId,
    surah: surah ?? this.surah,
    ayah: ayah ?? this.ayah,
    body: body ?? this.body,
    footnotesJson: footnotesJson.present
        ? footnotesJson.value
        : this.footnotesJson,
  );
  QuranTranslationRow copyWithCompanion(QuranTranslationsCompanion data) {
    return QuranTranslationRow(
      resourceId: data.resourceId.present
          ? data.resourceId.value
          : this.resourceId,
      recordId: data.recordId.present ? data.recordId.value : this.recordId,
      surah: data.surah.present ? data.surah.value : this.surah,
      ayah: data.ayah.present ? data.ayah.value : this.ayah,
      body: data.body.present ? data.body.value : this.body,
      footnotesJson: data.footnotesJson.present
          ? data.footnotesJson.value
          : this.footnotesJson,
    );
  }

  @override
  String toString() {
    return (StringBuffer('QuranTranslationRow(')
          ..write('resourceId: $resourceId, ')
          ..write('recordId: $recordId, ')
          ..write('surah: $surah, ')
          ..write('ayah: $ayah, ')
          ..write('body: $body, ')
          ..write('footnotesJson: $footnotesJson')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(resourceId, recordId, surah, ayah, body, footnotesJson);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is QuranTranslationRow &&
          other.resourceId == this.resourceId &&
          other.recordId == this.recordId &&
          other.surah == this.surah &&
          other.ayah == this.ayah &&
          other.body == this.body &&
          other.footnotesJson == this.footnotesJson);
}

class QuranTranslationsCompanion extends UpdateCompanion<QuranTranslationRow> {
  final Value<int> resourceId;
  final Value<int> recordId;
  final Value<int> surah;
  final Value<int> ayah;
  final Value<String> body;
  final Value<String?> footnotesJson;
  final Value<int> rowid;
  const QuranTranslationsCompanion({
    this.resourceId = const Value.absent(),
    this.recordId = const Value.absent(),
    this.surah = const Value.absent(),
    this.ayah = const Value.absent(),
    this.body = const Value.absent(),
    this.footnotesJson = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  QuranTranslationsCompanion.insert({
    required int resourceId,
    required int recordId,
    required int surah,
    required int ayah,
    required String body,
    this.footnotesJson = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : resourceId = Value(resourceId),
       recordId = Value(recordId),
       surah = Value(surah),
       ayah = Value(ayah),
       body = Value(body);
  static Insertable<QuranTranslationRow> custom({
    Expression<int>? resourceId,
    Expression<int>? recordId,
    Expression<int>? surah,
    Expression<int>? ayah,
    Expression<String>? body,
    Expression<String>? footnotesJson,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (resourceId != null) 'resource_id': resourceId,
      if (recordId != null) 'record_id': recordId,
      if (surah != null) 'surah': surah,
      if (ayah != null) 'ayah': ayah,
      if (body != null) 'body': body,
      if (footnotesJson != null) 'footnotes_json': footnotesJson,
      if (rowid != null) 'rowid': rowid,
    });
  }

  QuranTranslationsCompanion copyWith({
    Value<int>? resourceId,
    Value<int>? recordId,
    Value<int>? surah,
    Value<int>? ayah,
    Value<String>? body,
    Value<String?>? footnotesJson,
    Value<int>? rowid,
  }) {
    return QuranTranslationsCompanion(
      resourceId: resourceId ?? this.resourceId,
      recordId: recordId ?? this.recordId,
      surah: surah ?? this.surah,
      ayah: ayah ?? this.ayah,
      body: body ?? this.body,
      footnotesJson: footnotesJson ?? this.footnotesJson,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (resourceId.present) {
      map['resource_id'] = Variable<int>(resourceId.value);
    }
    if (recordId.present) {
      map['record_id'] = Variable<int>(recordId.value);
    }
    if (surah.present) {
      map['surah'] = Variable<int>(surah.value);
    }
    if (ayah.present) {
      map['ayah'] = Variable<int>(ayah.value);
    }
    if (body.present) {
      map['body'] = Variable<String>(body.value);
    }
    if (footnotesJson.present) {
      map['footnotes_json'] = Variable<String>(footnotesJson.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('QuranTranslationsCompanion(')
          ..write('resourceId: $resourceId, ')
          ..write('recordId: $recordId, ')
          ..write('surah: $surah, ')
          ..write('ayah: $ayah, ')
          ..write('body: $body, ')
          ..write('footnotesJson: $footnotesJson, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TafsirEntriesTable extends TafsirEntries
    with TableInfo<$TafsirEntriesTable, TafsirEntryRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TafsirEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _resourceIdMeta = const VerificationMeta(
    'resourceId',
  );
  @override
  late final GeneratedColumn<int> resourceId = GeneratedColumn<int>(
    'resource_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _recordIdMeta = const VerificationMeta(
    'recordId',
  );
  @override
  late final GeneratedColumn<int> recordId = GeneratedColumn<int>(
    'record_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _surahMeta = const VerificationMeta('surah');
  @override
  late final GeneratedColumn<int> surah = GeneratedColumn<int>(
    'surah',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ayahFromMeta = const VerificationMeta(
    'ayahFrom',
  );
  @override
  late final GeneratedColumn<int> ayahFrom = GeneratedColumn<int>(
    'ayah_from',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ayahToMeta = const VerificationMeta('ayahTo');
  @override
  late final GeneratedColumn<int> ayahTo = GeneratedColumn<int>(
    'ayah_to',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bodyMeta = const VerificationMeta('body');
  @override
  late final GeneratedColumn<String> body = GeneratedColumn<String>(
    'body',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    resourceId,
    recordId,
    surah,
    ayahFrom,
    ayahTo,
    body,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'tafsir_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<TafsirEntryRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('resource_id')) {
      context.handle(
        _resourceIdMeta,
        resourceId.isAcceptableOrUnknown(data['resource_id']!, _resourceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_resourceIdMeta);
    }
    if (data.containsKey('record_id')) {
      context.handle(
        _recordIdMeta,
        recordId.isAcceptableOrUnknown(data['record_id']!, _recordIdMeta),
      );
    } else if (isInserting) {
      context.missing(_recordIdMeta);
    }
    if (data.containsKey('surah')) {
      context.handle(
        _surahMeta,
        surah.isAcceptableOrUnknown(data['surah']!, _surahMeta),
      );
    } else if (isInserting) {
      context.missing(_surahMeta);
    }
    if (data.containsKey('ayah_from')) {
      context.handle(
        _ayahFromMeta,
        ayahFrom.isAcceptableOrUnknown(data['ayah_from']!, _ayahFromMeta),
      );
    } else if (isInserting) {
      context.missing(_ayahFromMeta);
    }
    if (data.containsKey('ayah_to')) {
      context.handle(
        _ayahToMeta,
        ayahTo.isAcceptableOrUnknown(data['ayah_to']!, _ayahToMeta),
      );
    } else if (isInserting) {
      context.missing(_ayahToMeta);
    }
    if (data.containsKey('body')) {
      context.handle(
        _bodyMeta,
        body.isAcceptableOrUnknown(data['body']!, _bodyMeta),
      );
    } else if (isInserting) {
      context.missing(_bodyMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {resourceId, recordId};
  @override
  TafsirEntryRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TafsirEntryRow(
      resourceId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}resource_id'],
      )!,
      recordId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}record_id'],
      )!,
      surah: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}surah'],
      )!,
      ayahFrom: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}ayah_from'],
      )!,
      ayahTo: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}ayah_to'],
      )!,
      body: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}body'],
      )!,
    );
  }

  @override
  $TafsirEntriesTable createAlias(String alias) {
    return $TafsirEntriesTable(attachedDatabase, alias);
  }
}

class TafsirEntryRow extends DataClass implements Insertable<TafsirEntryRow> {
  final int resourceId;
  final int recordId;
  final int surah;
  final int ayahFrom;
  final int ayahTo;

  /// HTML, as published.
  final String body;
  const TafsirEntryRow({
    required this.resourceId,
    required this.recordId,
    required this.surah,
    required this.ayahFrom,
    required this.ayahTo,
    required this.body,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['resource_id'] = Variable<int>(resourceId);
    map['record_id'] = Variable<int>(recordId);
    map['surah'] = Variable<int>(surah);
    map['ayah_from'] = Variable<int>(ayahFrom);
    map['ayah_to'] = Variable<int>(ayahTo);
    map['body'] = Variable<String>(body);
    return map;
  }

  TafsirEntriesCompanion toCompanion(bool nullToAbsent) {
    return TafsirEntriesCompanion(
      resourceId: Value(resourceId),
      recordId: Value(recordId),
      surah: Value(surah),
      ayahFrom: Value(ayahFrom),
      ayahTo: Value(ayahTo),
      body: Value(body),
    );
  }

  factory TafsirEntryRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TafsirEntryRow(
      resourceId: serializer.fromJson<int>(json['resourceId']),
      recordId: serializer.fromJson<int>(json['recordId']),
      surah: serializer.fromJson<int>(json['surah']),
      ayahFrom: serializer.fromJson<int>(json['ayahFrom']),
      ayahTo: serializer.fromJson<int>(json['ayahTo']),
      body: serializer.fromJson<String>(json['body']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'resourceId': serializer.toJson<int>(resourceId),
      'recordId': serializer.toJson<int>(recordId),
      'surah': serializer.toJson<int>(surah),
      'ayahFrom': serializer.toJson<int>(ayahFrom),
      'ayahTo': serializer.toJson<int>(ayahTo),
      'body': serializer.toJson<String>(body),
    };
  }

  TafsirEntryRow copyWith({
    int? resourceId,
    int? recordId,
    int? surah,
    int? ayahFrom,
    int? ayahTo,
    String? body,
  }) => TafsirEntryRow(
    resourceId: resourceId ?? this.resourceId,
    recordId: recordId ?? this.recordId,
    surah: surah ?? this.surah,
    ayahFrom: ayahFrom ?? this.ayahFrom,
    ayahTo: ayahTo ?? this.ayahTo,
    body: body ?? this.body,
  );
  TafsirEntryRow copyWithCompanion(TafsirEntriesCompanion data) {
    return TafsirEntryRow(
      resourceId: data.resourceId.present
          ? data.resourceId.value
          : this.resourceId,
      recordId: data.recordId.present ? data.recordId.value : this.recordId,
      surah: data.surah.present ? data.surah.value : this.surah,
      ayahFrom: data.ayahFrom.present ? data.ayahFrom.value : this.ayahFrom,
      ayahTo: data.ayahTo.present ? data.ayahTo.value : this.ayahTo,
      body: data.body.present ? data.body.value : this.body,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TafsirEntryRow(')
          ..write('resourceId: $resourceId, ')
          ..write('recordId: $recordId, ')
          ..write('surah: $surah, ')
          ..write('ayahFrom: $ayahFrom, ')
          ..write('ayahTo: $ayahTo, ')
          ..write('body: $body')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(resourceId, recordId, surah, ayahFrom, ayahTo, body);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TafsirEntryRow &&
          other.resourceId == this.resourceId &&
          other.recordId == this.recordId &&
          other.surah == this.surah &&
          other.ayahFrom == this.ayahFrom &&
          other.ayahTo == this.ayahTo &&
          other.body == this.body);
}

class TafsirEntriesCompanion extends UpdateCompanion<TafsirEntryRow> {
  final Value<int> resourceId;
  final Value<int> recordId;
  final Value<int> surah;
  final Value<int> ayahFrom;
  final Value<int> ayahTo;
  final Value<String> body;
  final Value<int> rowid;
  const TafsirEntriesCompanion({
    this.resourceId = const Value.absent(),
    this.recordId = const Value.absent(),
    this.surah = const Value.absent(),
    this.ayahFrom = const Value.absent(),
    this.ayahTo = const Value.absent(),
    this.body = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TafsirEntriesCompanion.insert({
    required int resourceId,
    required int recordId,
    required int surah,
    required int ayahFrom,
    required int ayahTo,
    required String body,
    this.rowid = const Value.absent(),
  }) : resourceId = Value(resourceId),
       recordId = Value(recordId),
       surah = Value(surah),
       ayahFrom = Value(ayahFrom),
       ayahTo = Value(ayahTo),
       body = Value(body);
  static Insertable<TafsirEntryRow> custom({
    Expression<int>? resourceId,
    Expression<int>? recordId,
    Expression<int>? surah,
    Expression<int>? ayahFrom,
    Expression<int>? ayahTo,
    Expression<String>? body,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (resourceId != null) 'resource_id': resourceId,
      if (recordId != null) 'record_id': recordId,
      if (surah != null) 'surah': surah,
      if (ayahFrom != null) 'ayah_from': ayahFrom,
      if (ayahTo != null) 'ayah_to': ayahTo,
      if (body != null) 'body': body,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TafsirEntriesCompanion copyWith({
    Value<int>? resourceId,
    Value<int>? recordId,
    Value<int>? surah,
    Value<int>? ayahFrom,
    Value<int>? ayahTo,
    Value<String>? body,
    Value<int>? rowid,
  }) {
    return TafsirEntriesCompanion(
      resourceId: resourceId ?? this.resourceId,
      recordId: recordId ?? this.recordId,
      surah: surah ?? this.surah,
      ayahFrom: ayahFrom ?? this.ayahFrom,
      ayahTo: ayahTo ?? this.ayahTo,
      body: body ?? this.body,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (resourceId.present) {
      map['resource_id'] = Variable<int>(resourceId.value);
    }
    if (recordId.present) {
      map['record_id'] = Variable<int>(recordId.value);
    }
    if (surah.present) {
      map['surah'] = Variable<int>(surah.value);
    }
    if (ayahFrom.present) {
      map['ayah_from'] = Variable<int>(ayahFrom.value);
    }
    if (ayahTo.present) {
      map['ayah_to'] = Variable<int>(ayahTo.value);
    }
    if (body.present) {
      map['body'] = Variable<String>(body.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TafsirEntriesCompanion(')
          ..write('resourceId: $resourceId, ')
          ..write('recordId: $recordId, ')
          ..write('surah: $surah, ')
          ..write('ayahFrom: $ayahFrom, ')
          ..write('ayahTo: $ayahTo, ')
          ..write('body: $body, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $WordTranslationsTable extends WordTranslations
    with TableInfo<$WordTranslationsTable, WordTranslationRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $WordTranslationsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _resourceIdMeta = const VerificationMeta(
    'resourceId',
  );
  @override
  late final GeneratedColumn<int> resourceId = GeneratedColumn<int>(
    'resource_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _recordIdMeta = const VerificationMeta(
    'recordId',
  );
  @override
  late final GeneratedColumn<int> recordId = GeneratedColumn<int>(
    'record_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _wordIdMeta = const VerificationMeta('wordId');
  @override
  late final GeneratedColumn<int> wordId = GeneratedColumn<int>(
    'word_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bodyMeta = const VerificationMeta('body');
  @override
  late final GeneratedColumn<String> body = GeneratedColumn<String>(
    'body',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [resourceId, recordId, wordId, body];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'word_translations';
  @override
  VerificationContext validateIntegrity(
    Insertable<WordTranslationRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('resource_id')) {
      context.handle(
        _resourceIdMeta,
        resourceId.isAcceptableOrUnknown(data['resource_id']!, _resourceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_resourceIdMeta);
    }
    if (data.containsKey('record_id')) {
      context.handle(
        _recordIdMeta,
        recordId.isAcceptableOrUnknown(data['record_id']!, _recordIdMeta),
      );
    } else if (isInserting) {
      context.missing(_recordIdMeta);
    }
    if (data.containsKey('word_id')) {
      context.handle(
        _wordIdMeta,
        wordId.isAcceptableOrUnknown(data['word_id']!, _wordIdMeta),
      );
    } else if (isInserting) {
      context.missing(_wordIdMeta);
    }
    if (data.containsKey('body')) {
      context.handle(
        _bodyMeta,
        body.isAcceptableOrUnknown(data['body']!, _bodyMeta),
      );
    } else if (isInserting) {
      context.missing(_bodyMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {resourceId, recordId};
  @override
  WordTranslationRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WordTranslationRow(
      resourceId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}resource_id'],
      )!,
      recordId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}record_id'],
      )!,
      wordId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}word_id'],
      )!,
      body: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}body'],
      )!,
    );
  }

  @override
  $WordTranslationsTable createAlias(String alias) {
    return $WordTranslationsTable(attachedDatabase, alias);
  }
}

class WordTranslationRow extends DataClass
    implements Insertable<WordTranslationRow> {
  final int resourceId;
  final int recordId;
  final int wordId;
  final String body;
  const WordTranslationRow({
    required this.resourceId,
    required this.recordId,
    required this.wordId,
    required this.body,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['resource_id'] = Variable<int>(resourceId);
    map['record_id'] = Variable<int>(recordId);
    map['word_id'] = Variable<int>(wordId);
    map['body'] = Variable<String>(body);
    return map;
  }

  WordTranslationsCompanion toCompanion(bool nullToAbsent) {
    return WordTranslationsCompanion(
      resourceId: Value(resourceId),
      recordId: Value(recordId),
      wordId: Value(wordId),
      body: Value(body),
    );
  }

  factory WordTranslationRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return WordTranslationRow(
      resourceId: serializer.fromJson<int>(json['resourceId']),
      recordId: serializer.fromJson<int>(json['recordId']),
      wordId: serializer.fromJson<int>(json['wordId']),
      body: serializer.fromJson<String>(json['body']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'resourceId': serializer.toJson<int>(resourceId),
      'recordId': serializer.toJson<int>(recordId),
      'wordId': serializer.toJson<int>(wordId),
      'body': serializer.toJson<String>(body),
    };
  }

  WordTranslationRow copyWith({
    int? resourceId,
    int? recordId,
    int? wordId,
    String? body,
  }) => WordTranslationRow(
    resourceId: resourceId ?? this.resourceId,
    recordId: recordId ?? this.recordId,
    wordId: wordId ?? this.wordId,
    body: body ?? this.body,
  );
  WordTranslationRow copyWithCompanion(WordTranslationsCompanion data) {
    return WordTranslationRow(
      resourceId: data.resourceId.present
          ? data.resourceId.value
          : this.resourceId,
      recordId: data.recordId.present ? data.recordId.value : this.recordId,
      wordId: data.wordId.present ? data.wordId.value : this.wordId,
      body: data.body.present ? data.body.value : this.body,
    );
  }

  @override
  String toString() {
    return (StringBuffer('WordTranslationRow(')
          ..write('resourceId: $resourceId, ')
          ..write('recordId: $recordId, ')
          ..write('wordId: $wordId, ')
          ..write('body: $body')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(resourceId, recordId, wordId, body);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is WordTranslationRow &&
          other.resourceId == this.resourceId &&
          other.recordId == this.recordId &&
          other.wordId == this.wordId &&
          other.body == this.body);
}

class WordTranslationsCompanion extends UpdateCompanion<WordTranslationRow> {
  final Value<int> resourceId;
  final Value<int> recordId;
  final Value<int> wordId;
  final Value<String> body;
  final Value<int> rowid;
  const WordTranslationsCompanion({
    this.resourceId = const Value.absent(),
    this.recordId = const Value.absent(),
    this.wordId = const Value.absent(),
    this.body = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  WordTranslationsCompanion.insert({
    required int resourceId,
    required int recordId,
    required int wordId,
    required String body,
    this.rowid = const Value.absent(),
  }) : resourceId = Value(resourceId),
       recordId = Value(recordId),
       wordId = Value(wordId),
       body = Value(body);
  static Insertable<WordTranslationRow> custom({
    Expression<int>? resourceId,
    Expression<int>? recordId,
    Expression<int>? wordId,
    Expression<String>? body,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (resourceId != null) 'resource_id': resourceId,
      if (recordId != null) 'record_id': recordId,
      if (wordId != null) 'word_id': wordId,
      if (body != null) 'body': body,
      if (rowid != null) 'rowid': rowid,
    });
  }

  WordTranslationsCompanion copyWith({
    Value<int>? resourceId,
    Value<int>? recordId,
    Value<int>? wordId,
    Value<String>? body,
    Value<int>? rowid,
  }) {
    return WordTranslationsCompanion(
      resourceId: resourceId ?? this.resourceId,
      recordId: recordId ?? this.recordId,
      wordId: wordId ?? this.wordId,
      body: body ?? this.body,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (resourceId.present) {
      map['resource_id'] = Variable<int>(resourceId.value);
    }
    if (recordId.present) {
      map['record_id'] = Variable<int>(recordId.value);
    }
    if (wordId.present) {
      map['word_id'] = Variable<int>(wordId.value);
    }
    if (body.present) {
      map['body'] = Variable<String>(body.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WordTranslationsCompanion(')
          ..write('resourceId: $resourceId, ')
          ..write('recordId: $recordId, ')
          ..write('wordId: $wordId, ')
          ..write('body: $body, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $QuranWordsTable extends QuranWords
    with TableInfo<$QuranWordsTable, QuranWordRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $QuranWordsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _wordIdMeta = const VerificationMeta('wordId');
  @override
  late final GeneratedColumn<int> wordId = GeneratedColumn<int>(
    'word_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _surahMeta = const VerificationMeta('surah');
  @override
  late final GeneratedColumn<int> surah = GeneratedColumn<int>(
    'surah',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ayahMeta = const VerificationMeta('ayah');
  @override
  late final GeneratedColumn<int> ayah = GeneratedColumn<int>(
    'ayah',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [wordId, surah, ayah, position];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'quran_words';
  @override
  VerificationContext validateIntegrity(
    Insertable<QuranWordRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('word_id')) {
      context.handle(
        _wordIdMeta,
        wordId.isAcceptableOrUnknown(data['word_id']!, _wordIdMeta),
      );
    }
    if (data.containsKey('surah')) {
      context.handle(
        _surahMeta,
        surah.isAcceptableOrUnknown(data['surah']!, _surahMeta),
      );
    } else if (isInserting) {
      context.missing(_surahMeta);
    }
    if (data.containsKey('ayah')) {
      context.handle(
        _ayahMeta,
        ayah.isAcceptableOrUnknown(data['ayah']!, _ayahMeta),
      );
    } else if (isInserting) {
      context.missing(_ayahMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {wordId};
  @override
  QuranWordRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return QuranWordRow(
      wordId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}word_id'],
      )!,
      surah: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}surah'],
      )!,
      ayah: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}ayah'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
    );
  }

  @override
  $QuranWordsTable createAlias(String alias) {
    return $QuranWordsTable(attachedDatabase, alias);
  }
}

class QuranWordRow extends DataClass implements Insertable<QuranWordRow> {
  final int wordId;
  final int surah;
  final int ayah;
  final int position;
  const QuranWordRow({
    required this.wordId,
    required this.surah,
    required this.ayah,
    required this.position,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['word_id'] = Variable<int>(wordId);
    map['surah'] = Variable<int>(surah);
    map['ayah'] = Variable<int>(ayah);
    map['position'] = Variable<int>(position);
    return map;
  }

  QuranWordsCompanion toCompanion(bool nullToAbsent) {
    return QuranWordsCompanion(
      wordId: Value(wordId),
      surah: Value(surah),
      ayah: Value(ayah),
      position: Value(position),
    );
  }

  factory QuranWordRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return QuranWordRow(
      wordId: serializer.fromJson<int>(json['wordId']),
      surah: serializer.fromJson<int>(json['surah']),
      ayah: serializer.fromJson<int>(json['ayah']),
      position: serializer.fromJson<int>(json['position']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'wordId': serializer.toJson<int>(wordId),
      'surah': serializer.toJson<int>(surah),
      'ayah': serializer.toJson<int>(ayah),
      'position': serializer.toJson<int>(position),
    };
  }

  QuranWordRow copyWith({int? wordId, int? surah, int? ayah, int? position}) =>
      QuranWordRow(
        wordId: wordId ?? this.wordId,
        surah: surah ?? this.surah,
        ayah: ayah ?? this.ayah,
        position: position ?? this.position,
      );
  QuranWordRow copyWithCompanion(QuranWordsCompanion data) {
    return QuranWordRow(
      wordId: data.wordId.present ? data.wordId.value : this.wordId,
      surah: data.surah.present ? data.surah.value : this.surah,
      ayah: data.ayah.present ? data.ayah.value : this.ayah,
      position: data.position.present ? data.position.value : this.position,
    );
  }

  @override
  String toString() {
    return (StringBuffer('QuranWordRow(')
          ..write('wordId: $wordId, ')
          ..write('surah: $surah, ')
          ..write('ayah: $ayah, ')
          ..write('position: $position')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(wordId, surah, ayah, position);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is QuranWordRow &&
          other.wordId == this.wordId &&
          other.surah == this.surah &&
          other.ayah == this.ayah &&
          other.position == this.position);
}

class QuranWordsCompanion extends UpdateCompanion<QuranWordRow> {
  final Value<int> wordId;
  final Value<int> surah;
  final Value<int> ayah;
  final Value<int> position;
  const QuranWordsCompanion({
    this.wordId = const Value.absent(),
    this.surah = const Value.absent(),
    this.ayah = const Value.absent(),
    this.position = const Value.absent(),
  });
  QuranWordsCompanion.insert({
    this.wordId = const Value.absent(),
    required int surah,
    required int ayah,
    required int position,
  }) : surah = Value(surah),
       ayah = Value(ayah),
       position = Value(position);
  static Insertable<QuranWordRow> custom({
    Expression<int>? wordId,
    Expression<int>? surah,
    Expression<int>? ayah,
    Expression<int>? position,
  }) {
    return RawValuesInsertable({
      if (wordId != null) 'word_id': wordId,
      if (surah != null) 'surah': surah,
      if (ayah != null) 'ayah': ayah,
      if (position != null) 'position': position,
    });
  }

  QuranWordsCompanion copyWith({
    Value<int>? wordId,
    Value<int>? surah,
    Value<int>? ayah,
    Value<int>? position,
  }) {
    return QuranWordsCompanion(
      wordId: wordId ?? this.wordId,
      surah: surah ?? this.surah,
      ayah: ayah ?? this.ayah,
      position: position ?? this.position,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (wordId.present) {
      map['word_id'] = Variable<int>(wordId.value);
    }
    if (surah.present) {
      map['surah'] = Variable<int>(surah.value);
    }
    if (ayah.present) {
      map['ayah'] = Variable<int>(ayah.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('QuranWordsCompanion(')
          ..write('wordId: $wordId, ')
          ..write('surah: $surah, ')
          ..write('ayah: $ayah, ')
          ..write('position: $position')
          ..write(')'))
        .toString();
  }
}

class AyahSearch extends Table
    with
        TableInfo<AyahSearch, AyahSearchData>,
        VirtualTableInfo<AyahSearch, AyahSearchData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  AyahSearch(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _arabicMeta = const VerificationMeta('arabic');
  late final GeneratedColumn<String> arabic = GeneratedColumn<String>(
    'arabic',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: '',
  );
  static const VerificationMeta _translationMeta = const VerificationMeta(
    'translation',
  );
  late final GeneratedColumn<String> translation = GeneratedColumn<String>(
    'translation',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [arabic, translation];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'ayah_search';
  @override
  VerificationContext validateIntegrity(
    Insertable<AyahSearchData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('arabic')) {
      context.handle(
        _arabicMeta,
        arabic.isAcceptableOrUnknown(data['arabic']!, _arabicMeta),
      );
    } else if (isInserting) {
      context.missing(_arabicMeta);
    }
    if (data.containsKey('translation')) {
      context.handle(
        _translationMeta,
        translation.isAcceptableOrUnknown(
          data['translation']!,
          _translationMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_translationMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => const {};
  @override
  AyahSearchData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AyahSearchData(
      arabic: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}arabic'],
      )!,
      translation: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}translation'],
      )!,
    );
  }

  @override
  AyahSearch createAlias(String alias) {
    return AyahSearch(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
  @override
  String get moduleAndArgs =>
      'fts5(arabic, translation, tokenize = \'unicode61 remove_diacritics 2\', prefix = \'2 3\')';
}

class AyahSearchData extends DataClass implements Insertable<AyahSearchData> {
  final String arabic;
  final String translation;
  const AyahSearchData({required this.arabic, required this.translation});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['arabic'] = Variable<String>(arabic);
    map['translation'] = Variable<String>(translation);
    return map;
  }

  AyahSearchCompanion toCompanion(bool nullToAbsent) {
    return AyahSearchCompanion(
      arabic: Value(arabic),
      translation: Value(translation),
    );
  }

  factory AyahSearchData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AyahSearchData(
      arabic: serializer.fromJson<String>(json['arabic']),
      translation: serializer.fromJson<String>(json['translation']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'arabic': serializer.toJson<String>(arabic),
      'translation': serializer.toJson<String>(translation),
    };
  }

  AyahSearchData copyWith({String? arabic, String? translation}) =>
      AyahSearchData(
        arabic: arabic ?? this.arabic,
        translation: translation ?? this.translation,
      );
  AyahSearchData copyWithCompanion(AyahSearchCompanion data) {
    return AyahSearchData(
      arabic: data.arabic.present ? data.arabic.value : this.arabic,
      translation: data.translation.present
          ? data.translation.value
          : this.translation,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AyahSearchData(')
          ..write('arabic: $arabic, ')
          ..write('translation: $translation')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(arabic, translation);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AyahSearchData &&
          other.arabic == this.arabic &&
          other.translation == this.translation);
}

class AyahSearchCompanion extends UpdateCompanion<AyahSearchData> {
  final Value<String> arabic;
  final Value<String> translation;
  final Value<int> rowid;
  const AyahSearchCompanion({
    this.arabic = const Value.absent(),
    this.translation = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AyahSearchCompanion.insert({
    required String arabic,
    required String translation,
    this.rowid = const Value.absent(),
  }) : arabic = Value(arabic),
       translation = Value(translation);
  static Insertable<AyahSearchData> custom({
    Expression<String>? arabic,
    Expression<String>? translation,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (arabic != null) 'arabic': arabic,
      if (translation != null) 'translation': translation,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AyahSearchCompanion copyWith({
    Value<String>? arabic,
    Value<String>? translation,
    Value<int>? rowid,
  }) {
    return AyahSearchCompanion(
      arabic: arabic ?? this.arabic,
      translation: translation ?? this.translation,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (arabic.present) {
      map['arabic'] = Variable<String>(arabic.value);
    }
    if (translation.present) {
      map['translation'] = Variable<String>(translation.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AyahSearchCompanion(')
          ..write('arabic: $arabic, ')
          ..write('translation: $translation, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AyahsTable extends Ayahs with TableInfo<$AyahsTable, AyahRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AyahsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _surahNumberMeta = const VerificationMeta(
    'surahNumber',
  );
  @override
  late final GeneratedColumn<int> surahNumber = GeneratedColumn<int>(
    'surah_number',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ayahNumberMeta = const VerificationMeta(
    'ayahNumber',
  );
  @override
  late final GeneratedColumn<int> ayahNumber = GeneratedColumn<int>(
    'ayah_number',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _arabicTextMeta = const VerificationMeta(
    'arabicText',
  );
  @override
  late final GeneratedColumn<String> arabicText = GeneratedColumn<String>(
    'arabic_text',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _translationMeta = const VerificationMeta(
    'translation',
  );
  @override
  late final GeneratedColumn<String> translation = GeneratedColumn<String>(
    'translation',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    surahNumber,
    ayahNumber,
    arabicText,
    translation,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'ayahs';
  @override
  VerificationContext validateIntegrity(
    Insertable<AyahRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('surah_number')) {
      context.handle(
        _surahNumberMeta,
        surahNumber.isAcceptableOrUnknown(
          data['surah_number']!,
          _surahNumberMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_surahNumberMeta);
    }
    if (data.containsKey('ayah_number')) {
      context.handle(
        _ayahNumberMeta,
        ayahNumber.isAcceptableOrUnknown(data['ayah_number']!, _ayahNumberMeta),
      );
    } else if (isInserting) {
      context.missing(_ayahNumberMeta);
    }
    if (data.containsKey('arabic_text')) {
      context.handle(
        _arabicTextMeta,
        arabicText.isAcceptableOrUnknown(data['arabic_text']!, _arabicTextMeta),
      );
    } else if (isInserting) {
      context.missing(_arabicTextMeta);
    }
    if (data.containsKey('translation')) {
      context.handle(
        _translationMeta,
        translation.isAcceptableOrUnknown(
          data['translation']!,
          _translationMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {surahNumber, ayahNumber};
  @override
  AyahRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AyahRow(
      surahNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}surah_number'],
      )!,
      ayahNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}ayah_number'],
      )!,
      arabicText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}arabic_text'],
      )!,
      translation: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}translation'],
      ),
    );
  }

  @override
  $AyahsTable createAlias(String alias) {
    return $AyahsTable(attachedDatabase, alias);
  }
}

class AyahRow extends DataClass implements Insertable<AyahRow> {
  final int surahNumber;
  final int ayahNumber;
  final String arabicText;
  final String? translation;
  const AyahRow({
    required this.surahNumber,
    required this.ayahNumber,
    required this.arabicText,
    this.translation,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['surah_number'] = Variable<int>(surahNumber);
    map['ayah_number'] = Variable<int>(ayahNumber);
    map['arabic_text'] = Variable<String>(arabicText);
    if (!nullToAbsent || translation != null) {
      map['translation'] = Variable<String>(translation);
    }
    return map;
  }

  AyahsCompanion toCompanion(bool nullToAbsent) {
    return AyahsCompanion(
      surahNumber: Value(surahNumber),
      ayahNumber: Value(ayahNumber),
      arabicText: Value(arabicText),
      translation: translation == null && nullToAbsent
          ? const Value.absent()
          : Value(translation),
    );
  }

  factory AyahRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AyahRow(
      surahNumber: serializer.fromJson<int>(json['surahNumber']),
      ayahNumber: serializer.fromJson<int>(json['ayahNumber']),
      arabicText: serializer.fromJson<String>(json['arabicText']),
      translation: serializer.fromJson<String?>(json['translation']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'surahNumber': serializer.toJson<int>(surahNumber),
      'ayahNumber': serializer.toJson<int>(ayahNumber),
      'arabicText': serializer.toJson<String>(arabicText),
      'translation': serializer.toJson<String?>(translation),
    };
  }

  AyahRow copyWith({
    int? surahNumber,
    int? ayahNumber,
    String? arabicText,
    Value<String?> translation = const Value.absent(),
  }) => AyahRow(
    surahNumber: surahNumber ?? this.surahNumber,
    ayahNumber: ayahNumber ?? this.ayahNumber,
    arabicText: arabicText ?? this.arabicText,
    translation: translation.present ? translation.value : this.translation,
  );
  AyahRow copyWithCompanion(AyahsCompanion data) {
    return AyahRow(
      surahNumber: data.surahNumber.present
          ? data.surahNumber.value
          : this.surahNumber,
      ayahNumber: data.ayahNumber.present
          ? data.ayahNumber.value
          : this.ayahNumber,
      arabicText: data.arabicText.present
          ? data.arabicText.value
          : this.arabicText,
      translation: data.translation.present
          ? data.translation.value
          : this.translation,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AyahRow(')
          ..write('surahNumber: $surahNumber, ')
          ..write('ayahNumber: $ayahNumber, ')
          ..write('arabicText: $arabicText, ')
          ..write('translation: $translation')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(surahNumber, ayahNumber, arabicText, translation);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AyahRow &&
          other.surahNumber == this.surahNumber &&
          other.ayahNumber == this.ayahNumber &&
          other.arabicText == this.arabicText &&
          other.translation == this.translation);
}

class AyahsCompanion extends UpdateCompanion<AyahRow> {
  final Value<int> surahNumber;
  final Value<int> ayahNumber;
  final Value<String> arabicText;
  final Value<String?> translation;
  final Value<int> rowid;
  const AyahsCompanion({
    this.surahNumber = const Value.absent(),
    this.ayahNumber = const Value.absent(),
    this.arabicText = const Value.absent(),
    this.translation = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AyahsCompanion.insert({
    required int surahNumber,
    required int ayahNumber,
    required String arabicText,
    this.translation = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : surahNumber = Value(surahNumber),
       ayahNumber = Value(ayahNumber),
       arabicText = Value(arabicText);
  static Insertable<AyahRow> custom({
    Expression<int>? surahNumber,
    Expression<int>? ayahNumber,
    Expression<String>? arabicText,
    Expression<String>? translation,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (surahNumber != null) 'surah_number': surahNumber,
      if (ayahNumber != null) 'ayah_number': ayahNumber,
      if (arabicText != null) 'arabic_text': arabicText,
      if (translation != null) 'translation': translation,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AyahsCompanion copyWith({
    Value<int>? surahNumber,
    Value<int>? ayahNumber,
    Value<String>? arabicText,
    Value<String?>? translation,
    Value<int>? rowid,
  }) {
    return AyahsCompanion(
      surahNumber: surahNumber ?? this.surahNumber,
      ayahNumber: ayahNumber ?? this.ayahNumber,
      arabicText: arabicText ?? this.arabicText,
      translation: translation ?? this.translation,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (surahNumber.present) {
      map['surah_number'] = Variable<int>(surahNumber.value);
    }
    if (ayahNumber.present) {
      map['ayah_number'] = Variable<int>(ayahNumber.value);
    }
    if (arabicText.present) {
      map['arabic_text'] = Variable<String>(arabicText.value);
    }
    if (translation.present) {
      map['translation'] = Variable<String>(translation.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AyahsCompanion(')
          ..write('surahNumber: $surahNumber, ')
          ..write('ayahNumber: $ayahNumber, ')
          ..write('arabicText: $arabicText, ')
          ..write('translation: $translation, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SurahsTable extends Surahs with TableInfo<$SurahsTable, SurahRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SurahsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _numberMeta = const VerificationMeta('number');
  @override
  late final GeneratedColumn<int> number = GeneratedColumn<int>(
    'number',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _englishNameMeta = const VerificationMeta(
    'englishName',
  );
  @override
  late final GeneratedColumn<String> englishName = GeneratedColumn<String>(
    'english_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _englishNameTranslationMeta =
      const VerificationMeta('englishNameTranslation');
  @override
  late final GeneratedColumn<String> englishNameTranslation =
      GeneratedColumn<String>(
        'english_name_translation',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _numberOfAyahsMeta = const VerificationMeta(
    'numberOfAyahs',
  );
  @override
  late final GeneratedColumn<int> numberOfAyahs = GeneratedColumn<int>(
    'number_of_ayahs',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _revelationTypeMeta = const VerificationMeta(
    'revelationType',
  );
  @override
  late final GeneratedColumn<String> revelationType = GeneratedColumn<String>(
    'revelation_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    number,
    name,
    englishName,
    englishNameTranslation,
    numberOfAyahs,
    revelationType,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'surahs';
  @override
  VerificationContext validateIntegrity(
    Insertable<SurahRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('number')) {
      context.handle(
        _numberMeta,
        number.isAcceptableOrUnknown(data['number']!, _numberMeta),
      );
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('english_name')) {
      context.handle(
        _englishNameMeta,
        englishName.isAcceptableOrUnknown(
          data['english_name']!,
          _englishNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_englishNameMeta);
    }
    if (data.containsKey('english_name_translation')) {
      context.handle(
        _englishNameTranslationMeta,
        englishNameTranslation.isAcceptableOrUnknown(
          data['english_name_translation']!,
          _englishNameTranslationMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_englishNameTranslationMeta);
    }
    if (data.containsKey('number_of_ayahs')) {
      context.handle(
        _numberOfAyahsMeta,
        numberOfAyahs.isAcceptableOrUnknown(
          data['number_of_ayahs']!,
          _numberOfAyahsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_numberOfAyahsMeta);
    }
    if (data.containsKey('revelation_type')) {
      context.handle(
        _revelationTypeMeta,
        revelationType.isAcceptableOrUnknown(
          data['revelation_type']!,
          _revelationTypeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_revelationTypeMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {number};
  @override
  SurahRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SurahRow(
      number: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}number'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      englishName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}english_name'],
      )!,
      englishNameTranslation: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}english_name_translation'],
      )!,
      numberOfAyahs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}number_of_ayahs'],
      )!,
      revelationType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}revelation_type'],
      )!,
    );
  }

  @override
  $SurahsTable createAlias(String alias) {
    return $SurahsTable(attachedDatabase, alias);
  }
}

class SurahRow extends DataClass implements Insertable<SurahRow> {
  final int number;
  final String name;
  final String englishName;
  final String englishNameTranslation;
  final int numberOfAyahs;
  final String revelationType;
  const SurahRow({
    required this.number,
    required this.name,
    required this.englishName,
    required this.englishNameTranslation,
    required this.numberOfAyahs,
    required this.revelationType,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['number'] = Variable<int>(number);
    map['name'] = Variable<String>(name);
    map['english_name'] = Variable<String>(englishName);
    map['english_name_translation'] = Variable<String>(englishNameTranslation);
    map['number_of_ayahs'] = Variable<int>(numberOfAyahs);
    map['revelation_type'] = Variable<String>(revelationType);
    return map;
  }

  SurahsCompanion toCompanion(bool nullToAbsent) {
    return SurahsCompanion(
      number: Value(number),
      name: Value(name),
      englishName: Value(englishName),
      englishNameTranslation: Value(englishNameTranslation),
      numberOfAyahs: Value(numberOfAyahs),
      revelationType: Value(revelationType),
    );
  }

  factory SurahRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SurahRow(
      number: serializer.fromJson<int>(json['number']),
      name: serializer.fromJson<String>(json['name']),
      englishName: serializer.fromJson<String>(json['englishName']),
      englishNameTranslation: serializer.fromJson<String>(
        json['englishNameTranslation'],
      ),
      numberOfAyahs: serializer.fromJson<int>(json['numberOfAyahs']),
      revelationType: serializer.fromJson<String>(json['revelationType']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'number': serializer.toJson<int>(number),
      'name': serializer.toJson<String>(name),
      'englishName': serializer.toJson<String>(englishName),
      'englishNameTranslation': serializer.toJson<String>(
        englishNameTranslation,
      ),
      'numberOfAyahs': serializer.toJson<int>(numberOfAyahs),
      'revelationType': serializer.toJson<String>(revelationType),
    };
  }

  SurahRow copyWith({
    int? number,
    String? name,
    String? englishName,
    String? englishNameTranslation,
    int? numberOfAyahs,
    String? revelationType,
  }) => SurahRow(
    number: number ?? this.number,
    name: name ?? this.name,
    englishName: englishName ?? this.englishName,
    englishNameTranslation:
        englishNameTranslation ?? this.englishNameTranslation,
    numberOfAyahs: numberOfAyahs ?? this.numberOfAyahs,
    revelationType: revelationType ?? this.revelationType,
  );
  SurahRow copyWithCompanion(SurahsCompanion data) {
    return SurahRow(
      number: data.number.present ? data.number.value : this.number,
      name: data.name.present ? data.name.value : this.name,
      englishName: data.englishName.present
          ? data.englishName.value
          : this.englishName,
      englishNameTranslation: data.englishNameTranslation.present
          ? data.englishNameTranslation.value
          : this.englishNameTranslation,
      numberOfAyahs: data.numberOfAyahs.present
          ? data.numberOfAyahs.value
          : this.numberOfAyahs,
      revelationType: data.revelationType.present
          ? data.revelationType.value
          : this.revelationType,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SurahRow(')
          ..write('number: $number, ')
          ..write('name: $name, ')
          ..write('englishName: $englishName, ')
          ..write('englishNameTranslation: $englishNameTranslation, ')
          ..write('numberOfAyahs: $numberOfAyahs, ')
          ..write('revelationType: $revelationType')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    number,
    name,
    englishName,
    englishNameTranslation,
    numberOfAyahs,
    revelationType,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SurahRow &&
          other.number == this.number &&
          other.name == this.name &&
          other.englishName == this.englishName &&
          other.englishNameTranslation == this.englishNameTranslation &&
          other.numberOfAyahs == this.numberOfAyahs &&
          other.revelationType == this.revelationType);
}

class SurahsCompanion extends UpdateCompanion<SurahRow> {
  final Value<int> number;
  final Value<String> name;
  final Value<String> englishName;
  final Value<String> englishNameTranslation;
  final Value<int> numberOfAyahs;
  final Value<String> revelationType;
  const SurahsCompanion({
    this.number = const Value.absent(),
    this.name = const Value.absent(),
    this.englishName = const Value.absent(),
    this.englishNameTranslation = const Value.absent(),
    this.numberOfAyahs = const Value.absent(),
    this.revelationType = const Value.absent(),
  });
  SurahsCompanion.insert({
    this.number = const Value.absent(),
    required String name,
    required String englishName,
    required String englishNameTranslation,
    required int numberOfAyahs,
    required String revelationType,
  }) : name = Value(name),
       englishName = Value(englishName),
       englishNameTranslation = Value(englishNameTranslation),
       numberOfAyahs = Value(numberOfAyahs),
       revelationType = Value(revelationType);
  static Insertable<SurahRow> custom({
    Expression<int>? number,
    Expression<String>? name,
    Expression<String>? englishName,
    Expression<String>? englishNameTranslation,
    Expression<int>? numberOfAyahs,
    Expression<String>? revelationType,
  }) {
    return RawValuesInsertable({
      if (number != null) 'number': number,
      if (name != null) 'name': name,
      if (englishName != null) 'english_name': englishName,
      if (englishNameTranslation != null)
        'english_name_translation': englishNameTranslation,
      if (numberOfAyahs != null) 'number_of_ayahs': numberOfAyahs,
      if (revelationType != null) 'revelation_type': revelationType,
    });
  }

  SurahsCompanion copyWith({
    Value<int>? number,
    Value<String>? name,
    Value<String>? englishName,
    Value<String>? englishNameTranslation,
    Value<int>? numberOfAyahs,
    Value<String>? revelationType,
  }) {
    return SurahsCompanion(
      number: number ?? this.number,
      name: name ?? this.name,
      englishName: englishName ?? this.englishName,
      englishNameTranslation:
          englishNameTranslation ?? this.englishNameTranslation,
      numberOfAyahs: numberOfAyahs ?? this.numberOfAyahs,
      revelationType: revelationType ?? this.revelationType,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (number.present) {
      map['number'] = Variable<int>(number.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (englishName.present) {
      map['english_name'] = Variable<String>(englishName.value);
    }
    if (englishNameTranslation.present) {
      map['english_name_translation'] = Variable<String>(
        englishNameTranslation.value,
      );
    }
    if (numberOfAyahs.present) {
      map['number_of_ayahs'] = Variable<int>(numberOfAyahs.value);
    }
    if (revelationType.present) {
      map['revelation_type'] = Variable<String>(revelationType.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SurahsCompanion(')
          ..write('number: $number, ')
          ..write('name: $name, ')
          ..write('englishName: $englishName, ')
          ..write('englishNameTranslation: $englishNameTranslation, ')
          ..write('numberOfAyahs: $numberOfAyahs, ')
          ..write('revelationType: $revelationType')
          ..write(')'))
        .toString();
  }
}

class $BookmarksTable extends Bookmarks
    with TableInfo<$BookmarksTable, BookmarkRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BookmarksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> updatedAt =
      GeneratedColumn<int>(
        'updated_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($BookmarksTable.$converterupdatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> deletedAt =
      GeneratedColumn<int>(
        'deleted_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($BookmarksTable.$converterdeletedAtn);
  static const VerificationMeta _deviceIdMeta = const VerificationMeta(
    'deviceId',
  );
  @override
  late final GeneratedColumn<String> deviceId = GeneratedColumn<String>(
    'device_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _surahNumberMeta = const VerificationMeta(
    'surahNumber',
  );
  @override
  late final GeneratedColumn<int> surahNumber = GeneratedColumn<int>(
    'surah_number',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ayahNumberMeta = const VerificationMeta(
    'ayahNumber',
  );
  @override
  late final GeneratedColumn<int> ayahNumber = GeneratedColumn<int>(
    'ayah_number',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    updatedAt,
    deletedAt,
    deviceId,
    userId,
    surahNumber,
    ayahNumber,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'bookmarks';
  @override
  VerificationContext validateIntegrity(
    Insertable<BookmarkRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('device_id')) {
      context.handle(
        _deviceIdMeta,
        deviceId.isAcceptableOrUnknown(data['device_id']!, _deviceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_deviceIdMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    }
    if (data.containsKey('surah_number')) {
      context.handle(
        _surahNumberMeta,
        surahNumber.isAcceptableOrUnknown(
          data['surah_number']!,
          _surahNumberMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_surahNumberMeta);
    }
    if (data.containsKey('ayah_number')) {
      context.handle(
        _ayahNumberMeta,
        ayahNumber.isAcceptableOrUnknown(data['ayah_number']!, _ayahNumberMeta),
      );
    } else if (isInserting) {
      context.missing(_ayahNumberMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {surahNumber, ayahNumber},
  ];
  @override
  BookmarkRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BookmarkRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      updatedAt: $BookmarksTable.$converterupdatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}updated_at'],
        )!,
      ),
      deletedAt: $BookmarksTable.$converterdeletedAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}deleted_at'],
        ),
      ),
      deviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device_id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      ),
      surahNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}surah_number'],
      )!,
      ayahNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}ayah_number'],
      )!,
    );
  }

  @override
  $BookmarksTable createAlias(String alias) {
    return $BookmarksTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $converterupdatedAt =
      const UtcDateTimeConverter();
  static TypeConverter<DateTime, int> $converterdeletedAt =
      const UtcDateTimeConverter();
  static TypeConverter<DateTime?, int?> $converterdeletedAtn =
      NullAwareTypeConverter.wrap($converterdeletedAt);
}

class BookmarkRow extends DataClass implements Insertable<BookmarkRow> {
  /// UUID generated on the device.
  final String id;

  /// Set on every write (UTC).
  final DateTime updatedAt;

  /// Null while the row is live; the deletion time once soft-deleted.
  final DateTime? deletedAt;

  /// Installation that last wrote the row.
  final String deviceId;

  /// Null while the app runs as the local user.
  final String? userId;
  final int surahNumber;
  final int ayahNumber;
  const BookmarkRow({
    required this.id,
    required this.updatedAt,
    this.deletedAt,
    required this.deviceId,
    this.userId,
    required this.surahNumber,
    required this.ayahNumber,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    {
      map['updated_at'] = Variable<int>(
        $BookmarksTable.$converterupdatedAt.toSql(updatedAt),
      );
    }
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(
        $BookmarksTable.$converterdeletedAtn.toSql(deletedAt),
      );
    }
    map['device_id'] = Variable<String>(deviceId);
    if (!nullToAbsent || userId != null) {
      map['user_id'] = Variable<String>(userId);
    }
    map['surah_number'] = Variable<int>(surahNumber);
    map['ayah_number'] = Variable<int>(ayahNumber);
    return map;
  }

  BookmarksCompanion toCompanion(bool nullToAbsent) {
    return BookmarksCompanion(
      id: Value(id),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      deviceId: Value(deviceId),
      userId: userId == null && nullToAbsent
          ? const Value.absent()
          : Value(userId),
      surahNumber: Value(surahNumber),
      ayahNumber: Value(ayahNumber),
    );
  }

  factory BookmarkRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BookmarkRow(
      id: serializer.fromJson<String>(json['id']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      deviceId: serializer.fromJson<String>(json['deviceId']),
      userId: serializer.fromJson<String?>(json['userId']),
      surahNumber: serializer.fromJson<int>(json['surahNumber']),
      ayahNumber: serializer.fromJson<int>(json['ayahNumber']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'deviceId': serializer.toJson<String>(deviceId),
      'userId': serializer.toJson<String?>(userId),
      'surahNumber': serializer.toJson<int>(surahNumber),
      'ayahNumber': serializer.toJson<int>(ayahNumber),
    };
  }

  BookmarkRow copyWith({
    String? id,
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
    String? deviceId,
    Value<String?> userId = const Value.absent(),
    int? surahNumber,
    int? ayahNumber,
  }) => BookmarkRow(
    id: id ?? this.id,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    deviceId: deviceId ?? this.deviceId,
    userId: userId.present ? userId.value : this.userId,
    surahNumber: surahNumber ?? this.surahNumber,
    ayahNumber: ayahNumber ?? this.ayahNumber,
  );
  BookmarkRow copyWithCompanion(BookmarksCompanion data) {
    return BookmarkRow(
      id: data.id.present ? data.id.value : this.id,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      deviceId: data.deviceId.present ? data.deviceId.value : this.deviceId,
      userId: data.userId.present ? data.userId.value : this.userId,
      surahNumber: data.surahNumber.present
          ? data.surahNumber.value
          : this.surahNumber,
      ayahNumber: data.ayahNumber.present
          ? data.ayahNumber.value
          : this.ayahNumber,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BookmarkRow(')
          ..write('id: $id, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('deviceId: $deviceId, ')
          ..write('userId: $userId, ')
          ..write('surahNumber: $surahNumber, ')
          ..write('ayahNumber: $ayahNumber')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    updatedAt,
    deletedAt,
    deviceId,
    userId,
    surahNumber,
    ayahNumber,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BookmarkRow &&
          other.id == this.id &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.deviceId == this.deviceId &&
          other.userId == this.userId &&
          other.surahNumber == this.surahNumber &&
          other.ayahNumber == this.ayahNumber);
}

class BookmarksCompanion extends UpdateCompanion<BookmarkRow> {
  final Value<String> id;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<String> deviceId;
  final Value<String?> userId;
  final Value<int> surahNumber;
  final Value<int> ayahNumber;
  final Value<int> rowid;
  const BookmarksCompanion({
    this.id = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.deviceId = const Value.absent(),
    this.userId = const Value.absent(),
    this.surahNumber = const Value.absent(),
    this.ayahNumber = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BookmarksCompanion.insert({
    required String id,
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    required String deviceId,
    this.userId = const Value.absent(),
    required int surahNumber,
    required int ayahNumber,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       updatedAt = Value(updatedAt),
       deviceId = Value(deviceId),
       surahNumber = Value(surahNumber),
       ayahNumber = Value(ayahNumber);
  static Insertable<BookmarkRow> custom({
    Expression<String>? id,
    Expression<int>? updatedAt,
    Expression<int>? deletedAt,
    Expression<String>? deviceId,
    Expression<String>? userId,
    Expression<int>? surahNumber,
    Expression<int>? ayahNumber,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (deviceId != null) 'device_id': deviceId,
      if (userId != null) 'user_id': userId,
      if (surahNumber != null) 'surah_number': surahNumber,
      if (ayahNumber != null) 'ayah_number': ayahNumber,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BookmarksCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<String>? deviceId,
    Value<String?>? userId,
    Value<int>? surahNumber,
    Value<int>? ayahNumber,
    Value<int>? rowid,
  }) {
    return BookmarksCompanion(
      id: id ?? this.id,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      deviceId: deviceId ?? this.deviceId,
      userId: userId ?? this.userId,
      surahNumber: surahNumber ?? this.surahNumber,
      ayahNumber: ayahNumber ?? this.ayahNumber,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(
        $BookmarksTable.$converterupdatedAt.toSql(updatedAt.value),
      );
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(
        $BookmarksTable.$converterdeletedAtn.toSql(deletedAt.value),
      );
    }
    if (deviceId.present) {
      map['device_id'] = Variable<String>(deviceId.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (surahNumber.present) {
      map['surah_number'] = Variable<int>(surahNumber.value);
    }
    if (ayahNumber.present) {
      map['ayah_number'] = Variable<int>(ayahNumber.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BookmarksCompanion(')
          ..write('id: $id, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('deviceId: $deviceId, ')
          ..write('userId: $userId, ')
          ..write('surahNumber: $surahNumber, ')
          ..write('ayahNumber: $ayahNumber, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SettingsTable extends Settings
    with TableInfo<$SettingsTable, SettingRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> updatedAt =
      GeneratedColumn<int>(
        'updated_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($SettingsTable.$converterupdatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> deletedAt =
      GeneratedColumn<int>(
        'deleted_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($SettingsTable.$converterdeletedAtn);
  static const VerificationMeta _deviceIdMeta = const VerificationMeta(
    'deviceId',
  );
  @override
  late final GeneratedColumn<String> deviceId = GeneratedColumn<String>(
    'device_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    updatedAt,
    deletedAt,
    deviceId,
    userId,
    key,
    value,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<SettingRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('device_id')) {
      context.handle(
        _deviceIdMeta,
        deviceId.isAcceptableOrUnknown(data['device_id']!, _deviceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_deviceIdMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    }
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {key},
  ];
  @override
  SettingRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SettingRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      updatedAt: $SettingsTable.$converterupdatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}updated_at'],
        )!,
      ),
      deletedAt: $SettingsTable.$converterdeletedAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}deleted_at'],
        ),
      ),
      deviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device_id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      ),
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
    );
  }

  @override
  $SettingsTable createAlias(String alias) {
    return $SettingsTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $converterupdatedAt =
      const UtcDateTimeConverter();
  static TypeConverter<DateTime, int> $converterdeletedAt =
      const UtcDateTimeConverter();
  static TypeConverter<DateTime?, int?> $converterdeletedAtn =
      NullAwareTypeConverter.wrap($converterdeletedAt);
}

class SettingRow extends DataClass implements Insertable<SettingRow> {
  /// UUID generated on the device.
  final String id;

  /// Set on every write (UTC).
  final DateTime updatedAt;

  /// Null while the row is live; the deletion time once soft-deleted.
  final DateTime? deletedAt;

  /// Installation that last wrote the row.
  final String deviceId;

  /// Null while the app runs as the local user.
  final String? userId;
  final String key;
  final String value;
  const SettingRow({
    required this.id,
    required this.updatedAt,
    this.deletedAt,
    required this.deviceId,
    this.userId,
    required this.key,
    required this.value,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    {
      map['updated_at'] = Variable<int>(
        $SettingsTable.$converterupdatedAt.toSql(updatedAt),
      );
    }
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(
        $SettingsTable.$converterdeletedAtn.toSql(deletedAt),
      );
    }
    map['device_id'] = Variable<String>(deviceId);
    if (!nullToAbsent || userId != null) {
      map['user_id'] = Variable<String>(userId);
    }
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  SettingsCompanion toCompanion(bool nullToAbsent) {
    return SettingsCompanion(
      id: Value(id),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      deviceId: Value(deviceId),
      userId: userId == null && nullToAbsent
          ? const Value.absent()
          : Value(userId),
      key: Value(key),
      value: Value(value),
    );
  }

  factory SettingRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SettingRow(
      id: serializer.fromJson<String>(json['id']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      deviceId: serializer.fromJson<String>(json['deviceId']),
      userId: serializer.fromJson<String?>(json['userId']),
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'deviceId': serializer.toJson<String>(deviceId),
      'userId': serializer.toJson<String?>(userId),
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
    };
  }

  SettingRow copyWith({
    String? id,
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
    String? deviceId,
    Value<String?> userId = const Value.absent(),
    String? key,
    String? value,
  }) => SettingRow(
    id: id ?? this.id,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    deviceId: deviceId ?? this.deviceId,
    userId: userId.present ? userId.value : this.userId,
    key: key ?? this.key,
    value: value ?? this.value,
  );
  SettingRow copyWithCompanion(SettingsCompanion data) {
    return SettingRow(
      id: data.id.present ? data.id.value : this.id,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      deviceId: data.deviceId.present ? data.deviceId.value : this.deviceId,
      userId: data.userId.present ? data.userId.value : this.userId,
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SettingRow(')
          ..write('id: $id, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('deviceId: $deviceId, ')
          ..write('userId: $userId, ')
          ..write('key: $key, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, updatedAt, deletedAt, deviceId, userId, key, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SettingRow &&
          other.id == this.id &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.deviceId == this.deviceId &&
          other.userId == this.userId &&
          other.key == this.key &&
          other.value == this.value);
}

class SettingsCompanion extends UpdateCompanion<SettingRow> {
  final Value<String> id;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<String> deviceId;
  final Value<String?> userId;
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const SettingsCompanion({
    this.id = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.deviceId = const Value.absent(),
    this.userId = const Value.absent(),
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SettingsCompanion.insert({
    required String id,
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    required String deviceId,
    this.userId = const Value.absent(),
    required String key,
    required String value,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       updatedAt = Value(updatedAt),
       deviceId = Value(deviceId),
       key = Value(key),
       value = Value(value);
  static Insertable<SettingRow> custom({
    Expression<String>? id,
    Expression<int>? updatedAt,
    Expression<int>? deletedAt,
    Expression<String>? deviceId,
    Expression<String>? userId,
    Expression<String>? key,
    Expression<String>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (deviceId != null) 'device_id': deviceId,
      if (userId != null) 'user_id': userId,
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SettingsCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<String>? deviceId,
    Value<String?>? userId,
    Value<String>? key,
    Value<String>? value,
    Value<int>? rowid,
  }) {
    return SettingsCompanion(
      id: id ?? this.id,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      deviceId: deviceId ?? this.deviceId,
      userId: userId ?? this.userId,
      key: key ?? this.key,
      value: value ?? this.value,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(
        $SettingsTable.$converterupdatedAt.toSql(updatedAt.value),
      );
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(
        $SettingsTable.$converterdeletedAtn.toSql(deletedAt.value),
      );
    }
    if (deviceId.present) {
      map['device_id'] = Variable<String>(deviceId.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SettingsCompanion(')
          ..write('id: $id, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('deviceId: $deviceId, ')
          ..write('userId: $userId, ')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PlaylistsTable extends Playlists
    with TableInfo<$PlaylistsTable, PlaylistRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PlaylistsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> updatedAt =
      GeneratedColumn<int>(
        'updated_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($PlaylistsTable.$converterupdatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> deletedAt =
      GeneratedColumn<int>(
        'deleted_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($PlaylistsTable.$converterdeletedAtn);
  static const VerificationMeta _deviceIdMeta = const VerificationMeta(
    'deviceId',
  );
  @override
  late final GeneratedColumn<String> deviceId = GeneratedColumn<String>(
    'device_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> createdAt =
      GeneratedColumn<int>(
        'created_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($PlaylistsTable.$convertercreatedAt);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    updatedAt,
    deletedAt,
    deviceId,
    userId,
    name,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'playlists';
  @override
  VerificationContext validateIntegrity(
    Insertable<PlaylistRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('device_id')) {
      context.handle(
        _deviceIdMeta,
        deviceId.isAcceptableOrUnknown(data['device_id']!, _deviceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_deviceIdMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PlaylistRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PlaylistRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      updatedAt: $PlaylistsTable.$converterupdatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}updated_at'],
        )!,
      ),
      deletedAt: $PlaylistsTable.$converterdeletedAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}deleted_at'],
        ),
      ),
      deviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device_id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      ),
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      createdAt: $PlaylistsTable.$convertercreatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}created_at'],
        )!,
      ),
    );
  }

  @override
  $PlaylistsTable createAlias(String alias) {
    return $PlaylistsTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $converterupdatedAt =
      const UtcDateTimeConverter();
  static TypeConverter<DateTime, int> $converterdeletedAt =
      const UtcDateTimeConverter();
  static TypeConverter<DateTime?, int?> $converterdeletedAtn =
      NullAwareTypeConverter.wrap($converterdeletedAt);
  static TypeConverter<DateTime, int> $convertercreatedAt =
      const UtcDateTimeConverter();
}

class PlaylistRow extends DataClass implements Insertable<PlaylistRow> {
  /// UUID generated on the device.
  final String id;

  /// Set on every write (UTC).
  final DateTime updatedAt;

  /// Null while the row is live; the deletion time once soft-deleted.
  final DateTime? deletedAt;

  /// Installation that last wrote the row.
  final String deviceId;

  /// Null while the app runs as the local user.
  final String? userId;
  final String name;
  final DateTime createdAt;
  const PlaylistRow({
    required this.id,
    required this.updatedAt,
    this.deletedAt,
    required this.deviceId,
    this.userId,
    required this.name,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    {
      map['updated_at'] = Variable<int>(
        $PlaylistsTable.$converterupdatedAt.toSql(updatedAt),
      );
    }
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(
        $PlaylistsTable.$converterdeletedAtn.toSql(deletedAt),
      );
    }
    map['device_id'] = Variable<String>(deviceId);
    if (!nullToAbsent || userId != null) {
      map['user_id'] = Variable<String>(userId);
    }
    map['name'] = Variable<String>(name);
    {
      map['created_at'] = Variable<int>(
        $PlaylistsTable.$convertercreatedAt.toSql(createdAt),
      );
    }
    return map;
  }

  PlaylistsCompanion toCompanion(bool nullToAbsent) {
    return PlaylistsCompanion(
      id: Value(id),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      deviceId: Value(deviceId),
      userId: userId == null && nullToAbsent
          ? const Value.absent()
          : Value(userId),
      name: Value(name),
      createdAt: Value(createdAt),
    );
  }

  factory PlaylistRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PlaylistRow(
      id: serializer.fromJson<String>(json['id']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      deviceId: serializer.fromJson<String>(json['deviceId']),
      userId: serializer.fromJson<String?>(json['userId']),
      name: serializer.fromJson<String>(json['name']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'deviceId': serializer.toJson<String>(deviceId),
      'userId': serializer.toJson<String?>(userId),
      'name': serializer.toJson<String>(name),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  PlaylistRow copyWith({
    String? id,
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
    String? deviceId,
    Value<String?> userId = const Value.absent(),
    String? name,
    DateTime? createdAt,
  }) => PlaylistRow(
    id: id ?? this.id,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    deviceId: deviceId ?? this.deviceId,
    userId: userId.present ? userId.value : this.userId,
    name: name ?? this.name,
    createdAt: createdAt ?? this.createdAt,
  );
  PlaylistRow copyWithCompanion(PlaylistsCompanion data) {
    return PlaylistRow(
      id: data.id.present ? data.id.value : this.id,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      deviceId: data.deviceId.present ? data.deviceId.value : this.deviceId,
      userId: data.userId.present ? data.userId.value : this.userId,
      name: data.name.present ? data.name.value : this.name,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PlaylistRow(')
          ..write('id: $id, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('deviceId: $deviceId, ')
          ..write('userId: $userId, ')
          ..write('name: $name, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, updatedAt, deletedAt, deviceId, userId, name, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PlaylistRow &&
          other.id == this.id &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.deviceId == this.deviceId &&
          other.userId == this.userId &&
          other.name == this.name &&
          other.createdAt == this.createdAt);
}

class PlaylistsCompanion extends UpdateCompanion<PlaylistRow> {
  final Value<String> id;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<String> deviceId;
  final Value<String?> userId;
  final Value<String> name;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const PlaylistsCompanion({
    this.id = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.deviceId = const Value.absent(),
    this.userId = const Value.absent(),
    this.name = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PlaylistsCompanion.insert({
    required String id,
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    required String deviceId,
    this.userId = const Value.absent(),
    required String name,
    required DateTime createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       updatedAt = Value(updatedAt),
       deviceId = Value(deviceId),
       name = Value(name),
       createdAt = Value(createdAt);
  static Insertable<PlaylistRow> custom({
    Expression<String>? id,
    Expression<int>? updatedAt,
    Expression<int>? deletedAt,
    Expression<String>? deviceId,
    Expression<String>? userId,
    Expression<String>? name,
    Expression<int>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (deviceId != null) 'device_id': deviceId,
      if (userId != null) 'user_id': userId,
      if (name != null) 'name': name,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PlaylistsCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<String>? deviceId,
    Value<String?>? userId,
    Value<String>? name,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return PlaylistsCompanion(
      id: id ?? this.id,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      deviceId: deviceId ?? this.deviceId,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(
        $PlaylistsTable.$converterupdatedAt.toSql(updatedAt.value),
      );
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(
        $PlaylistsTable.$converterdeletedAtn.toSql(deletedAt.value),
      );
    }
    if (deviceId.present) {
      map['device_id'] = Variable<String>(deviceId.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(
        $PlaylistsTable.$convertercreatedAt.toSql(createdAt.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PlaylistsCompanion(')
          ..write('id: $id, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('deviceId: $deviceId, ')
          ..write('userId: $userId, ')
          ..write('name: $name, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PlaylistItemsTable extends PlaylistItems
    with TableInfo<$PlaylistItemsTable, PlaylistItemRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PlaylistItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> updatedAt =
      GeneratedColumn<int>(
        'updated_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($PlaylistItemsTable.$converterupdatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> deletedAt =
      GeneratedColumn<int>(
        'deleted_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($PlaylistItemsTable.$converterdeletedAtn);
  static const VerificationMeta _deviceIdMeta = const VerificationMeta(
    'deviceId',
  );
  @override
  late final GeneratedColumn<String> deviceId = GeneratedColumn<String>(
    'device_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _playlistIdMeta = const VerificationMeta(
    'playlistId',
  );
  @override
  late final GeneratedColumn<String> playlistId = GeneratedColumn<String>(
    'playlist_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _trackKeyMeta = const VerificationMeta(
    'trackKey',
  );
  @override
  late final GeneratedColumn<String> trackKey = GeneratedColumn<String>(
    'track_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    updatedAt,
    deletedAt,
    deviceId,
    userId,
    playlistId,
    position,
    trackKey,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'playlist_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<PlaylistItemRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('device_id')) {
      context.handle(
        _deviceIdMeta,
        deviceId.isAcceptableOrUnknown(data['device_id']!, _deviceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_deviceIdMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    }
    if (data.containsKey('playlist_id')) {
      context.handle(
        _playlistIdMeta,
        playlistId.isAcceptableOrUnknown(data['playlist_id']!, _playlistIdMeta),
      );
    } else if (isInserting) {
      context.missing(_playlistIdMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    if (data.containsKey('track_key')) {
      context.handle(
        _trackKeyMeta,
        trackKey.isAcceptableOrUnknown(data['track_key']!, _trackKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_trackKeyMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PlaylistItemRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PlaylistItemRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      updatedAt: $PlaylistItemsTable.$converterupdatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}updated_at'],
        )!,
      ),
      deletedAt: $PlaylistItemsTable.$converterdeletedAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}deleted_at'],
        ),
      ),
      deviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device_id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      ),
      playlistId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}playlist_id'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      trackKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}track_key'],
      )!,
    );
  }

  @override
  $PlaylistItemsTable createAlias(String alias) {
    return $PlaylistItemsTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $converterupdatedAt =
      const UtcDateTimeConverter();
  static TypeConverter<DateTime, int> $converterdeletedAt =
      const UtcDateTimeConverter();
  static TypeConverter<DateTime?, int?> $converterdeletedAtn =
      NullAwareTypeConverter.wrap($converterdeletedAt);
}

class PlaylistItemRow extends DataClass implements Insertable<PlaylistItemRow> {
  /// UUID generated on the device.
  final String id;

  /// Set on every write (UTC).
  final DateTime updatedAt;

  /// Null while the row is live; the deletion time once soft-deleted.
  final DateTime? deletedAt;

  /// Installation that last wrote the row.
  final String deviceId;

  /// Null while the app runs as the local user.
  final String? userId;
  final String playlistId;
  final int position;
  final String trackKey;
  const PlaylistItemRow({
    required this.id,
    required this.updatedAt,
    this.deletedAt,
    required this.deviceId,
    this.userId,
    required this.playlistId,
    required this.position,
    required this.trackKey,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    {
      map['updated_at'] = Variable<int>(
        $PlaylistItemsTable.$converterupdatedAt.toSql(updatedAt),
      );
    }
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(
        $PlaylistItemsTable.$converterdeletedAtn.toSql(deletedAt),
      );
    }
    map['device_id'] = Variable<String>(deviceId);
    if (!nullToAbsent || userId != null) {
      map['user_id'] = Variable<String>(userId);
    }
    map['playlist_id'] = Variable<String>(playlistId);
    map['position'] = Variable<int>(position);
    map['track_key'] = Variable<String>(trackKey);
    return map;
  }

  PlaylistItemsCompanion toCompanion(bool nullToAbsent) {
    return PlaylistItemsCompanion(
      id: Value(id),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      deviceId: Value(deviceId),
      userId: userId == null && nullToAbsent
          ? const Value.absent()
          : Value(userId),
      playlistId: Value(playlistId),
      position: Value(position),
      trackKey: Value(trackKey),
    );
  }

  factory PlaylistItemRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PlaylistItemRow(
      id: serializer.fromJson<String>(json['id']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      deviceId: serializer.fromJson<String>(json['deviceId']),
      userId: serializer.fromJson<String?>(json['userId']),
      playlistId: serializer.fromJson<String>(json['playlistId']),
      position: serializer.fromJson<int>(json['position']),
      trackKey: serializer.fromJson<String>(json['trackKey']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'deviceId': serializer.toJson<String>(deviceId),
      'userId': serializer.toJson<String?>(userId),
      'playlistId': serializer.toJson<String>(playlistId),
      'position': serializer.toJson<int>(position),
      'trackKey': serializer.toJson<String>(trackKey),
    };
  }

  PlaylistItemRow copyWith({
    String? id,
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
    String? deviceId,
    Value<String?> userId = const Value.absent(),
    String? playlistId,
    int? position,
    String? trackKey,
  }) => PlaylistItemRow(
    id: id ?? this.id,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    deviceId: deviceId ?? this.deviceId,
    userId: userId.present ? userId.value : this.userId,
    playlistId: playlistId ?? this.playlistId,
    position: position ?? this.position,
    trackKey: trackKey ?? this.trackKey,
  );
  PlaylistItemRow copyWithCompanion(PlaylistItemsCompanion data) {
    return PlaylistItemRow(
      id: data.id.present ? data.id.value : this.id,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      deviceId: data.deviceId.present ? data.deviceId.value : this.deviceId,
      userId: data.userId.present ? data.userId.value : this.userId,
      playlistId: data.playlistId.present
          ? data.playlistId.value
          : this.playlistId,
      position: data.position.present ? data.position.value : this.position,
      trackKey: data.trackKey.present ? data.trackKey.value : this.trackKey,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PlaylistItemRow(')
          ..write('id: $id, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('deviceId: $deviceId, ')
          ..write('userId: $userId, ')
          ..write('playlistId: $playlistId, ')
          ..write('position: $position, ')
          ..write('trackKey: $trackKey')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    updatedAt,
    deletedAt,
    deviceId,
    userId,
    playlistId,
    position,
    trackKey,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PlaylistItemRow &&
          other.id == this.id &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.deviceId == this.deviceId &&
          other.userId == this.userId &&
          other.playlistId == this.playlistId &&
          other.position == this.position &&
          other.trackKey == this.trackKey);
}

class PlaylistItemsCompanion extends UpdateCompanion<PlaylistItemRow> {
  final Value<String> id;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<String> deviceId;
  final Value<String?> userId;
  final Value<String> playlistId;
  final Value<int> position;
  final Value<String> trackKey;
  final Value<int> rowid;
  const PlaylistItemsCompanion({
    this.id = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.deviceId = const Value.absent(),
    this.userId = const Value.absent(),
    this.playlistId = const Value.absent(),
    this.position = const Value.absent(),
    this.trackKey = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PlaylistItemsCompanion.insert({
    required String id,
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    required String deviceId,
    this.userId = const Value.absent(),
    required String playlistId,
    required int position,
    required String trackKey,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       updatedAt = Value(updatedAt),
       deviceId = Value(deviceId),
       playlistId = Value(playlistId),
       position = Value(position),
       trackKey = Value(trackKey);
  static Insertable<PlaylistItemRow> custom({
    Expression<String>? id,
    Expression<int>? updatedAt,
    Expression<int>? deletedAt,
    Expression<String>? deviceId,
    Expression<String>? userId,
    Expression<String>? playlistId,
    Expression<int>? position,
    Expression<String>? trackKey,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (deviceId != null) 'device_id': deviceId,
      if (userId != null) 'user_id': userId,
      if (playlistId != null) 'playlist_id': playlistId,
      if (position != null) 'position': position,
      if (trackKey != null) 'track_key': trackKey,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PlaylistItemsCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<String>? deviceId,
    Value<String?>? userId,
    Value<String>? playlistId,
    Value<int>? position,
    Value<String>? trackKey,
    Value<int>? rowid,
  }) {
    return PlaylistItemsCompanion(
      id: id ?? this.id,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      deviceId: deviceId ?? this.deviceId,
      userId: userId ?? this.userId,
      playlistId: playlistId ?? this.playlistId,
      position: position ?? this.position,
      trackKey: trackKey ?? this.trackKey,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(
        $PlaylistItemsTable.$converterupdatedAt.toSql(updatedAt.value),
      );
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(
        $PlaylistItemsTable.$converterdeletedAtn.toSql(deletedAt.value),
      );
    }
    if (deviceId.present) {
      map['device_id'] = Variable<String>(deviceId.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (playlistId.present) {
      map['playlist_id'] = Variable<String>(playlistId.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (trackKey.present) {
      map['track_key'] = Variable<String>(trackKey.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PlaylistItemsCompanion(')
          ..write('id: $id, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('deviceId: $deviceId, ')
          ..write('userId: $userId, ')
          ..write('playlistId: $playlistId, ')
          ..write('position: $position, ')
          ..write('trackKey: $trackKey, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TrackStatesTable extends TrackStates
    with TableInfo<$TrackStatesTable, TrackStateRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TrackStatesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> updatedAt =
      GeneratedColumn<int>(
        'updated_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($TrackStatesTable.$converterupdatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> deletedAt =
      GeneratedColumn<int>(
        'deleted_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($TrackStatesTable.$converterdeletedAtn);
  static const VerificationMeta _deviceIdMeta = const VerificationMeta(
    'deviceId',
  );
  @override
  late final GeneratedColumn<String> deviceId = GeneratedColumn<String>(
    'device_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _trackKeyMeta = const VerificationMeta(
    'trackKey',
  );
  @override
  late final GeneratedColumn<String> trackKey = GeneratedColumn<String>(
    'track_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isFavoriteMeta = const VerificationMeta(
    'isFavorite',
  );
  @override
  late final GeneratedColumn<bool> isFavorite = GeneratedColumn<bool>(
    'is_favorite',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_favorite" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> lastPlayed =
      GeneratedColumn<int>(
        'last_played',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($TrackStatesTable.$converterlastPlayedn);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    updatedAt,
    deletedAt,
    deviceId,
    userId,
    trackKey,
    isFavorite,
    lastPlayed,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'track_states';
  @override
  VerificationContext validateIntegrity(
    Insertable<TrackStateRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('device_id')) {
      context.handle(
        _deviceIdMeta,
        deviceId.isAcceptableOrUnknown(data['device_id']!, _deviceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_deviceIdMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    }
    if (data.containsKey('track_key')) {
      context.handle(
        _trackKeyMeta,
        trackKey.isAcceptableOrUnknown(data['track_key']!, _trackKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_trackKeyMeta);
    }
    if (data.containsKey('is_favorite')) {
      context.handle(
        _isFavoriteMeta,
        isFavorite.isAcceptableOrUnknown(data['is_favorite']!, _isFavoriteMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {trackKey},
  ];
  @override
  TrackStateRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TrackStateRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      updatedAt: $TrackStatesTable.$converterupdatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}updated_at'],
        )!,
      ),
      deletedAt: $TrackStatesTable.$converterdeletedAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}deleted_at'],
        ),
      ),
      deviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device_id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      ),
      trackKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}track_key'],
      )!,
      isFavorite: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_favorite'],
      )!,
      lastPlayed: $TrackStatesTable.$converterlastPlayedn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}last_played'],
        ),
      ),
    );
  }

  @override
  $TrackStatesTable createAlias(String alias) {
    return $TrackStatesTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $converterupdatedAt =
      const UtcDateTimeConverter();
  static TypeConverter<DateTime, int> $converterdeletedAt =
      const UtcDateTimeConverter();
  static TypeConverter<DateTime?, int?> $converterdeletedAtn =
      NullAwareTypeConverter.wrap($converterdeletedAt);
  static TypeConverter<DateTime, int> $converterlastPlayed =
      const UtcDateTimeConverter();
  static TypeConverter<DateTime?, int?> $converterlastPlayedn =
      NullAwareTypeConverter.wrap($converterlastPlayed);
}

class TrackStateRow extends DataClass implements Insertable<TrackStateRow> {
  /// UUID generated on the device.
  final String id;

  /// Set on every write (UTC).
  final DateTime updatedAt;

  /// Null while the row is live; the deletion time once soft-deleted.
  final DateTime? deletedAt;

  /// Installation that last wrote the row.
  final String deviceId;

  /// Null while the app runs as the local user.
  final String? userId;
  final String trackKey;
  final bool isFavorite;
  final DateTime? lastPlayed;
  const TrackStateRow({
    required this.id,
    required this.updatedAt,
    this.deletedAt,
    required this.deviceId,
    this.userId,
    required this.trackKey,
    required this.isFavorite,
    this.lastPlayed,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    {
      map['updated_at'] = Variable<int>(
        $TrackStatesTable.$converterupdatedAt.toSql(updatedAt),
      );
    }
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(
        $TrackStatesTable.$converterdeletedAtn.toSql(deletedAt),
      );
    }
    map['device_id'] = Variable<String>(deviceId);
    if (!nullToAbsent || userId != null) {
      map['user_id'] = Variable<String>(userId);
    }
    map['track_key'] = Variable<String>(trackKey);
    map['is_favorite'] = Variable<bool>(isFavorite);
    if (!nullToAbsent || lastPlayed != null) {
      map['last_played'] = Variable<int>(
        $TrackStatesTable.$converterlastPlayedn.toSql(lastPlayed),
      );
    }
    return map;
  }

  TrackStatesCompanion toCompanion(bool nullToAbsent) {
    return TrackStatesCompanion(
      id: Value(id),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      deviceId: Value(deviceId),
      userId: userId == null && nullToAbsent
          ? const Value.absent()
          : Value(userId),
      trackKey: Value(trackKey),
      isFavorite: Value(isFavorite),
      lastPlayed: lastPlayed == null && nullToAbsent
          ? const Value.absent()
          : Value(lastPlayed),
    );
  }

  factory TrackStateRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TrackStateRow(
      id: serializer.fromJson<String>(json['id']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      deviceId: serializer.fromJson<String>(json['deviceId']),
      userId: serializer.fromJson<String?>(json['userId']),
      trackKey: serializer.fromJson<String>(json['trackKey']),
      isFavorite: serializer.fromJson<bool>(json['isFavorite']),
      lastPlayed: serializer.fromJson<DateTime?>(json['lastPlayed']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'deviceId': serializer.toJson<String>(deviceId),
      'userId': serializer.toJson<String?>(userId),
      'trackKey': serializer.toJson<String>(trackKey),
      'isFavorite': serializer.toJson<bool>(isFavorite),
      'lastPlayed': serializer.toJson<DateTime?>(lastPlayed),
    };
  }

  TrackStateRow copyWith({
    String? id,
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
    String? deviceId,
    Value<String?> userId = const Value.absent(),
    String? trackKey,
    bool? isFavorite,
    Value<DateTime?> lastPlayed = const Value.absent(),
  }) => TrackStateRow(
    id: id ?? this.id,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    deviceId: deviceId ?? this.deviceId,
    userId: userId.present ? userId.value : this.userId,
    trackKey: trackKey ?? this.trackKey,
    isFavorite: isFavorite ?? this.isFavorite,
    lastPlayed: lastPlayed.present ? lastPlayed.value : this.lastPlayed,
  );
  TrackStateRow copyWithCompanion(TrackStatesCompanion data) {
    return TrackStateRow(
      id: data.id.present ? data.id.value : this.id,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      deviceId: data.deviceId.present ? data.deviceId.value : this.deviceId,
      userId: data.userId.present ? data.userId.value : this.userId,
      trackKey: data.trackKey.present ? data.trackKey.value : this.trackKey,
      isFavorite: data.isFavorite.present
          ? data.isFavorite.value
          : this.isFavorite,
      lastPlayed: data.lastPlayed.present
          ? data.lastPlayed.value
          : this.lastPlayed,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TrackStateRow(')
          ..write('id: $id, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('deviceId: $deviceId, ')
          ..write('userId: $userId, ')
          ..write('trackKey: $trackKey, ')
          ..write('isFavorite: $isFavorite, ')
          ..write('lastPlayed: $lastPlayed')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    updatedAt,
    deletedAt,
    deviceId,
    userId,
    trackKey,
    isFavorite,
    lastPlayed,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TrackStateRow &&
          other.id == this.id &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.deviceId == this.deviceId &&
          other.userId == this.userId &&
          other.trackKey == this.trackKey &&
          other.isFavorite == this.isFavorite &&
          other.lastPlayed == this.lastPlayed);
}

class TrackStatesCompanion extends UpdateCompanion<TrackStateRow> {
  final Value<String> id;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<String> deviceId;
  final Value<String?> userId;
  final Value<String> trackKey;
  final Value<bool> isFavorite;
  final Value<DateTime?> lastPlayed;
  final Value<int> rowid;
  const TrackStatesCompanion({
    this.id = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.deviceId = const Value.absent(),
    this.userId = const Value.absent(),
    this.trackKey = const Value.absent(),
    this.isFavorite = const Value.absent(),
    this.lastPlayed = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TrackStatesCompanion.insert({
    required String id,
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    required String deviceId,
    this.userId = const Value.absent(),
    required String trackKey,
    this.isFavorite = const Value.absent(),
    this.lastPlayed = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       updatedAt = Value(updatedAt),
       deviceId = Value(deviceId),
       trackKey = Value(trackKey);
  static Insertable<TrackStateRow> custom({
    Expression<String>? id,
    Expression<int>? updatedAt,
    Expression<int>? deletedAt,
    Expression<String>? deviceId,
    Expression<String>? userId,
    Expression<String>? trackKey,
    Expression<bool>? isFavorite,
    Expression<int>? lastPlayed,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (deviceId != null) 'device_id': deviceId,
      if (userId != null) 'user_id': userId,
      if (trackKey != null) 'track_key': trackKey,
      if (isFavorite != null) 'is_favorite': isFavorite,
      if (lastPlayed != null) 'last_played': lastPlayed,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TrackStatesCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<String>? deviceId,
    Value<String?>? userId,
    Value<String>? trackKey,
    Value<bool>? isFavorite,
    Value<DateTime?>? lastPlayed,
    Value<int>? rowid,
  }) {
    return TrackStatesCompanion(
      id: id ?? this.id,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      deviceId: deviceId ?? this.deviceId,
      userId: userId ?? this.userId,
      trackKey: trackKey ?? this.trackKey,
      isFavorite: isFavorite ?? this.isFavorite,
      lastPlayed: lastPlayed ?? this.lastPlayed,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(
        $TrackStatesTable.$converterupdatedAt.toSql(updatedAt.value),
      );
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(
        $TrackStatesTable.$converterdeletedAtn.toSql(deletedAt.value),
      );
    }
    if (deviceId.present) {
      map['device_id'] = Variable<String>(deviceId.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (trackKey.present) {
      map['track_key'] = Variable<String>(trackKey.value);
    }
    if (isFavorite.present) {
      map['is_favorite'] = Variable<bool>(isFavorite.value);
    }
    if (lastPlayed.present) {
      map['last_played'] = Variable<int>(
        $TrackStatesTable.$converterlastPlayedn.toSql(lastPlayed.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TrackStatesCompanion(')
          ..write('id: $id, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('deviceId: $deviceId, ')
          ..write('userId: $userId, ')
          ..write('trackKey: $trackKey, ')
          ..write('isFavorite: $isFavorite, ')
          ..write('lastPlayed: $lastPlayed, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ReadingSessionsTable extends ReadingSessions
    with TableInfo<$ReadingSessionsTable, ReadingSessionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ReadingSessionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> updatedAt =
      GeneratedColumn<int>(
        'updated_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($ReadingSessionsTable.$converterupdatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> deletedAt =
      GeneratedColumn<int>(
        'deleted_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($ReadingSessionsTable.$converterdeletedAtn);
  static const VerificationMeta _deviceIdMeta = const VerificationMeta(
    'deviceId',
  );
  @override
  late final GeneratedColumn<String> deviceId = GeneratedColumn<String>(
    'device_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> startedAt =
      GeneratedColumn<int>(
        'started_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($ReadingSessionsTable.$converterstartedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> endedAt =
      GeneratedColumn<int>(
        'ended_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($ReadingSessionsTable.$converterendedAtn);
  static const VerificationMeta _surahNumberMeta = const VerificationMeta(
    'surahNumber',
  );
  @override
  late final GeneratedColumn<int> surahNumber = GeneratedColumn<int>(
    'surah_number',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fromAyahMeta = const VerificationMeta(
    'fromAyah',
  );
  @override
  late final GeneratedColumn<int> fromAyah = GeneratedColumn<int>(
    'from_ayah',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _toAyahMeta = const VerificationMeta('toAyah');
  @override
  late final GeneratedColumn<int> toAyah = GeneratedColumn<int>(
    'to_ayah',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    updatedAt,
    deletedAt,
    deviceId,
    userId,
    startedAt,
    endedAt,
    surahNumber,
    fromAyah,
    toAyah,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'reading_sessions';
  @override
  VerificationContext validateIntegrity(
    Insertable<ReadingSessionRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('device_id')) {
      context.handle(
        _deviceIdMeta,
        deviceId.isAcceptableOrUnknown(data['device_id']!, _deviceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_deviceIdMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    }
    if (data.containsKey('surah_number')) {
      context.handle(
        _surahNumberMeta,
        surahNumber.isAcceptableOrUnknown(
          data['surah_number']!,
          _surahNumberMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_surahNumberMeta);
    }
    if (data.containsKey('from_ayah')) {
      context.handle(
        _fromAyahMeta,
        fromAyah.isAcceptableOrUnknown(data['from_ayah']!, _fromAyahMeta),
      );
    } else if (isInserting) {
      context.missing(_fromAyahMeta);
    }
    if (data.containsKey('to_ayah')) {
      context.handle(
        _toAyahMeta,
        toAyah.isAcceptableOrUnknown(data['to_ayah']!, _toAyahMeta),
      );
    } else if (isInserting) {
      context.missing(_toAyahMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ReadingSessionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ReadingSessionRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      updatedAt: $ReadingSessionsTable.$converterupdatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}updated_at'],
        )!,
      ),
      deletedAt: $ReadingSessionsTable.$converterdeletedAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}deleted_at'],
        ),
      ),
      deviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device_id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      ),
      startedAt: $ReadingSessionsTable.$converterstartedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}started_at'],
        )!,
      ),
      endedAt: $ReadingSessionsTable.$converterendedAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}ended_at'],
        ),
      ),
      surahNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}surah_number'],
      )!,
      fromAyah: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}from_ayah'],
      )!,
      toAyah: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}to_ayah'],
      )!,
    );
  }

  @override
  $ReadingSessionsTable createAlias(String alias) {
    return $ReadingSessionsTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $converterupdatedAt =
      const UtcDateTimeConverter();
  static TypeConverter<DateTime, int> $converterdeletedAt =
      const UtcDateTimeConverter();
  static TypeConverter<DateTime?, int?> $converterdeletedAtn =
      NullAwareTypeConverter.wrap($converterdeletedAt);
  static TypeConverter<DateTime, int> $converterstartedAt =
      const UtcDateTimeConverter();
  static TypeConverter<DateTime, int> $converterendedAt =
      const UtcDateTimeConverter();
  static TypeConverter<DateTime?, int?> $converterendedAtn =
      NullAwareTypeConverter.wrap($converterendedAt);
}

class ReadingSessionRow extends DataClass
    implements Insertable<ReadingSessionRow> {
  /// UUID generated on the device.
  final String id;

  /// Set on every write (UTC).
  final DateTime updatedAt;

  /// Null while the row is live; the deletion time once soft-deleted.
  final DateTime? deletedAt;

  /// Installation that last wrote the row.
  final String deviceId;

  /// Null while the app runs as the local user.
  final String? userId;
  final DateTime startedAt;
  final DateTime? endedAt;
  final int surahNumber;
  final int fromAyah;
  final int toAyah;
  const ReadingSessionRow({
    required this.id,
    required this.updatedAt,
    this.deletedAt,
    required this.deviceId,
    this.userId,
    required this.startedAt,
    this.endedAt,
    required this.surahNumber,
    required this.fromAyah,
    required this.toAyah,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    {
      map['updated_at'] = Variable<int>(
        $ReadingSessionsTable.$converterupdatedAt.toSql(updatedAt),
      );
    }
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(
        $ReadingSessionsTable.$converterdeletedAtn.toSql(deletedAt),
      );
    }
    map['device_id'] = Variable<String>(deviceId);
    if (!nullToAbsent || userId != null) {
      map['user_id'] = Variable<String>(userId);
    }
    {
      map['started_at'] = Variable<int>(
        $ReadingSessionsTable.$converterstartedAt.toSql(startedAt),
      );
    }
    if (!nullToAbsent || endedAt != null) {
      map['ended_at'] = Variable<int>(
        $ReadingSessionsTable.$converterendedAtn.toSql(endedAt),
      );
    }
    map['surah_number'] = Variable<int>(surahNumber);
    map['from_ayah'] = Variable<int>(fromAyah);
    map['to_ayah'] = Variable<int>(toAyah);
    return map;
  }

  ReadingSessionsCompanion toCompanion(bool nullToAbsent) {
    return ReadingSessionsCompanion(
      id: Value(id),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      deviceId: Value(deviceId),
      userId: userId == null && nullToAbsent
          ? const Value.absent()
          : Value(userId),
      startedAt: Value(startedAt),
      endedAt: endedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(endedAt),
      surahNumber: Value(surahNumber),
      fromAyah: Value(fromAyah),
      toAyah: Value(toAyah),
    );
  }

  factory ReadingSessionRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ReadingSessionRow(
      id: serializer.fromJson<String>(json['id']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      deviceId: serializer.fromJson<String>(json['deviceId']),
      userId: serializer.fromJson<String?>(json['userId']),
      startedAt: serializer.fromJson<DateTime>(json['startedAt']),
      endedAt: serializer.fromJson<DateTime?>(json['endedAt']),
      surahNumber: serializer.fromJson<int>(json['surahNumber']),
      fromAyah: serializer.fromJson<int>(json['fromAyah']),
      toAyah: serializer.fromJson<int>(json['toAyah']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'deviceId': serializer.toJson<String>(deviceId),
      'userId': serializer.toJson<String?>(userId),
      'startedAt': serializer.toJson<DateTime>(startedAt),
      'endedAt': serializer.toJson<DateTime?>(endedAt),
      'surahNumber': serializer.toJson<int>(surahNumber),
      'fromAyah': serializer.toJson<int>(fromAyah),
      'toAyah': serializer.toJson<int>(toAyah),
    };
  }

  ReadingSessionRow copyWith({
    String? id,
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
    String? deviceId,
    Value<String?> userId = const Value.absent(),
    DateTime? startedAt,
    Value<DateTime?> endedAt = const Value.absent(),
    int? surahNumber,
    int? fromAyah,
    int? toAyah,
  }) => ReadingSessionRow(
    id: id ?? this.id,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    deviceId: deviceId ?? this.deviceId,
    userId: userId.present ? userId.value : this.userId,
    startedAt: startedAt ?? this.startedAt,
    endedAt: endedAt.present ? endedAt.value : this.endedAt,
    surahNumber: surahNumber ?? this.surahNumber,
    fromAyah: fromAyah ?? this.fromAyah,
    toAyah: toAyah ?? this.toAyah,
  );
  ReadingSessionRow copyWithCompanion(ReadingSessionsCompanion data) {
    return ReadingSessionRow(
      id: data.id.present ? data.id.value : this.id,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      deviceId: data.deviceId.present ? data.deviceId.value : this.deviceId,
      userId: data.userId.present ? data.userId.value : this.userId,
      startedAt: data.startedAt.present ? data.startedAt.value : this.startedAt,
      endedAt: data.endedAt.present ? data.endedAt.value : this.endedAt,
      surahNumber: data.surahNumber.present
          ? data.surahNumber.value
          : this.surahNumber,
      fromAyah: data.fromAyah.present ? data.fromAyah.value : this.fromAyah,
      toAyah: data.toAyah.present ? data.toAyah.value : this.toAyah,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ReadingSessionRow(')
          ..write('id: $id, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('deviceId: $deviceId, ')
          ..write('userId: $userId, ')
          ..write('startedAt: $startedAt, ')
          ..write('endedAt: $endedAt, ')
          ..write('surahNumber: $surahNumber, ')
          ..write('fromAyah: $fromAyah, ')
          ..write('toAyah: $toAyah')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    updatedAt,
    deletedAt,
    deviceId,
    userId,
    startedAt,
    endedAt,
    surahNumber,
    fromAyah,
    toAyah,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReadingSessionRow &&
          other.id == this.id &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.deviceId == this.deviceId &&
          other.userId == this.userId &&
          other.startedAt == this.startedAt &&
          other.endedAt == this.endedAt &&
          other.surahNumber == this.surahNumber &&
          other.fromAyah == this.fromAyah &&
          other.toAyah == this.toAyah);
}

class ReadingSessionsCompanion extends UpdateCompanion<ReadingSessionRow> {
  final Value<String> id;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<String> deviceId;
  final Value<String?> userId;
  final Value<DateTime> startedAt;
  final Value<DateTime?> endedAt;
  final Value<int> surahNumber;
  final Value<int> fromAyah;
  final Value<int> toAyah;
  final Value<int> rowid;
  const ReadingSessionsCompanion({
    this.id = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.deviceId = const Value.absent(),
    this.userId = const Value.absent(),
    this.startedAt = const Value.absent(),
    this.endedAt = const Value.absent(),
    this.surahNumber = const Value.absent(),
    this.fromAyah = const Value.absent(),
    this.toAyah = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ReadingSessionsCompanion.insert({
    required String id,
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    required String deviceId,
    this.userId = const Value.absent(),
    required DateTime startedAt,
    this.endedAt = const Value.absent(),
    required int surahNumber,
    required int fromAyah,
    required int toAyah,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       updatedAt = Value(updatedAt),
       deviceId = Value(deviceId),
       startedAt = Value(startedAt),
       surahNumber = Value(surahNumber),
       fromAyah = Value(fromAyah),
       toAyah = Value(toAyah);
  static Insertable<ReadingSessionRow> custom({
    Expression<String>? id,
    Expression<int>? updatedAt,
    Expression<int>? deletedAt,
    Expression<String>? deviceId,
    Expression<String>? userId,
    Expression<int>? startedAt,
    Expression<int>? endedAt,
    Expression<int>? surahNumber,
    Expression<int>? fromAyah,
    Expression<int>? toAyah,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (deviceId != null) 'device_id': deviceId,
      if (userId != null) 'user_id': userId,
      if (startedAt != null) 'started_at': startedAt,
      if (endedAt != null) 'ended_at': endedAt,
      if (surahNumber != null) 'surah_number': surahNumber,
      if (fromAyah != null) 'from_ayah': fromAyah,
      if (toAyah != null) 'to_ayah': toAyah,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ReadingSessionsCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<String>? deviceId,
    Value<String?>? userId,
    Value<DateTime>? startedAt,
    Value<DateTime?>? endedAt,
    Value<int>? surahNumber,
    Value<int>? fromAyah,
    Value<int>? toAyah,
    Value<int>? rowid,
  }) {
    return ReadingSessionsCompanion(
      id: id ?? this.id,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      deviceId: deviceId ?? this.deviceId,
      userId: userId ?? this.userId,
      startedAt: startedAt ?? this.startedAt,
      endedAt: endedAt ?? this.endedAt,
      surahNumber: surahNumber ?? this.surahNumber,
      fromAyah: fromAyah ?? this.fromAyah,
      toAyah: toAyah ?? this.toAyah,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(
        $ReadingSessionsTable.$converterupdatedAt.toSql(updatedAt.value),
      );
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(
        $ReadingSessionsTable.$converterdeletedAtn.toSql(deletedAt.value),
      );
    }
    if (deviceId.present) {
      map['device_id'] = Variable<String>(deviceId.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (startedAt.present) {
      map['started_at'] = Variable<int>(
        $ReadingSessionsTable.$converterstartedAt.toSql(startedAt.value),
      );
    }
    if (endedAt.present) {
      map['ended_at'] = Variable<int>(
        $ReadingSessionsTable.$converterendedAtn.toSql(endedAt.value),
      );
    }
    if (surahNumber.present) {
      map['surah_number'] = Variable<int>(surahNumber.value);
    }
    if (fromAyah.present) {
      map['from_ayah'] = Variable<int>(fromAyah.value);
    }
    if (toAyah.present) {
      map['to_ayah'] = Variable<int>(toAyah.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ReadingSessionsCompanion(')
          ..write('id: $id, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('deviceId: $deviceId, ')
          ..write('userId: $userId, ')
          ..write('startedAt: $startedAt, ')
          ..write('endedAt: $endedAt, ')
          ..write('surahNumber: $surahNumber, ')
          ..write('fromAyah: $fromAyah, ')
          ..write('toAyah: $toAyah, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $HadithBookmarksTable extends HadithBookmarks
    with TableInfo<$HadithBookmarksTable, HadithBookmarkRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $HadithBookmarksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> updatedAt =
      GeneratedColumn<int>(
        'updated_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($HadithBookmarksTable.$converterupdatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> deletedAt =
      GeneratedColumn<int>(
        'deleted_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($HadithBookmarksTable.$converterdeletedAtn);
  static const VerificationMeta _deviceIdMeta = const VerificationMeta(
    'deviceId',
  );
  @override
  late final GeneratedColumn<String> deviceId = GeneratedColumn<String>(
    'device_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _hadithKeyMeta = const VerificationMeta(
    'hadithKey',
  );
  @override
  late final GeneratedColumn<String> hadithKey = GeneratedColumn<String>(
    'hadith_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    updatedAt,
    deletedAt,
    deviceId,
    userId,
    hadithKey,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'hadith_bookmarks';
  @override
  VerificationContext validateIntegrity(
    Insertable<HadithBookmarkRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('device_id')) {
      context.handle(
        _deviceIdMeta,
        deviceId.isAcceptableOrUnknown(data['device_id']!, _deviceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_deviceIdMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    }
    if (data.containsKey('hadith_key')) {
      context.handle(
        _hadithKeyMeta,
        hadithKey.isAcceptableOrUnknown(data['hadith_key']!, _hadithKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_hadithKeyMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {hadithKey},
  ];
  @override
  HadithBookmarkRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return HadithBookmarkRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      updatedAt: $HadithBookmarksTable.$converterupdatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}updated_at'],
        )!,
      ),
      deletedAt: $HadithBookmarksTable.$converterdeletedAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}deleted_at'],
        ),
      ),
      deviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device_id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      ),
      hadithKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}hadith_key'],
      )!,
    );
  }

  @override
  $HadithBookmarksTable createAlias(String alias) {
    return $HadithBookmarksTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $converterupdatedAt =
      const UtcDateTimeConverter();
  static TypeConverter<DateTime, int> $converterdeletedAt =
      const UtcDateTimeConverter();
  static TypeConverter<DateTime?, int?> $converterdeletedAtn =
      NullAwareTypeConverter.wrap($converterdeletedAt);
}

class HadithBookmarkRow extends DataClass
    implements Insertable<HadithBookmarkRow> {
  /// UUID generated on the device.
  final String id;

  /// Set on every write (UTC).
  final DateTime updatedAt;

  /// Null while the row is live; the deletion time once soft-deleted.
  final DateTime? deletedAt;

  /// Installation that last wrote the row.
  final String deviceId;

  /// Null while the app runs as the local user.
  final String? userId;
  final String hadithKey;
  const HadithBookmarkRow({
    required this.id,
    required this.updatedAt,
    this.deletedAt,
    required this.deviceId,
    this.userId,
    required this.hadithKey,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    {
      map['updated_at'] = Variable<int>(
        $HadithBookmarksTable.$converterupdatedAt.toSql(updatedAt),
      );
    }
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(
        $HadithBookmarksTable.$converterdeletedAtn.toSql(deletedAt),
      );
    }
    map['device_id'] = Variable<String>(deviceId);
    if (!nullToAbsent || userId != null) {
      map['user_id'] = Variable<String>(userId);
    }
    map['hadith_key'] = Variable<String>(hadithKey);
    return map;
  }

  HadithBookmarksCompanion toCompanion(bool nullToAbsent) {
    return HadithBookmarksCompanion(
      id: Value(id),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      deviceId: Value(deviceId),
      userId: userId == null && nullToAbsent
          ? const Value.absent()
          : Value(userId),
      hadithKey: Value(hadithKey),
    );
  }

  factory HadithBookmarkRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return HadithBookmarkRow(
      id: serializer.fromJson<String>(json['id']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      deviceId: serializer.fromJson<String>(json['deviceId']),
      userId: serializer.fromJson<String?>(json['userId']),
      hadithKey: serializer.fromJson<String>(json['hadithKey']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'deviceId': serializer.toJson<String>(deviceId),
      'userId': serializer.toJson<String?>(userId),
      'hadithKey': serializer.toJson<String>(hadithKey),
    };
  }

  HadithBookmarkRow copyWith({
    String? id,
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
    String? deviceId,
    Value<String?> userId = const Value.absent(),
    String? hadithKey,
  }) => HadithBookmarkRow(
    id: id ?? this.id,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    deviceId: deviceId ?? this.deviceId,
    userId: userId.present ? userId.value : this.userId,
    hadithKey: hadithKey ?? this.hadithKey,
  );
  HadithBookmarkRow copyWithCompanion(HadithBookmarksCompanion data) {
    return HadithBookmarkRow(
      id: data.id.present ? data.id.value : this.id,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      deviceId: data.deviceId.present ? data.deviceId.value : this.deviceId,
      userId: data.userId.present ? data.userId.value : this.userId,
      hadithKey: data.hadithKey.present ? data.hadithKey.value : this.hadithKey,
    );
  }

  @override
  String toString() {
    return (StringBuffer('HadithBookmarkRow(')
          ..write('id: $id, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('deviceId: $deviceId, ')
          ..write('userId: $userId, ')
          ..write('hadithKey: $hadithKey')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, updatedAt, deletedAt, deviceId, userId, hadithKey);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is HadithBookmarkRow &&
          other.id == this.id &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.deviceId == this.deviceId &&
          other.userId == this.userId &&
          other.hadithKey == this.hadithKey);
}

class HadithBookmarksCompanion extends UpdateCompanion<HadithBookmarkRow> {
  final Value<String> id;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<String> deviceId;
  final Value<String?> userId;
  final Value<String> hadithKey;
  final Value<int> rowid;
  const HadithBookmarksCompanion({
    this.id = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.deviceId = const Value.absent(),
    this.userId = const Value.absent(),
    this.hadithKey = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  HadithBookmarksCompanion.insert({
    required String id,
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    required String deviceId,
    this.userId = const Value.absent(),
    required String hadithKey,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       updatedAt = Value(updatedAt),
       deviceId = Value(deviceId),
       hadithKey = Value(hadithKey);
  static Insertable<HadithBookmarkRow> custom({
    Expression<String>? id,
    Expression<int>? updatedAt,
    Expression<int>? deletedAt,
    Expression<String>? deviceId,
    Expression<String>? userId,
    Expression<String>? hadithKey,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (deviceId != null) 'device_id': deviceId,
      if (userId != null) 'user_id': userId,
      if (hadithKey != null) 'hadith_key': hadithKey,
      if (rowid != null) 'rowid': rowid,
    });
  }

  HadithBookmarksCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<String>? deviceId,
    Value<String?>? userId,
    Value<String>? hadithKey,
    Value<int>? rowid,
  }) {
    return HadithBookmarksCompanion(
      id: id ?? this.id,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      deviceId: deviceId ?? this.deviceId,
      userId: userId ?? this.userId,
      hadithKey: hadithKey ?? this.hadithKey,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(
        $HadithBookmarksTable.$converterupdatedAt.toSql(updatedAt.value),
      );
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(
        $HadithBookmarksTable.$converterdeletedAtn.toSql(deletedAt.value),
      );
    }
    if (deviceId.present) {
      map['device_id'] = Variable<String>(deviceId.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (hadithKey.present) {
      map['hadith_key'] = Variable<String>(hadithKey.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('HadithBookmarksCompanion(')
          ..write('id: $id, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('deviceId: $deviceId, ')
          ..write('userId: $userId, ')
          ..write('hadithKey: $hadithKey, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TracksTable extends Tracks with TableInfo<$TracksTable, TrackRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TracksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _artistMeta = const VerificationMeta('artist');
  @override
  late final GeneratedColumn<String> artist = GeneratedColumn<String>(
    'artist',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _filePathMeta = const VerificationMeta(
    'filePath',
  );
  @override
  late final GeneratedColumn<String> filePath = GeneratedColumn<String>(
    'file_path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _durationMsMeta = const VerificationMeta(
    'durationMs',
  );
  @override
  late final GeneratedColumn<int> durationMs = GeneratedColumn<int>(
    'duration_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _surahNumberMeta = const VerificationMeta(
    'surahNumber',
  );
  @override
  late final GeneratedColumn<String> surahNumber = GeneratedColumn<String>(
    'surah_number',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _trackKeyMeta = const VerificationMeta(
    'trackKey',
  );
  @override
  late final GeneratedColumn<String> trackKey = GeneratedColumn<String>(
    'track_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    title,
    artist,
    type,
    filePath,
    durationMs,
    surahNumber,
    trackKey,
    source,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'tracks';
  @override
  VerificationContext validateIntegrity(
    Insertable<TrackRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('artist')) {
      context.handle(
        _artistMeta,
        artist.isAcceptableOrUnknown(data['artist']!, _artistMeta),
      );
    }
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('file_path')) {
      context.handle(
        _filePathMeta,
        filePath.isAcceptableOrUnknown(data['file_path']!, _filePathMeta),
      );
    } else if (isInserting) {
      context.missing(_filePathMeta);
    }
    if (data.containsKey('duration_ms')) {
      context.handle(
        _durationMsMeta,
        durationMs.isAcceptableOrUnknown(data['duration_ms']!, _durationMsMeta),
      );
    }
    if (data.containsKey('surah_number')) {
      context.handle(
        _surahNumberMeta,
        surahNumber.isAcceptableOrUnknown(
          data['surah_number']!,
          _surahNumberMeta,
        ),
      );
    }
    if (data.containsKey('track_key')) {
      context.handle(
        _trackKeyMeta,
        trackKey.isAcceptableOrUnknown(data['track_key']!, _trackKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_trackKeyMeta);
    }
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TrackRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TrackRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      artist: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}artist'],
      ),
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      filePath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}file_path'],
      )!,
      durationMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}duration_ms'],
      )!,
      surahNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}surah_number'],
      ),
      trackKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}track_key'],
      )!,
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      )!,
    );
  }

  @override
  $TracksTable createAlias(String alias) {
    return $TracksTable(attachedDatabase, alias);
  }
}

class TrackRow extends DataClass implements Insertable<TrackRow> {
  final int id;
  final String title;
  final String? artist;

  /// `TrackType` enum name: quran | adhkar | nasheed | whiteNoise.
  final String type;

  /// Absolute for scanned files; relative to the FileStore base for downloads.
  final String filePath;
  final int durationMs;
  final String? surahNumber;

  /// `lib:<path relative to library folder>` or `dl:<catalog file id>`.
  final String trackKey;

  /// `scanned` | `downloaded`.
  final String source;
  const TrackRow({
    required this.id,
    required this.title,
    this.artist,
    required this.type,
    required this.filePath,
    required this.durationMs,
    this.surahNumber,
    required this.trackKey,
    required this.source,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['title'] = Variable<String>(title);
    if (!nullToAbsent || artist != null) {
      map['artist'] = Variable<String>(artist);
    }
    map['type'] = Variable<String>(type);
    map['file_path'] = Variable<String>(filePath);
    map['duration_ms'] = Variable<int>(durationMs);
    if (!nullToAbsent || surahNumber != null) {
      map['surah_number'] = Variable<String>(surahNumber);
    }
    map['track_key'] = Variable<String>(trackKey);
    map['source'] = Variable<String>(source);
    return map;
  }

  TracksCompanion toCompanion(bool nullToAbsent) {
    return TracksCompanion(
      id: Value(id),
      title: Value(title),
      artist: artist == null && nullToAbsent
          ? const Value.absent()
          : Value(artist),
      type: Value(type),
      filePath: Value(filePath),
      durationMs: Value(durationMs),
      surahNumber: surahNumber == null && nullToAbsent
          ? const Value.absent()
          : Value(surahNumber),
      trackKey: Value(trackKey),
      source: Value(source),
    );
  }

  factory TrackRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TrackRow(
      id: serializer.fromJson<int>(json['id']),
      title: serializer.fromJson<String>(json['title']),
      artist: serializer.fromJson<String?>(json['artist']),
      type: serializer.fromJson<String>(json['type']),
      filePath: serializer.fromJson<String>(json['filePath']),
      durationMs: serializer.fromJson<int>(json['durationMs']),
      surahNumber: serializer.fromJson<String?>(json['surahNumber']),
      trackKey: serializer.fromJson<String>(json['trackKey']),
      source: serializer.fromJson<String>(json['source']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'title': serializer.toJson<String>(title),
      'artist': serializer.toJson<String?>(artist),
      'type': serializer.toJson<String>(type),
      'filePath': serializer.toJson<String>(filePath),
      'durationMs': serializer.toJson<int>(durationMs),
      'surahNumber': serializer.toJson<String?>(surahNumber),
      'trackKey': serializer.toJson<String>(trackKey),
      'source': serializer.toJson<String>(source),
    };
  }

  TrackRow copyWith({
    int? id,
    String? title,
    Value<String?> artist = const Value.absent(),
    String? type,
    String? filePath,
    int? durationMs,
    Value<String?> surahNumber = const Value.absent(),
    String? trackKey,
    String? source,
  }) => TrackRow(
    id: id ?? this.id,
    title: title ?? this.title,
    artist: artist.present ? artist.value : this.artist,
    type: type ?? this.type,
    filePath: filePath ?? this.filePath,
    durationMs: durationMs ?? this.durationMs,
    surahNumber: surahNumber.present ? surahNumber.value : this.surahNumber,
    trackKey: trackKey ?? this.trackKey,
    source: source ?? this.source,
  );
  TrackRow copyWithCompanion(TracksCompanion data) {
    return TrackRow(
      id: data.id.present ? data.id.value : this.id,
      title: data.title.present ? data.title.value : this.title,
      artist: data.artist.present ? data.artist.value : this.artist,
      type: data.type.present ? data.type.value : this.type,
      filePath: data.filePath.present ? data.filePath.value : this.filePath,
      durationMs: data.durationMs.present
          ? data.durationMs.value
          : this.durationMs,
      surahNumber: data.surahNumber.present
          ? data.surahNumber.value
          : this.surahNumber,
      trackKey: data.trackKey.present ? data.trackKey.value : this.trackKey,
      source: data.source.present ? data.source.value : this.source,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TrackRow(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('artist: $artist, ')
          ..write('type: $type, ')
          ..write('filePath: $filePath, ')
          ..write('durationMs: $durationMs, ')
          ..write('surahNumber: $surahNumber, ')
          ..write('trackKey: $trackKey, ')
          ..write('source: $source')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    title,
    artist,
    type,
    filePath,
    durationMs,
    surahNumber,
    trackKey,
    source,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TrackRow &&
          other.id == this.id &&
          other.title == this.title &&
          other.artist == this.artist &&
          other.type == this.type &&
          other.filePath == this.filePath &&
          other.durationMs == this.durationMs &&
          other.surahNumber == this.surahNumber &&
          other.trackKey == this.trackKey &&
          other.source == this.source);
}

class TracksCompanion extends UpdateCompanion<TrackRow> {
  final Value<int> id;
  final Value<String> title;
  final Value<String?> artist;
  final Value<String> type;
  final Value<String> filePath;
  final Value<int> durationMs;
  final Value<String?> surahNumber;
  final Value<String> trackKey;
  final Value<String> source;
  const TracksCompanion({
    this.id = const Value.absent(),
    this.title = const Value.absent(),
    this.artist = const Value.absent(),
    this.type = const Value.absent(),
    this.filePath = const Value.absent(),
    this.durationMs = const Value.absent(),
    this.surahNumber = const Value.absent(),
    this.trackKey = const Value.absent(),
    this.source = const Value.absent(),
  });
  TracksCompanion.insert({
    this.id = const Value.absent(),
    required String title,
    this.artist = const Value.absent(),
    required String type,
    required String filePath,
    this.durationMs = const Value.absent(),
    this.surahNumber = const Value.absent(),
    required String trackKey,
    required String source,
  }) : title = Value(title),
       type = Value(type),
       filePath = Value(filePath),
       trackKey = Value(trackKey),
       source = Value(source);
  static Insertable<TrackRow> custom({
    Expression<int>? id,
    Expression<String>? title,
    Expression<String>? artist,
    Expression<String>? type,
    Expression<String>? filePath,
    Expression<int>? durationMs,
    Expression<String>? surahNumber,
    Expression<String>? trackKey,
    Expression<String>? source,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (title != null) 'title': title,
      if (artist != null) 'artist': artist,
      if (type != null) 'type': type,
      if (filePath != null) 'file_path': filePath,
      if (durationMs != null) 'duration_ms': durationMs,
      if (surahNumber != null) 'surah_number': surahNumber,
      if (trackKey != null) 'track_key': trackKey,
      if (source != null) 'source': source,
    });
  }

  TracksCompanion copyWith({
    Value<int>? id,
    Value<String>? title,
    Value<String?>? artist,
    Value<String>? type,
    Value<String>? filePath,
    Value<int>? durationMs,
    Value<String?>? surahNumber,
    Value<String>? trackKey,
    Value<String>? source,
  }) {
    return TracksCompanion(
      id: id ?? this.id,
      title: title ?? this.title,
      artist: artist ?? this.artist,
      type: type ?? this.type,
      filePath: filePath ?? this.filePath,
      durationMs: durationMs ?? this.durationMs,
      surahNumber: surahNumber ?? this.surahNumber,
      trackKey: trackKey ?? this.trackKey,
      source: source ?? this.source,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (artist.present) {
      map['artist'] = Variable<String>(artist.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (filePath.present) {
      map['file_path'] = Variable<String>(filePath.value);
    }
    if (durationMs.present) {
      map['duration_ms'] = Variable<int>(durationMs.value);
    }
    if (surahNumber.present) {
      map['surah_number'] = Variable<String>(surahNumber.value);
    }
    if (trackKey.present) {
      map['track_key'] = Variable<String>(trackKey.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TracksCompanion(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('artist: $artist, ')
          ..write('type: $type, ')
          ..write('filePath: $filePath, ')
          ..write('durationMs: $durationMs, ')
          ..write('surahNumber: $surahNumber, ')
          ..write('trackKey: $trackKey, ')
          ..write('source: $source')
          ..write(')'))
        .toString();
  }
}

class $DownloadItemsTable extends DownloadItems
    with TableInfo<$DownloadItemsTable, DownloadItemRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DownloadItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _fileIdMeta = const VerificationMeta('fileId');
  @override
  late final GeneratedColumn<String> fileId = GeneratedColumn<String>(
    'file_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _packIdMeta = const VerificationMeta('packId');
  @override
  late final GeneratedColumn<String> packId = GeneratedColumn<String>(
    'pack_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _urlMeta = const VerificationMeta('url');
  @override
  late final GeneratedColumn<String> url = GeneratedColumn<String>(
    'url',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _relativePathMeta = const VerificationMeta(
    'relativePath',
  );
  @override
  late final GeneratedColumn<String> relativePath = GeneratedColumn<String>(
    'relative_path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bytesTotalMeta = const VerificationMeta(
    'bytesTotal',
  );
  @override
  late final GeneratedColumn<int> bytesTotal = GeneratedColumn<int>(
    'bytes_total',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _bytesDoneMeta = const VerificationMeta(
    'bytesDone',
  );
  @override
  late final GeneratedColumn<int> bytesDone = GeneratedColumn<int>(
    'bytes_done',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _errorMeta = const VerificationMeta('error');
  @override
  late final GeneratedColumn<String> error = GeneratedColumn<String>(
    'error',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _checksumMeta = const VerificationMeta(
    'checksum',
  );
  @override
  late final GeneratedColumn<String> checksum = GeneratedColumn<String>(
    'checksum',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    fileId,
    packId,
    url,
    relativePath,
    bytesTotal,
    bytesDone,
    status,
    error,
    checksum,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'download_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<DownloadItemRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('file_id')) {
      context.handle(
        _fileIdMeta,
        fileId.isAcceptableOrUnknown(data['file_id']!, _fileIdMeta),
      );
    } else if (isInserting) {
      context.missing(_fileIdMeta);
    }
    if (data.containsKey('pack_id')) {
      context.handle(
        _packIdMeta,
        packId.isAcceptableOrUnknown(data['pack_id']!, _packIdMeta),
      );
    } else if (isInserting) {
      context.missing(_packIdMeta);
    }
    if (data.containsKey('url')) {
      context.handle(
        _urlMeta,
        url.isAcceptableOrUnknown(data['url']!, _urlMeta),
      );
    } else if (isInserting) {
      context.missing(_urlMeta);
    }
    if (data.containsKey('relative_path')) {
      context.handle(
        _relativePathMeta,
        relativePath.isAcceptableOrUnknown(
          data['relative_path']!,
          _relativePathMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_relativePathMeta);
    }
    if (data.containsKey('bytes_total')) {
      context.handle(
        _bytesTotalMeta,
        bytesTotal.isAcceptableOrUnknown(data['bytes_total']!, _bytesTotalMeta),
      );
    }
    if (data.containsKey('bytes_done')) {
      context.handle(
        _bytesDoneMeta,
        bytesDone.isAcceptableOrUnknown(data['bytes_done']!, _bytesDoneMeta),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('error')) {
      context.handle(
        _errorMeta,
        error.isAcceptableOrUnknown(data['error']!, _errorMeta),
      );
    }
    if (data.containsKey('checksum')) {
      context.handle(
        _checksumMeta,
        checksum.isAcceptableOrUnknown(data['checksum']!, _checksumMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {fileId};
  @override
  DownloadItemRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DownloadItemRow(
      fileId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}file_id'],
      )!,
      packId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pack_id'],
      )!,
      url: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}url'],
      )!,
      relativePath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}relative_path'],
      )!,
      bytesTotal: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}bytes_total'],
      ),
      bytesDone: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}bytes_done'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      error: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}error'],
      ),
      checksum: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}checksum'],
      ),
    );
  }

  @override
  $DownloadItemsTable createAlias(String alias) {
    return $DownloadItemsTable(attachedDatabase, alias);
  }
}

class DownloadItemRow extends DataClass implements Insertable<DownloadItemRow> {
  /// Catalog file id.
  final String fileId;
  final String packId;
  final String url;

  /// Relative to the FileStore base directory.
  final String relativePath;
  final int? bytesTotal;
  final int bytesDone;

  /// queued | running | paused | done | failed.
  final String status;
  final String? error;
  final String? checksum;
  const DownloadItemRow({
    required this.fileId,
    required this.packId,
    required this.url,
    required this.relativePath,
    this.bytesTotal,
    required this.bytesDone,
    required this.status,
    this.error,
    this.checksum,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['file_id'] = Variable<String>(fileId);
    map['pack_id'] = Variable<String>(packId);
    map['url'] = Variable<String>(url);
    map['relative_path'] = Variable<String>(relativePath);
    if (!nullToAbsent || bytesTotal != null) {
      map['bytes_total'] = Variable<int>(bytesTotal);
    }
    map['bytes_done'] = Variable<int>(bytesDone);
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || error != null) {
      map['error'] = Variable<String>(error);
    }
    if (!nullToAbsent || checksum != null) {
      map['checksum'] = Variable<String>(checksum);
    }
    return map;
  }

  DownloadItemsCompanion toCompanion(bool nullToAbsent) {
    return DownloadItemsCompanion(
      fileId: Value(fileId),
      packId: Value(packId),
      url: Value(url),
      relativePath: Value(relativePath),
      bytesTotal: bytesTotal == null && nullToAbsent
          ? const Value.absent()
          : Value(bytesTotal),
      bytesDone: Value(bytesDone),
      status: Value(status),
      error: error == null && nullToAbsent
          ? const Value.absent()
          : Value(error),
      checksum: checksum == null && nullToAbsent
          ? const Value.absent()
          : Value(checksum),
    );
  }

  factory DownloadItemRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DownloadItemRow(
      fileId: serializer.fromJson<String>(json['fileId']),
      packId: serializer.fromJson<String>(json['packId']),
      url: serializer.fromJson<String>(json['url']),
      relativePath: serializer.fromJson<String>(json['relativePath']),
      bytesTotal: serializer.fromJson<int?>(json['bytesTotal']),
      bytesDone: serializer.fromJson<int>(json['bytesDone']),
      status: serializer.fromJson<String>(json['status']),
      error: serializer.fromJson<String?>(json['error']),
      checksum: serializer.fromJson<String?>(json['checksum']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'fileId': serializer.toJson<String>(fileId),
      'packId': serializer.toJson<String>(packId),
      'url': serializer.toJson<String>(url),
      'relativePath': serializer.toJson<String>(relativePath),
      'bytesTotal': serializer.toJson<int?>(bytesTotal),
      'bytesDone': serializer.toJson<int>(bytesDone),
      'status': serializer.toJson<String>(status),
      'error': serializer.toJson<String?>(error),
      'checksum': serializer.toJson<String?>(checksum),
    };
  }

  DownloadItemRow copyWith({
    String? fileId,
    String? packId,
    String? url,
    String? relativePath,
    Value<int?> bytesTotal = const Value.absent(),
    int? bytesDone,
    String? status,
    Value<String?> error = const Value.absent(),
    Value<String?> checksum = const Value.absent(),
  }) => DownloadItemRow(
    fileId: fileId ?? this.fileId,
    packId: packId ?? this.packId,
    url: url ?? this.url,
    relativePath: relativePath ?? this.relativePath,
    bytesTotal: bytesTotal.present ? bytesTotal.value : this.bytesTotal,
    bytesDone: bytesDone ?? this.bytesDone,
    status: status ?? this.status,
    error: error.present ? error.value : this.error,
    checksum: checksum.present ? checksum.value : this.checksum,
  );
  DownloadItemRow copyWithCompanion(DownloadItemsCompanion data) {
    return DownloadItemRow(
      fileId: data.fileId.present ? data.fileId.value : this.fileId,
      packId: data.packId.present ? data.packId.value : this.packId,
      url: data.url.present ? data.url.value : this.url,
      relativePath: data.relativePath.present
          ? data.relativePath.value
          : this.relativePath,
      bytesTotal: data.bytesTotal.present
          ? data.bytesTotal.value
          : this.bytesTotal,
      bytesDone: data.bytesDone.present ? data.bytesDone.value : this.bytesDone,
      status: data.status.present ? data.status.value : this.status,
      error: data.error.present ? data.error.value : this.error,
      checksum: data.checksum.present ? data.checksum.value : this.checksum,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DownloadItemRow(')
          ..write('fileId: $fileId, ')
          ..write('packId: $packId, ')
          ..write('url: $url, ')
          ..write('relativePath: $relativePath, ')
          ..write('bytesTotal: $bytesTotal, ')
          ..write('bytesDone: $bytesDone, ')
          ..write('status: $status, ')
          ..write('error: $error, ')
          ..write('checksum: $checksum')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    fileId,
    packId,
    url,
    relativePath,
    bytesTotal,
    bytesDone,
    status,
    error,
    checksum,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DownloadItemRow &&
          other.fileId == this.fileId &&
          other.packId == this.packId &&
          other.url == this.url &&
          other.relativePath == this.relativePath &&
          other.bytesTotal == this.bytesTotal &&
          other.bytesDone == this.bytesDone &&
          other.status == this.status &&
          other.error == this.error &&
          other.checksum == this.checksum);
}

class DownloadItemsCompanion extends UpdateCompanion<DownloadItemRow> {
  final Value<String> fileId;
  final Value<String> packId;
  final Value<String> url;
  final Value<String> relativePath;
  final Value<int?> bytesTotal;
  final Value<int> bytesDone;
  final Value<String> status;
  final Value<String?> error;
  final Value<String?> checksum;
  final Value<int> rowid;
  const DownloadItemsCompanion({
    this.fileId = const Value.absent(),
    this.packId = const Value.absent(),
    this.url = const Value.absent(),
    this.relativePath = const Value.absent(),
    this.bytesTotal = const Value.absent(),
    this.bytesDone = const Value.absent(),
    this.status = const Value.absent(),
    this.error = const Value.absent(),
    this.checksum = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DownloadItemsCompanion.insert({
    required String fileId,
    required String packId,
    required String url,
    required String relativePath,
    this.bytesTotal = const Value.absent(),
    this.bytesDone = const Value.absent(),
    required String status,
    this.error = const Value.absent(),
    this.checksum = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : fileId = Value(fileId),
       packId = Value(packId),
       url = Value(url),
       relativePath = Value(relativePath),
       status = Value(status);
  static Insertable<DownloadItemRow> custom({
    Expression<String>? fileId,
    Expression<String>? packId,
    Expression<String>? url,
    Expression<String>? relativePath,
    Expression<int>? bytesTotal,
    Expression<int>? bytesDone,
    Expression<String>? status,
    Expression<String>? error,
    Expression<String>? checksum,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (fileId != null) 'file_id': fileId,
      if (packId != null) 'pack_id': packId,
      if (url != null) 'url': url,
      if (relativePath != null) 'relative_path': relativePath,
      if (bytesTotal != null) 'bytes_total': bytesTotal,
      if (bytesDone != null) 'bytes_done': bytesDone,
      if (status != null) 'status': status,
      if (error != null) 'error': error,
      if (checksum != null) 'checksum': checksum,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DownloadItemsCompanion copyWith({
    Value<String>? fileId,
    Value<String>? packId,
    Value<String>? url,
    Value<String>? relativePath,
    Value<int?>? bytesTotal,
    Value<int>? bytesDone,
    Value<String>? status,
    Value<String?>? error,
    Value<String?>? checksum,
    Value<int>? rowid,
  }) {
    return DownloadItemsCompanion(
      fileId: fileId ?? this.fileId,
      packId: packId ?? this.packId,
      url: url ?? this.url,
      relativePath: relativePath ?? this.relativePath,
      bytesTotal: bytesTotal ?? this.bytesTotal,
      bytesDone: bytesDone ?? this.bytesDone,
      status: status ?? this.status,
      error: error ?? this.error,
      checksum: checksum ?? this.checksum,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (fileId.present) {
      map['file_id'] = Variable<String>(fileId.value);
    }
    if (packId.present) {
      map['pack_id'] = Variable<String>(packId.value);
    }
    if (url.present) {
      map['url'] = Variable<String>(url.value);
    }
    if (relativePath.present) {
      map['relative_path'] = Variable<String>(relativePath.value);
    }
    if (bytesTotal.present) {
      map['bytes_total'] = Variable<int>(bytesTotal.value);
    }
    if (bytesDone.present) {
      map['bytes_done'] = Variable<int>(bytesDone.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (error.present) {
      map['error'] = Variable<String>(error.value);
    }
    if (checksum.present) {
      map['checksum'] = Variable<String>(checksum.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DownloadItemsCompanion(')
          ..write('fileId: $fileId, ')
          ..write('packId: $packId, ')
          ..write('url: $url, ')
          ..write('relativePath: $relativePath, ')
          ..write('bytesTotal: $bytesTotal, ')
          ..write('bytesDone: $bytesDone, ')
          ..write('status: $status, ')
          ..write('error: $error, ')
          ..write('checksum: $checksum, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DeviceSettingsTable extends DeviceSettings
    with TableInfo<$DeviceSettingsTable, DeviceSettingRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DeviceSettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [key, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'device_settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<DeviceSettingRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  DeviceSettingRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DeviceSettingRow(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
    );
  }

  @override
  $DeviceSettingsTable createAlias(String alias) {
    return $DeviceSettingsTable(attachedDatabase, alias);
  }
}

class DeviceSettingRow extends DataClass
    implements Insertable<DeviceSettingRow> {
  final String key;
  final String value;
  const DeviceSettingRow({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  DeviceSettingsCompanion toCompanion(bool nullToAbsent) {
    return DeviceSettingsCompanion(key: Value(key), value: Value(value));
  }

  factory DeviceSettingRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DeviceSettingRow(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
    };
  }

  DeviceSettingRow copyWith({String? key, String? value}) =>
      DeviceSettingRow(key: key ?? this.key, value: value ?? this.value);
  DeviceSettingRow copyWithCompanion(DeviceSettingsCompanion data) {
    return DeviceSettingRow(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DeviceSettingRow(')
          ..write('key: $key, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DeviceSettingRow &&
          other.key == this.key &&
          other.value == this.value);
}

class DeviceSettingsCompanion extends UpdateCompanion<DeviceSettingRow> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const DeviceSettingsCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DeviceSettingsCompanion.insert({
    required String key,
    required String value,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value);
  static Insertable<DeviceSettingRow> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DeviceSettingsCompanion copyWith({
    Value<String>? key,
    Value<String>? value,
    Value<int>? rowid,
  }) {
    return DeviceSettingsCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DeviceSettingsCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final HadithSearch hadithSearch = HadithSearch(this);
  late final $HadithsTable hadiths = $HadithsTable(this);
  late final $HadithCollectionsTable hadithCollections =
      $HadithCollectionsTable(this);
  late final $ContentPacksTable contentPacks = $ContentPacksTable(this);
  late final $HadithCategoriesTable hadithCategories = $HadithCategoriesTable(
    this,
  );
  late final $HadithCategoryLinksTable hadithCategoryLinks =
      $HadithCategoryLinksTable(this);
  late final $QuranTranslationsTable quranTranslations =
      $QuranTranslationsTable(this);
  late final $TafsirEntriesTable tafsirEntries = $TafsirEntriesTable(this);
  late final $WordTranslationsTable wordTranslations = $WordTranslationsTable(
    this,
  );
  late final $QuranWordsTable quranWords = $QuranWordsTable(this);
  late final Index hadithsOrder = Index(
    'hadiths_order',
    'CREATE INDEX hadiths_order ON hadiths (collection_id, sort_order)',
  );
  late final Index quranTranslationsAyah = Index(
    'quran_translations_ayah',
    'CREATE INDEX quran_translations_ayah ON quran_translations (resource_id, surah, ayah)',
  );
  late final Index tafsirEntriesAyah = Index(
    'tafsir_entries_ayah',
    'CREATE INDEX tafsir_entries_ayah ON tafsir_entries (resource_id, surah, ayah_from)',
  );
  late final Index wordTranslationsWord = Index(
    'word_translations_word',
    'CREATE INDEX word_translations_word ON word_translations (resource_id, word_id)',
  );
  late final Index quranWordsAyah = Index(
    'quran_words_ayah',
    'CREATE INDEX quran_words_ayah ON quran_words (surah, ayah)',
  );
  late final AyahSearch ayahSearch = AyahSearch(this);
  late final $AyahsTable ayahs = $AyahsTable(this);
  late final $SurahsTable surahs = $SurahsTable(this);
  late final $BookmarksTable bookmarks = $BookmarksTable(this);
  late final $SettingsTable settings = $SettingsTable(this);
  late final $PlaylistsTable playlists = $PlaylistsTable(this);
  late final $PlaylistItemsTable playlistItems = $PlaylistItemsTable(this);
  late final $TrackStatesTable trackStates = $TrackStatesTable(this);
  late final $ReadingSessionsTable readingSessions = $ReadingSessionsTable(
    this,
  );
  late final $HadithBookmarksTable hadithBookmarks = $HadithBookmarksTable(
    this,
  );
  late final $TracksTable tracks = $TracksTable(this);
  late final $DownloadItemsTable downloadItems = $DownloadItemsTable(this);
  late final $DeviceSettingsTable deviceSettings = $DeviceSettingsTable(this);
  late final Index playlistItemsOrder = Index(
    'playlist_items_order',
    'CREATE INDEX playlist_items_order ON playlist_items (playlist_id, position)',
  );
  Selectable<SearchHadithsResult> searchHadiths(String query, int limit) {
    return customSelect(
      'SELECT h.id, h.collection_id, h.hadith_key, h.number, h.title, h.title_arabic, h.text_arabic, h.text_english, c.title AS collection_title FROM hadith_search AS f INNER JOIN hadiths AS h ON h.id = f."rowid" INNER JOIN hadith_collections AS c ON c.id = h.collection_id WHERE hadith_search MATCH ?1 ORDER BY bm25(hadith_search), h.collection_id, h.sort_order LIMIT ?2',
      variables: [Variable<String>(query), Variable<int>(limit)],
      readsFrom: {hadiths, hadithCollections, hadithSearch},
    ).map(
      (QueryRow row) => SearchHadithsResult(
        id: row.read<int>('id'),
        collectionId: row.read<String>('collection_id'),
        hadithKey: row.read<String>('hadith_key'),
        number: row.read<String>('number'),
        title: row.readNullable<String>('title'),
        titleArabic: row.readNullable<String>('title_arabic'),
        textArabic: row.readNullable<String>('text_arabic'),
        textEnglish: row.readNullable<String>('text_english'),
        collectionTitle: row.read<String>('collection_title'),
      ),
    );
  }

  Selectable<SearchAyahsResult> searchAyahs(String query, int limit) {
    return customSelect(
      'SELECT a.surah_number, a.ayah_number, a.arabic_text, a.translation, s.english_name, s.name AS surah_name FROM ayah_search AS f INNER JOIN ayahs AS a ON a.surah_number = f."rowid" / 1000 AND a.ayah_number = f."rowid" % 1000 INNER JOIN surahs AS s ON s.number = a.surah_number WHERE ayah_search MATCH ?1 ORDER BY bm25(ayah_search), a.surah_number, a.ayah_number LIMIT ?2',
      variables: [Variable<String>(query), Variable<int>(limit)],
      readsFrom: {ayahs, surahs, ayahSearch},
    ).map(
      (QueryRow row) => SearchAyahsResult(
        surahNumber: row.read<int>('surah_number'),
        ayahNumber: row.read<int>('ayah_number'),
        arabicText: row.read<String>('arabic_text'),
        translation: row.readNullable<String>('translation'),
        englishName: row.read<String>('english_name'),
        surahName: row.read<String>('surah_name'),
      ),
    );
  }

  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    hadithSearch,
    hadiths,
    hadithCollections,
    contentPacks,
    hadithCategories,
    hadithCategoryLinks,
    quranTranslations,
    tafsirEntries,
    wordTranslations,
    quranWords,
    hadithsOrder,
    quranTranslationsAyah,
    tafsirEntriesAyah,
    wordTranslationsWord,
    quranWordsAyah,
    ayahSearch,
    ayahs,
    surahs,
    bookmarks,
    settings,
    playlists,
    playlistItems,
    trackStates,
    readingSessions,
    hadithBookmarks,
    tracks,
    downloadItems,
    deviceSettings,
    playlistItemsOrder,
  ];
}

typedef $HadithSearchCreateCompanionBuilder =
    HadithSearchCompanion Function({
      required String arabic,
      required String english,
      Value<int> rowid,
    });
typedef $HadithSearchUpdateCompanionBuilder =
    HadithSearchCompanion Function({
      Value<String> arabic,
      Value<String> english,
      Value<int> rowid,
    });

class $HadithSearchFilterComposer
    extends Composer<_$AppDatabase, HadithSearch> {
  $HadithSearchFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get arabic => $composableBuilder(
    column: $table.arabic,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get english => $composableBuilder(
    column: $table.english,
    builder: (column) => ColumnFilters(column),
  );
}

class $HadithSearchOrderingComposer
    extends Composer<_$AppDatabase, HadithSearch> {
  $HadithSearchOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get arabic => $composableBuilder(
    column: $table.arabic,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get english => $composableBuilder(
    column: $table.english,
    builder: (column) => ColumnOrderings(column),
  );
}

class $HadithSearchAnnotationComposer
    extends Composer<_$AppDatabase, HadithSearch> {
  $HadithSearchAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get arabic =>
      $composableBuilder(column: $table.arabic, builder: (column) => column);

  GeneratedColumn<String> get english =>
      $composableBuilder(column: $table.english, builder: (column) => column);
}

class $HadithSearchTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          HadithSearch,
          HadithSearchData,
          $HadithSearchFilterComposer,
          $HadithSearchOrderingComposer,
          $HadithSearchAnnotationComposer,
          $HadithSearchCreateCompanionBuilder,
          $HadithSearchUpdateCompanionBuilder,
          (
            HadithSearchData,
            BaseReferences<_$AppDatabase, HadithSearch, HadithSearchData>,
          ),
          HadithSearchData,
          PrefetchHooks Function()
        > {
  $HadithSearchTableManager(_$AppDatabase db, HadithSearch table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $HadithSearchFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $HadithSearchOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $HadithSearchAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> arabic = const Value.absent(),
                Value<String> english = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => HadithSearchCompanion(
                arabic: arabic,
                english: english,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String arabic,
                required String english,
                Value<int> rowid = const Value.absent(),
              }) => HadithSearchCompanion.insert(
                arabic: arabic,
                english: english,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $HadithSearchProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      HadithSearch,
      HadithSearchData,
      $HadithSearchFilterComposer,
      $HadithSearchOrderingComposer,
      $HadithSearchAnnotationComposer,
      $HadithSearchCreateCompanionBuilder,
      $HadithSearchUpdateCompanionBuilder,
      (
        HadithSearchData,
        BaseReferences<_$AppDatabase, HadithSearch, HadithSearchData>,
      ),
      HadithSearchData,
      PrefetchHooks Function()
    >;
typedef $$HadithsTableCreateCompanionBuilder =
    HadithsCompanion Function({
      Value<int> id,
      required String collectionId,
      required String hadithKey,
      required String number,
      required int sortOrder,
      Value<int?> sectionId,
      Value<String?> title,
      Value<String?> titleArabic,
      Value<String?> textArabic,
      Value<String?> textEnglish,
      Value<String?> explanation,
      Value<String?> explanationArabic,
      Value<String?> benefits,
      Value<String?> benefitsArabic,
      Value<String?> grade,
      Value<String?> gradeArabic,
      Value<String?> gradesJson,
      Value<String?> takhrij,
      Value<String?> takhrijArabic,
      Value<String?> link,
    });
typedef $$HadithsTableUpdateCompanionBuilder =
    HadithsCompanion Function({
      Value<int> id,
      Value<String> collectionId,
      Value<String> hadithKey,
      Value<String> number,
      Value<int> sortOrder,
      Value<int?> sectionId,
      Value<String?> title,
      Value<String?> titleArabic,
      Value<String?> textArabic,
      Value<String?> textEnglish,
      Value<String?> explanation,
      Value<String?> explanationArabic,
      Value<String?> benefits,
      Value<String?> benefitsArabic,
      Value<String?> grade,
      Value<String?> gradeArabic,
      Value<String?> gradesJson,
      Value<String?> takhrij,
      Value<String?> takhrijArabic,
      Value<String?> link,
    });

class $$HadithsTableFilterComposer
    extends Composer<_$AppDatabase, $HadithsTable> {
  $$HadithsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get collectionId => $composableBuilder(
    column: $table.collectionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hadithKey => $composableBuilder(
    column: $table.hadithKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get number => $composableBuilder(
    column: $table.number,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sectionId => $composableBuilder(
    column: $table.sectionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get titleArabic => $composableBuilder(
    column: $table.titleArabic,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get textArabic => $composableBuilder(
    column: $table.textArabic,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get textEnglish => $composableBuilder(
    column: $table.textEnglish,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get explanation => $composableBuilder(
    column: $table.explanation,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get explanationArabic => $composableBuilder(
    column: $table.explanationArabic,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get benefits => $composableBuilder(
    column: $table.benefits,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get benefitsArabic => $composableBuilder(
    column: $table.benefitsArabic,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get grade => $composableBuilder(
    column: $table.grade,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get gradeArabic => $composableBuilder(
    column: $table.gradeArabic,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get gradesJson => $composableBuilder(
    column: $table.gradesJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get takhrij => $composableBuilder(
    column: $table.takhrij,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get takhrijArabic => $composableBuilder(
    column: $table.takhrijArabic,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get link => $composableBuilder(
    column: $table.link,
    builder: (column) => ColumnFilters(column),
  );
}

class $$HadithsTableOrderingComposer
    extends Composer<_$AppDatabase, $HadithsTable> {
  $$HadithsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get collectionId => $composableBuilder(
    column: $table.collectionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hadithKey => $composableBuilder(
    column: $table.hadithKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get number => $composableBuilder(
    column: $table.number,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sectionId => $composableBuilder(
    column: $table.sectionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get titleArabic => $composableBuilder(
    column: $table.titleArabic,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get textArabic => $composableBuilder(
    column: $table.textArabic,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get textEnglish => $composableBuilder(
    column: $table.textEnglish,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get explanation => $composableBuilder(
    column: $table.explanation,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get explanationArabic => $composableBuilder(
    column: $table.explanationArabic,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get benefits => $composableBuilder(
    column: $table.benefits,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get benefitsArabic => $composableBuilder(
    column: $table.benefitsArabic,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get grade => $composableBuilder(
    column: $table.grade,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get gradeArabic => $composableBuilder(
    column: $table.gradeArabic,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get gradesJson => $composableBuilder(
    column: $table.gradesJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get takhrij => $composableBuilder(
    column: $table.takhrij,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get takhrijArabic => $composableBuilder(
    column: $table.takhrijArabic,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get link => $composableBuilder(
    column: $table.link,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$HadithsTableAnnotationComposer
    extends Composer<_$AppDatabase, $HadithsTable> {
  $$HadithsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get collectionId => $composableBuilder(
    column: $table.collectionId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get hadithKey =>
      $composableBuilder(column: $table.hadithKey, builder: (column) => column);

  GeneratedColumn<String> get number =>
      $composableBuilder(column: $table.number, builder: (column) => column);

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  GeneratedColumn<int> get sectionId =>
      $composableBuilder(column: $table.sectionId, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get titleArabic => $composableBuilder(
    column: $table.titleArabic,
    builder: (column) => column,
  );

  GeneratedColumn<String> get textArabic => $composableBuilder(
    column: $table.textArabic,
    builder: (column) => column,
  );

  GeneratedColumn<String> get textEnglish => $composableBuilder(
    column: $table.textEnglish,
    builder: (column) => column,
  );

  GeneratedColumn<String> get explanation => $composableBuilder(
    column: $table.explanation,
    builder: (column) => column,
  );

  GeneratedColumn<String> get explanationArabic => $composableBuilder(
    column: $table.explanationArabic,
    builder: (column) => column,
  );

  GeneratedColumn<String> get benefits =>
      $composableBuilder(column: $table.benefits, builder: (column) => column);

  GeneratedColumn<String> get benefitsArabic => $composableBuilder(
    column: $table.benefitsArabic,
    builder: (column) => column,
  );

  GeneratedColumn<String> get grade =>
      $composableBuilder(column: $table.grade, builder: (column) => column);

  GeneratedColumn<String> get gradeArabic => $composableBuilder(
    column: $table.gradeArabic,
    builder: (column) => column,
  );

  GeneratedColumn<String> get gradesJson => $composableBuilder(
    column: $table.gradesJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get takhrij =>
      $composableBuilder(column: $table.takhrij, builder: (column) => column);

  GeneratedColumn<String> get takhrijArabic => $composableBuilder(
    column: $table.takhrijArabic,
    builder: (column) => column,
  );

  GeneratedColumn<String> get link =>
      $composableBuilder(column: $table.link, builder: (column) => column);
}

class $$HadithsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $HadithsTable,
          HadithRow,
          $$HadithsTableFilterComposer,
          $$HadithsTableOrderingComposer,
          $$HadithsTableAnnotationComposer,
          $$HadithsTableCreateCompanionBuilder,
          $$HadithsTableUpdateCompanionBuilder,
          (HadithRow, BaseReferences<_$AppDatabase, $HadithsTable, HadithRow>),
          HadithRow,
          PrefetchHooks Function()
        > {
  $$HadithsTableTableManager(_$AppDatabase db, $HadithsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$HadithsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$HadithsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$HadithsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> collectionId = const Value.absent(),
                Value<String> hadithKey = const Value.absent(),
                Value<String> number = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<int?> sectionId = const Value.absent(),
                Value<String?> title = const Value.absent(),
                Value<String?> titleArabic = const Value.absent(),
                Value<String?> textArabic = const Value.absent(),
                Value<String?> textEnglish = const Value.absent(),
                Value<String?> explanation = const Value.absent(),
                Value<String?> explanationArabic = const Value.absent(),
                Value<String?> benefits = const Value.absent(),
                Value<String?> benefitsArabic = const Value.absent(),
                Value<String?> grade = const Value.absent(),
                Value<String?> gradeArabic = const Value.absent(),
                Value<String?> gradesJson = const Value.absent(),
                Value<String?> takhrij = const Value.absent(),
                Value<String?> takhrijArabic = const Value.absent(),
                Value<String?> link = const Value.absent(),
              }) => HadithsCompanion(
                id: id,
                collectionId: collectionId,
                hadithKey: hadithKey,
                number: number,
                sortOrder: sortOrder,
                sectionId: sectionId,
                title: title,
                titleArabic: titleArabic,
                textArabic: textArabic,
                textEnglish: textEnglish,
                explanation: explanation,
                explanationArabic: explanationArabic,
                benefits: benefits,
                benefitsArabic: benefitsArabic,
                grade: grade,
                gradeArabic: gradeArabic,
                gradesJson: gradesJson,
                takhrij: takhrij,
                takhrijArabic: takhrijArabic,
                link: link,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String collectionId,
                required String hadithKey,
                required String number,
                required int sortOrder,
                Value<int?> sectionId = const Value.absent(),
                Value<String?> title = const Value.absent(),
                Value<String?> titleArabic = const Value.absent(),
                Value<String?> textArabic = const Value.absent(),
                Value<String?> textEnglish = const Value.absent(),
                Value<String?> explanation = const Value.absent(),
                Value<String?> explanationArabic = const Value.absent(),
                Value<String?> benefits = const Value.absent(),
                Value<String?> benefitsArabic = const Value.absent(),
                Value<String?> grade = const Value.absent(),
                Value<String?> gradeArabic = const Value.absent(),
                Value<String?> gradesJson = const Value.absent(),
                Value<String?> takhrij = const Value.absent(),
                Value<String?> takhrijArabic = const Value.absent(),
                Value<String?> link = const Value.absent(),
              }) => HadithsCompanion.insert(
                id: id,
                collectionId: collectionId,
                hadithKey: hadithKey,
                number: number,
                sortOrder: sortOrder,
                sectionId: sectionId,
                title: title,
                titleArabic: titleArabic,
                textArabic: textArabic,
                textEnglish: textEnglish,
                explanation: explanation,
                explanationArabic: explanationArabic,
                benefits: benefits,
                benefitsArabic: benefitsArabic,
                grade: grade,
                gradeArabic: gradeArabic,
                gradesJson: gradesJson,
                takhrij: takhrij,
                takhrijArabic: takhrijArabic,
                link: link,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$HadithsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $HadithsTable,
      HadithRow,
      $$HadithsTableFilterComposer,
      $$HadithsTableOrderingComposer,
      $$HadithsTableAnnotationComposer,
      $$HadithsTableCreateCompanionBuilder,
      $$HadithsTableUpdateCompanionBuilder,
      (HadithRow, BaseReferences<_$AppDatabase, $HadithsTable, HadithRow>),
      HadithRow,
      PrefetchHooks Function()
    >;
typedef $$HadithCollectionsTableCreateCompanionBuilder =
    HadithCollectionsCompanion Function({
      required String id,
      required String title,
      Value<String?> titleArabic,
      required String language,
      Value<int> rowid,
    });
typedef $$HadithCollectionsTableUpdateCompanionBuilder =
    HadithCollectionsCompanion Function({
      Value<String> id,
      Value<String> title,
      Value<String?> titleArabic,
      Value<String> language,
      Value<int> rowid,
    });

class $$HadithCollectionsTableFilterComposer
    extends Composer<_$AppDatabase, $HadithCollectionsTable> {
  $$HadithCollectionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get titleArabic => $composableBuilder(
    column: $table.titleArabic,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get language => $composableBuilder(
    column: $table.language,
    builder: (column) => ColumnFilters(column),
  );
}

class $$HadithCollectionsTableOrderingComposer
    extends Composer<_$AppDatabase, $HadithCollectionsTable> {
  $$HadithCollectionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get titleArabic => $composableBuilder(
    column: $table.titleArabic,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get language => $composableBuilder(
    column: $table.language,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$HadithCollectionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $HadithCollectionsTable> {
  $$HadithCollectionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get titleArabic => $composableBuilder(
    column: $table.titleArabic,
    builder: (column) => column,
  );

  GeneratedColumn<String> get language =>
      $composableBuilder(column: $table.language, builder: (column) => column);
}

class $$HadithCollectionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $HadithCollectionsTable,
          HadithCollectionRow,
          $$HadithCollectionsTableFilterComposer,
          $$HadithCollectionsTableOrderingComposer,
          $$HadithCollectionsTableAnnotationComposer,
          $$HadithCollectionsTableCreateCompanionBuilder,
          $$HadithCollectionsTableUpdateCompanionBuilder,
          (
            HadithCollectionRow,
            BaseReferences<
              _$AppDatabase,
              $HadithCollectionsTable,
              HadithCollectionRow
            >,
          ),
          HadithCollectionRow,
          PrefetchHooks Function()
        > {
  $$HadithCollectionsTableTableManager(
    _$AppDatabase db,
    $HadithCollectionsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$HadithCollectionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$HadithCollectionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$HadithCollectionsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String?> titleArabic = const Value.absent(),
                Value<String> language = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => HadithCollectionsCompanion(
                id: id,
                title: title,
                titleArabic: titleArabic,
                language: language,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String title,
                Value<String?> titleArabic = const Value.absent(),
                required String language,
                Value<int> rowid = const Value.absent(),
              }) => HadithCollectionsCompanion.insert(
                id: id,
                title: title,
                titleArabic: titleArabic,
                language: language,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$HadithCollectionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $HadithCollectionsTable,
      HadithCollectionRow,
      $$HadithCollectionsTableFilterComposer,
      $$HadithCollectionsTableOrderingComposer,
      $$HadithCollectionsTableAnnotationComposer,
      $$HadithCollectionsTableCreateCompanionBuilder,
      $$HadithCollectionsTableUpdateCompanionBuilder,
      (
        HadithCollectionRow,
        BaseReferences<
          _$AppDatabase,
          $HadithCollectionsTable,
          HadithCollectionRow
        >,
      ),
      HadithCollectionRow,
      PrefetchHooks Function()
    >;
typedef $$ContentPacksTableCreateCompanionBuilder =
    ContentPacksCompanion Function({
      required String id,
      required String kind,
      required String title,
      Value<String?> language,
      required String version,
      required String attribution,
      required String sourceUrl,
      Value<String?> updateCheckUrl,
      required DateTime installedAt,
      Value<DateTime?> checkedAt,
      Value<String?> latestVersion,
      Value<String?> syncToken,
      Value<int> rowid,
    });
typedef $$ContentPacksTableUpdateCompanionBuilder =
    ContentPacksCompanion Function({
      Value<String> id,
      Value<String> kind,
      Value<String> title,
      Value<String?> language,
      Value<String> version,
      Value<String> attribution,
      Value<String> sourceUrl,
      Value<String?> updateCheckUrl,
      Value<DateTime> installedAt,
      Value<DateTime?> checkedAt,
      Value<String?> latestVersion,
      Value<String?> syncToken,
      Value<int> rowid,
    });

class $$ContentPacksTableFilterComposer
    extends Composer<_$AppDatabase, $ContentPacksTable> {
  $$ContentPacksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get language => $composableBuilder(
    column: $table.language,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get attribution => $composableBuilder(
    column: $table.attribution,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceUrl => $composableBuilder(
    column: $table.sourceUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get updateCheckUrl => $composableBuilder(
    column: $table.updateCheckUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get installedAt =>
      $composableBuilder(
        column: $table.installedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<DateTime?, DateTime, int> get checkedAt =>
      $composableBuilder(
        column: $table.checkedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get latestVersion => $composableBuilder(
    column: $table.latestVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncToken => $composableBuilder(
    column: $table.syncToken,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ContentPacksTableOrderingComposer
    extends Composer<_$AppDatabase, $ContentPacksTable> {
  $$ContentPacksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get language => $composableBuilder(
    column: $table.language,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get attribution => $composableBuilder(
    column: $table.attribution,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceUrl => $composableBuilder(
    column: $table.sourceUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get updateCheckUrl => $composableBuilder(
    column: $table.updateCheckUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get installedAt => $composableBuilder(
    column: $table.installedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get checkedAt => $composableBuilder(
    column: $table.checkedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get latestVersion => $composableBuilder(
    column: $table.latestVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncToken => $composableBuilder(
    column: $table.syncToken,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ContentPacksTableAnnotationComposer
    extends Composer<_$AppDatabase, $ContentPacksTable> {
  $$ContentPacksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get language =>
      $composableBuilder(column: $table.language, builder: (column) => column);

  GeneratedColumn<String> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<String> get attribution => $composableBuilder(
    column: $table.attribution,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sourceUrl =>
      $composableBuilder(column: $table.sourceUrl, builder: (column) => column);

  GeneratedColumn<String> get updateCheckUrl => $composableBuilder(
    column: $table.updateCheckUrl,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<DateTime, int> get installedAt =>
      $composableBuilder(
        column: $table.installedAt,
        builder: (column) => column,
      );

  GeneratedColumnWithTypeConverter<DateTime?, int> get checkedAt =>
      $composableBuilder(column: $table.checkedAt, builder: (column) => column);

  GeneratedColumn<String> get latestVersion => $composableBuilder(
    column: $table.latestVersion,
    builder: (column) => column,
  );

  GeneratedColumn<String> get syncToken =>
      $composableBuilder(column: $table.syncToken, builder: (column) => column);
}

class $$ContentPacksTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ContentPacksTable,
          ContentPackRow,
          $$ContentPacksTableFilterComposer,
          $$ContentPacksTableOrderingComposer,
          $$ContentPacksTableAnnotationComposer,
          $$ContentPacksTableCreateCompanionBuilder,
          $$ContentPacksTableUpdateCompanionBuilder,
          (
            ContentPackRow,
            BaseReferences<_$AppDatabase, $ContentPacksTable, ContentPackRow>,
          ),
          ContentPackRow,
          PrefetchHooks Function()
        > {
  $$ContentPacksTableTableManager(_$AppDatabase db, $ContentPacksTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ContentPacksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ContentPacksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ContentPacksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String?> language = const Value.absent(),
                Value<String> version = const Value.absent(),
                Value<String> attribution = const Value.absent(),
                Value<String> sourceUrl = const Value.absent(),
                Value<String?> updateCheckUrl = const Value.absent(),
                Value<DateTime> installedAt = const Value.absent(),
                Value<DateTime?> checkedAt = const Value.absent(),
                Value<String?> latestVersion = const Value.absent(),
                Value<String?> syncToken = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ContentPacksCompanion(
                id: id,
                kind: kind,
                title: title,
                language: language,
                version: version,
                attribution: attribution,
                sourceUrl: sourceUrl,
                updateCheckUrl: updateCheckUrl,
                installedAt: installedAt,
                checkedAt: checkedAt,
                latestVersion: latestVersion,
                syncToken: syncToken,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String kind,
                required String title,
                Value<String?> language = const Value.absent(),
                required String version,
                required String attribution,
                required String sourceUrl,
                Value<String?> updateCheckUrl = const Value.absent(),
                required DateTime installedAt,
                Value<DateTime?> checkedAt = const Value.absent(),
                Value<String?> latestVersion = const Value.absent(),
                Value<String?> syncToken = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ContentPacksCompanion.insert(
                id: id,
                kind: kind,
                title: title,
                language: language,
                version: version,
                attribution: attribution,
                sourceUrl: sourceUrl,
                updateCheckUrl: updateCheckUrl,
                installedAt: installedAt,
                checkedAt: checkedAt,
                latestVersion: latestVersion,
                syncToken: syncToken,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ContentPacksTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ContentPacksTable,
      ContentPackRow,
      $$ContentPacksTableFilterComposer,
      $$ContentPacksTableOrderingComposer,
      $$ContentPacksTableAnnotationComposer,
      $$ContentPacksTableCreateCompanionBuilder,
      $$ContentPacksTableUpdateCompanionBuilder,
      (
        ContentPackRow,
        BaseReferences<_$AppDatabase, $ContentPacksTable, ContentPackRow>,
      ),
      ContentPackRow,
      PrefetchHooks Function()
    >;
typedef $$HadithCategoriesTableCreateCompanionBuilder =
    HadithCategoriesCompanion Function({
      required String collectionId,
      required int id,
      Value<int?> parentId,
      required String title,
      Value<int> hadithCount,
      Value<int> sortOrder,
      Value<int> rowid,
    });
typedef $$HadithCategoriesTableUpdateCompanionBuilder =
    HadithCategoriesCompanion Function({
      Value<String> collectionId,
      Value<int> id,
      Value<int?> parentId,
      Value<String> title,
      Value<int> hadithCount,
      Value<int> sortOrder,
      Value<int> rowid,
    });

class $$HadithCategoriesTableFilterComposer
    extends Composer<_$AppDatabase, $HadithCategoriesTable> {
  $$HadithCategoriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get collectionId => $composableBuilder(
    column: $table.collectionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get parentId => $composableBuilder(
    column: $table.parentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get hadithCount => $composableBuilder(
    column: $table.hadithCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );
}

class $$HadithCategoriesTableOrderingComposer
    extends Composer<_$AppDatabase, $HadithCategoriesTable> {
  $$HadithCategoriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get collectionId => $composableBuilder(
    column: $table.collectionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get parentId => $composableBuilder(
    column: $table.parentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get hadithCount => $composableBuilder(
    column: $table.hadithCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$HadithCategoriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $HadithCategoriesTable> {
  $$HadithCategoriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get collectionId => $composableBuilder(
    column: $table.collectionId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get parentId =>
      $composableBuilder(column: $table.parentId, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<int> get hadithCount => $composableBuilder(
    column: $table.hadithCount,
    builder: (column) => column,
  );

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);
}

class $$HadithCategoriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $HadithCategoriesTable,
          HadithCategoryRow,
          $$HadithCategoriesTableFilterComposer,
          $$HadithCategoriesTableOrderingComposer,
          $$HadithCategoriesTableAnnotationComposer,
          $$HadithCategoriesTableCreateCompanionBuilder,
          $$HadithCategoriesTableUpdateCompanionBuilder,
          (
            HadithCategoryRow,
            BaseReferences<
              _$AppDatabase,
              $HadithCategoriesTable,
              HadithCategoryRow
            >,
          ),
          HadithCategoryRow,
          PrefetchHooks Function()
        > {
  $$HadithCategoriesTableTableManager(
    _$AppDatabase db,
    $HadithCategoriesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$HadithCategoriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$HadithCategoriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$HadithCategoriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> collectionId = const Value.absent(),
                Value<int> id = const Value.absent(),
                Value<int?> parentId = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<int> hadithCount = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => HadithCategoriesCompanion(
                collectionId: collectionId,
                id: id,
                parentId: parentId,
                title: title,
                hadithCount: hadithCount,
                sortOrder: sortOrder,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String collectionId,
                required int id,
                Value<int?> parentId = const Value.absent(),
                required String title,
                Value<int> hadithCount = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => HadithCategoriesCompanion.insert(
                collectionId: collectionId,
                id: id,
                parentId: parentId,
                title: title,
                hadithCount: hadithCount,
                sortOrder: sortOrder,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$HadithCategoriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $HadithCategoriesTable,
      HadithCategoryRow,
      $$HadithCategoriesTableFilterComposer,
      $$HadithCategoriesTableOrderingComposer,
      $$HadithCategoriesTableAnnotationComposer,
      $$HadithCategoriesTableCreateCompanionBuilder,
      $$HadithCategoriesTableUpdateCompanionBuilder,
      (
        HadithCategoryRow,
        BaseReferences<
          _$AppDatabase,
          $HadithCategoriesTable,
          HadithCategoryRow
        >,
      ),
      HadithCategoryRow,
      PrefetchHooks Function()
    >;
typedef $$HadithCategoryLinksTableCreateCompanionBuilder =
    HadithCategoryLinksCompanion Function({
      required String collectionId,
      required int categoryId,
      required String hadithKey,
      Value<int> rowid,
    });
typedef $$HadithCategoryLinksTableUpdateCompanionBuilder =
    HadithCategoryLinksCompanion Function({
      Value<String> collectionId,
      Value<int> categoryId,
      Value<String> hadithKey,
      Value<int> rowid,
    });

class $$HadithCategoryLinksTableFilterComposer
    extends Composer<_$AppDatabase, $HadithCategoryLinksTable> {
  $$HadithCategoryLinksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get collectionId => $composableBuilder(
    column: $table.collectionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hadithKey => $composableBuilder(
    column: $table.hadithKey,
    builder: (column) => ColumnFilters(column),
  );
}

class $$HadithCategoryLinksTableOrderingComposer
    extends Composer<_$AppDatabase, $HadithCategoryLinksTable> {
  $$HadithCategoryLinksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get collectionId => $composableBuilder(
    column: $table.collectionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hadithKey => $composableBuilder(
    column: $table.hadithKey,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$HadithCategoryLinksTableAnnotationComposer
    extends Composer<_$AppDatabase, $HadithCategoryLinksTable> {
  $$HadithCategoryLinksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get collectionId => $composableBuilder(
    column: $table.collectionId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get hadithKey =>
      $composableBuilder(column: $table.hadithKey, builder: (column) => column);
}

class $$HadithCategoryLinksTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $HadithCategoryLinksTable,
          HadithCategoryLinkRow,
          $$HadithCategoryLinksTableFilterComposer,
          $$HadithCategoryLinksTableOrderingComposer,
          $$HadithCategoryLinksTableAnnotationComposer,
          $$HadithCategoryLinksTableCreateCompanionBuilder,
          $$HadithCategoryLinksTableUpdateCompanionBuilder,
          (
            HadithCategoryLinkRow,
            BaseReferences<
              _$AppDatabase,
              $HadithCategoryLinksTable,
              HadithCategoryLinkRow
            >,
          ),
          HadithCategoryLinkRow,
          PrefetchHooks Function()
        > {
  $$HadithCategoryLinksTableTableManager(
    _$AppDatabase db,
    $HadithCategoryLinksTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$HadithCategoryLinksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$HadithCategoryLinksTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$HadithCategoryLinksTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> collectionId = const Value.absent(),
                Value<int> categoryId = const Value.absent(),
                Value<String> hadithKey = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => HadithCategoryLinksCompanion(
                collectionId: collectionId,
                categoryId: categoryId,
                hadithKey: hadithKey,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String collectionId,
                required int categoryId,
                required String hadithKey,
                Value<int> rowid = const Value.absent(),
              }) => HadithCategoryLinksCompanion.insert(
                collectionId: collectionId,
                categoryId: categoryId,
                hadithKey: hadithKey,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$HadithCategoryLinksTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $HadithCategoryLinksTable,
      HadithCategoryLinkRow,
      $$HadithCategoryLinksTableFilterComposer,
      $$HadithCategoryLinksTableOrderingComposer,
      $$HadithCategoryLinksTableAnnotationComposer,
      $$HadithCategoryLinksTableCreateCompanionBuilder,
      $$HadithCategoryLinksTableUpdateCompanionBuilder,
      (
        HadithCategoryLinkRow,
        BaseReferences<
          _$AppDatabase,
          $HadithCategoryLinksTable,
          HadithCategoryLinkRow
        >,
      ),
      HadithCategoryLinkRow,
      PrefetchHooks Function()
    >;
typedef $$QuranTranslationsTableCreateCompanionBuilder =
    QuranTranslationsCompanion Function({
      required int resourceId,
      required int recordId,
      required int surah,
      required int ayah,
      required String body,
      Value<String?> footnotesJson,
      Value<int> rowid,
    });
typedef $$QuranTranslationsTableUpdateCompanionBuilder =
    QuranTranslationsCompanion Function({
      Value<int> resourceId,
      Value<int> recordId,
      Value<int> surah,
      Value<int> ayah,
      Value<String> body,
      Value<String?> footnotesJson,
      Value<int> rowid,
    });

class $$QuranTranslationsTableFilterComposer
    extends Composer<_$AppDatabase, $QuranTranslationsTable> {
  $$QuranTranslationsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get resourceId => $composableBuilder(
    column: $table.resourceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get recordId => $composableBuilder(
    column: $table.recordId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get surah => $composableBuilder(
    column: $table.surah,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get ayah => $composableBuilder(
    column: $table.ayah,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get footnotesJson => $composableBuilder(
    column: $table.footnotesJson,
    builder: (column) => ColumnFilters(column),
  );
}

class $$QuranTranslationsTableOrderingComposer
    extends Composer<_$AppDatabase, $QuranTranslationsTable> {
  $$QuranTranslationsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get resourceId => $composableBuilder(
    column: $table.resourceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get recordId => $composableBuilder(
    column: $table.recordId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get surah => $composableBuilder(
    column: $table.surah,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get ayah => $composableBuilder(
    column: $table.ayah,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get footnotesJson => $composableBuilder(
    column: $table.footnotesJson,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$QuranTranslationsTableAnnotationComposer
    extends Composer<_$AppDatabase, $QuranTranslationsTable> {
  $$QuranTranslationsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get resourceId => $composableBuilder(
    column: $table.resourceId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get recordId =>
      $composableBuilder(column: $table.recordId, builder: (column) => column);

  GeneratedColumn<int> get surah =>
      $composableBuilder(column: $table.surah, builder: (column) => column);

  GeneratedColumn<int> get ayah =>
      $composableBuilder(column: $table.ayah, builder: (column) => column);

  GeneratedColumn<String> get body =>
      $composableBuilder(column: $table.body, builder: (column) => column);

  GeneratedColumn<String> get footnotesJson => $composableBuilder(
    column: $table.footnotesJson,
    builder: (column) => column,
  );
}

class $$QuranTranslationsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $QuranTranslationsTable,
          QuranTranslationRow,
          $$QuranTranslationsTableFilterComposer,
          $$QuranTranslationsTableOrderingComposer,
          $$QuranTranslationsTableAnnotationComposer,
          $$QuranTranslationsTableCreateCompanionBuilder,
          $$QuranTranslationsTableUpdateCompanionBuilder,
          (
            QuranTranslationRow,
            BaseReferences<
              _$AppDatabase,
              $QuranTranslationsTable,
              QuranTranslationRow
            >,
          ),
          QuranTranslationRow,
          PrefetchHooks Function()
        > {
  $$QuranTranslationsTableTableManager(
    _$AppDatabase db,
    $QuranTranslationsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$QuranTranslationsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$QuranTranslationsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$QuranTranslationsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> resourceId = const Value.absent(),
                Value<int> recordId = const Value.absent(),
                Value<int> surah = const Value.absent(),
                Value<int> ayah = const Value.absent(),
                Value<String> body = const Value.absent(),
                Value<String?> footnotesJson = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => QuranTranslationsCompanion(
                resourceId: resourceId,
                recordId: recordId,
                surah: surah,
                ayah: ayah,
                body: body,
                footnotesJson: footnotesJson,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required int resourceId,
                required int recordId,
                required int surah,
                required int ayah,
                required String body,
                Value<String?> footnotesJson = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => QuranTranslationsCompanion.insert(
                resourceId: resourceId,
                recordId: recordId,
                surah: surah,
                ayah: ayah,
                body: body,
                footnotesJson: footnotesJson,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$QuranTranslationsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $QuranTranslationsTable,
      QuranTranslationRow,
      $$QuranTranslationsTableFilterComposer,
      $$QuranTranslationsTableOrderingComposer,
      $$QuranTranslationsTableAnnotationComposer,
      $$QuranTranslationsTableCreateCompanionBuilder,
      $$QuranTranslationsTableUpdateCompanionBuilder,
      (
        QuranTranslationRow,
        BaseReferences<
          _$AppDatabase,
          $QuranTranslationsTable,
          QuranTranslationRow
        >,
      ),
      QuranTranslationRow,
      PrefetchHooks Function()
    >;
typedef $$TafsirEntriesTableCreateCompanionBuilder =
    TafsirEntriesCompanion Function({
      required int resourceId,
      required int recordId,
      required int surah,
      required int ayahFrom,
      required int ayahTo,
      required String body,
      Value<int> rowid,
    });
typedef $$TafsirEntriesTableUpdateCompanionBuilder =
    TafsirEntriesCompanion Function({
      Value<int> resourceId,
      Value<int> recordId,
      Value<int> surah,
      Value<int> ayahFrom,
      Value<int> ayahTo,
      Value<String> body,
      Value<int> rowid,
    });

class $$TafsirEntriesTableFilterComposer
    extends Composer<_$AppDatabase, $TafsirEntriesTable> {
  $$TafsirEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get resourceId => $composableBuilder(
    column: $table.resourceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get recordId => $composableBuilder(
    column: $table.recordId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get surah => $composableBuilder(
    column: $table.surah,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get ayahFrom => $composableBuilder(
    column: $table.ayahFrom,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get ayahTo => $composableBuilder(
    column: $table.ayahTo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnFilters(column),
  );
}

class $$TafsirEntriesTableOrderingComposer
    extends Composer<_$AppDatabase, $TafsirEntriesTable> {
  $$TafsirEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get resourceId => $composableBuilder(
    column: $table.resourceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get recordId => $composableBuilder(
    column: $table.recordId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get surah => $composableBuilder(
    column: $table.surah,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get ayahFrom => $composableBuilder(
    column: $table.ayahFrom,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get ayahTo => $composableBuilder(
    column: $table.ayahTo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$TafsirEntriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $TafsirEntriesTable> {
  $$TafsirEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get resourceId => $composableBuilder(
    column: $table.resourceId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get recordId =>
      $composableBuilder(column: $table.recordId, builder: (column) => column);

  GeneratedColumn<int> get surah =>
      $composableBuilder(column: $table.surah, builder: (column) => column);

  GeneratedColumn<int> get ayahFrom =>
      $composableBuilder(column: $table.ayahFrom, builder: (column) => column);

  GeneratedColumn<int> get ayahTo =>
      $composableBuilder(column: $table.ayahTo, builder: (column) => column);

  GeneratedColumn<String> get body =>
      $composableBuilder(column: $table.body, builder: (column) => column);
}

class $$TafsirEntriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TafsirEntriesTable,
          TafsirEntryRow,
          $$TafsirEntriesTableFilterComposer,
          $$TafsirEntriesTableOrderingComposer,
          $$TafsirEntriesTableAnnotationComposer,
          $$TafsirEntriesTableCreateCompanionBuilder,
          $$TafsirEntriesTableUpdateCompanionBuilder,
          (
            TafsirEntryRow,
            BaseReferences<_$AppDatabase, $TafsirEntriesTable, TafsirEntryRow>,
          ),
          TafsirEntryRow,
          PrefetchHooks Function()
        > {
  $$TafsirEntriesTableTableManager(_$AppDatabase db, $TafsirEntriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TafsirEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TafsirEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TafsirEntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> resourceId = const Value.absent(),
                Value<int> recordId = const Value.absent(),
                Value<int> surah = const Value.absent(),
                Value<int> ayahFrom = const Value.absent(),
                Value<int> ayahTo = const Value.absent(),
                Value<String> body = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TafsirEntriesCompanion(
                resourceId: resourceId,
                recordId: recordId,
                surah: surah,
                ayahFrom: ayahFrom,
                ayahTo: ayahTo,
                body: body,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required int resourceId,
                required int recordId,
                required int surah,
                required int ayahFrom,
                required int ayahTo,
                required String body,
                Value<int> rowid = const Value.absent(),
              }) => TafsirEntriesCompanion.insert(
                resourceId: resourceId,
                recordId: recordId,
                surah: surah,
                ayahFrom: ayahFrom,
                ayahTo: ayahTo,
                body: body,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$TafsirEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TafsirEntriesTable,
      TafsirEntryRow,
      $$TafsirEntriesTableFilterComposer,
      $$TafsirEntriesTableOrderingComposer,
      $$TafsirEntriesTableAnnotationComposer,
      $$TafsirEntriesTableCreateCompanionBuilder,
      $$TafsirEntriesTableUpdateCompanionBuilder,
      (
        TafsirEntryRow,
        BaseReferences<_$AppDatabase, $TafsirEntriesTable, TafsirEntryRow>,
      ),
      TafsirEntryRow,
      PrefetchHooks Function()
    >;
typedef $$WordTranslationsTableCreateCompanionBuilder =
    WordTranslationsCompanion Function({
      required int resourceId,
      required int recordId,
      required int wordId,
      required String body,
      Value<int> rowid,
    });
typedef $$WordTranslationsTableUpdateCompanionBuilder =
    WordTranslationsCompanion Function({
      Value<int> resourceId,
      Value<int> recordId,
      Value<int> wordId,
      Value<String> body,
      Value<int> rowid,
    });

class $$WordTranslationsTableFilterComposer
    extends Composer<_$AppDatabase, $WordTranslationsTable> {
  $$WordTranslationsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get resourceId => $composableBuilder(
    column: $table.resourceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get recordId => $composableBuilder(
    column: $table.recordId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get wordId => $composableBuilder(
    column: $table.wordId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnFilters(column),
  );
}

class $$WordTranslationsTableOrderingComposer
    extends Composer<_$AppDatabase, $WordTranslationsTable> {
  $$WordTranslationsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get resourceId => $composableBuilder(
    column: $table.resourceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get recordId => $composableBuilder(
    column: $table.recordId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get wordId => $composableBuilder(
    column: $table.wordId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$WordTranslationsTableAnnotationComposer
    extends Composer<_$AppDatabase, $WordTranslationsTable> {
  $$WordTranslationsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get resourceId => $composableBuilder(
    column: $table.resourceId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get recordId =>
      $composableBuilder(column: $table.recordId, builder: (column) => column);

  GeneratedColumn<int> get wordId =>
      $composableBuilder(column: $table.wordId, builder: (column) => column);

  GeneratedColumn<String> get body =>
      $composableBuilder(column: $table.body, builder: (column) => column);
}

class $$WordTranslationsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $WordTranslationsTable,
          WordTranslationRow,
          $$WordTranslationsTableFilterComposer,
          $$WordTranslationsTableOrderingComposer,
          $$WordTranslationsTableAnnotationComposer,
          $$WordTranslationsTableCreateCompanionBuilder,
          $$WordTranslationsTableUpdateCompanionBuilder,
          (
            WordTranslationRow,
            BaseReferences<
              _$AppDatabase,
              $WordTranslationsTable,
              WordTranslationRow
            >,
          ),
          WordTranslationRow,
          PrefetchHooks Function()
        > {
  $$WordTranslationsTableTableManager(
    _$AppDatabase db,
    $WordTranslationsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$WordTranslationsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$WordTranslationsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$WordTranslationsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> resourceId = const Value.absent(),
                Value<int> recordId = const Value.absent(),
                Value<int> wordId = const Value.absent(),
                Value<String> body = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => WordTranslationsCompanion(
                resourceId: resourceId,
                recordId: recordId,
                wordId: wordId,
                body: body,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required int resourceId,
                required int recordId,
                required int wordId,
                required String body,
                Value<int> rowid = const Value.absent(),
              }) => WordTranslationsCompanion.insert(
                resourceId: resourceId,
                recordId: recordId,
                wordId: wordId,
                body: body,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$WordTranslationsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $WordTranslationsTable,
      WordTranslationRow,
      $$WordTranslationsTableFilterComposer,
      $$WordTranslationsTableOrderingComposer,
      $$WordTranslationsTableAnnotationComposer,
      $$WordTranslationsTableCreateCompanionBuilder,
      $$WordTranslationsTableUpdateCompanionBuilder,
      (
        WordTranslationRow,
        BaseReferences<
          _$AppDatabase,
          $WordTranslationsTable,
          WordTranslationRow
        >,
      ),
      WordTranslationRow,
      PrefetchHooks Function()
    >;
typedef $$QuranWordsTableCreateCompanionBuilder =
    QuranWordsCompanion Function({
      Value<int> wordId,
      required int surah,
      required int ayah,
      required int position,
    });
typedef $$QuranWordsTableUpdateCompanionBuilder =
    QuranWordsCompanion Function({
      Value<int> wordId,
      Value<int> surah,
      Value<int> ayah,
      Value<int> position,
    });

class $$QuranWordsTableFilterComposer
    extends Composer<_$AppDatabase, $QuranWordsTable> {
  $$QuranWordsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get wordId => $composableBuilder(
    column: $table.wordId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get surah => $composableBuilder(
    column: $table.surah,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get ayah => $composableBuilder(
    column: $table.ayah,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );
}

class $$QuranWordsTableOrderingComposer
    extends Composer<_$AppDatabase, $QuranWordsTable> {
  $$QuranWordsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get wordId => $composableBuilder(
    column: $table.wordId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get surah => $composableBuilder(
    column: $table.surah,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get ayah => $composableBuilder(
    column: $table.ayah,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$QuranWordsTableAnnotationComposer
    extends Composer<_$AppDatabase, $QuranWordsTable> {
  $$QuranWordsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get wordId =>
      $composableBuilder(column: $table.wordId, builder: (column) => column);

  GeneratedColumn<int> get surah =>
      $composableBuilder(column: $table.surah, builder: (column) => column);

  GeneratedColumn<int> get ayah =>
      $composableBuilder(column: $table.ayah, builder: (column) => column);

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);
}

class $$QuranWordsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $QuranWordsTable,
          QuranWordRow,
          $$QuranWordsTableFilterComposer,
          $$QuranWordsTableOrderingComposer,
          $$QuranWordsTableAnnotationComposer,
          $$QuranWordsTableCreateCompanionBuilder,
          $$QuranWordsTableUpdateCompanionBuilder,
          (
            QuranWordRow,
            BaseReferences<_$AppDatabase, $QuranWordsTable, QuranWordRow>,
          ),
          QuranWordRow,
          PrefetchHooks Function()
        > {
  $$QuranWordsTableTableManager(_$AppDatabase db, $QuranWordsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$QuranWordsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$QuranWordsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$QuranWordsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> wordId = const Value.absent(),
                Value<int> surah = const Value.absent(),
                Value<int> ayah = const Value.absent(),
                Value<int> position = const Value.absent(),
              }) => QuranWordsCompanion(
                wordId: wordId,
                surah: surah,
                ayah: ayah,
                position: position,
              ),
          createCompanionCallback:
              ({
                Value<int> wordId = const Value.absent(),
                required int surah,
                required int ayah,
                required int position,
              }) => QuranWordsCompanion.insert(
                wordId: wordId,
                surah: surah,
                ayah: ayah,
                position: position,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$QuranWordsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $QuranWordsTable,
      QuranWordRow,
      $$QuranWordsTableFilterComposer,
      $$QuranWordsTableOrderingComposer,
      $$QuranWordsTableAnnotationComposer,
      $$QuranWordsTableCreateCompanionBuilder,
      $$QuranWordsTableUpdateCompanionBuilder,
      (
        QuranWordRow,
        BaseReferences<_$AppDatabase, $QuranWordsTable, QuranWordRow>,
      ),
      QuranWordRow,
      PrefetchHooks Function()
    >;
typedef $AyahSearchCreateCompanionBuilder =
    AyahSearchCompanion Function({
      required String arabic,
      required String translation,
      Value<int> rowid,
    });
typedef $AyahSearchUpdateCompanionBuilder =
    AyahSearchCompanion Function({
      Value<String> arabic,
      Value<String> translation,
      Value<int> rowid,
    });

class $AyahSearchFilterComposer extends Composer<_$AppDatabase, AyahSearch> {
  $AyahSearchFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get arabic => $composableBuilder(
    column: $table.arabic,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get translation => $composableBuilder(
    column: $table.translation,
    builder: (column) => ColumnFilters(column),
  );
}

class $AyahSearchOrderingComposer extends Composer<_$AppDatabase, AyahSearch> {
  $AyahSearchOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get arabic => $composableBuilder(
    column: $table.arabic,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get translation => $composableBuilder(
    column: $table.translation,
    builder: (column) => ColumnOrderings(column),
  );
}

class $AyahSearchAnnotationComposer
    extends Composer<_$AppDatabase, AyahSearch> {
  $AyahSearchAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get arabic =>
      $composableBuilder(column: $table.arabic, builder: (column) => column);

  GeneratedColumn<String> get translation => $composableBuilder(
    column: $table.translation,
    builder: (column) => column,
  );
}

class $AyahSearchTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          AyahSearch,
          AyahSearchData,
          $AyahSearchFilterComposer,
          $AyahSearchOrderingComposer,
          $AyahSearchAnnotationComposer,
          $AyahSearchCreateCompanionBuilder,
          $AyahSearchUpdateCompanionBuilder,
          (
            AyahSearchData,
            BaseReferences<_$AppDatabase, AyahSearch, AyahSearchData>,
          ),
          AyahSearchData,
          PrefetchHooks Function()
        > {
  $AyahSearchTableManager(_$AppDatabase db, AyahSearch table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $AyahSearchFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $AyahSearchOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $AyahSearchAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> arabic = const Value.absent(),
                Value<String> translation = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AyahSearchCompanion(
                arabic: arabic,
                translation: translation,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String arabic,
                required String translation,
                Value<int> rowid = const Value.absent(),
              }) => AyahSearchCompanion.insert(
                arabic: arabic,
                translation: translation,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $AyahSearchProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      AyahSearch,
      AyahSearchData,
      $AyahSearchFilterComposer,
      $AyahSearchOrderingComposer,
      $AyahSearchAnnotationComposer,
      $AyahSearchCreateCompanionBuilder,
      $AyahSearchUpdateCompanionBuilder,
      (
        AyahSearchData,
        BaseReferences<_$AppDatabase, AyahSearch, AyahSearchData>,
      ),
      AyahSearchData,
      PrefetchHooks Function()
    >;
typedef $$AyahsTableCreateCompanionBuilder =
    AyahsCompanion Function({
      required int surahNumber,
      required int ayahNumber,
      required String arabicText,
      Value<String?> translation,
      Value<int> rowid,
    });
typedef $$AyahsTableUpdateCompanionBuilder =
    AyahsCompanion Function({
      Value<int> surahNumber,
      Value<int> ayahNumber,
      Value<String> arabicText,
      Value<String?> translation,
      Value<int> rowid,
    });

class $$AyahsTableFilterComposer extends Composer<_$AppDatabase, $AyahsTable> {
  $$AyahsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get surahNumber => $composableBuilder(
    column: $table.surahNumber,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get ayahNumber => $composableBuilder(
    column: $table.ayahNumber,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get arabicText => $composableBuilder(
    column: $table.arabicText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get translation => $composableBuilder(
    column: $table.translation,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AyahsTableOrderingComposer
    extends Composer<_$AppDatabase, $AyahsTable> {
  $$AyahsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get surahNumber => $composableBuilder(
    column: $table.surahNumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get ayahNumber => $composableBuilder(
    column: $table.ayahNumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get arabicText => $composableBuilder(
    column: $table.arabicText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get translation => $composableBuilder(
    column: $table.translation,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AyahsTableAnnotationComposer
    extends Composer<_$AppDatabase, $AyahsTable> {
  $$AyahsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get surahNumber => $composableBuilder(
    column: $table.surahNumber,
    builder: (column) => column,
  );

  GeneratedColumn<int> get ayahNumber => $composableBuilder(
    column: $table.ayahNumber,
    builder: (column) => column,
  );

  GeneratedColumn<String> get arabicText => $composableBuilder(
    column: $table.arabicText,
    builder: (column) => column,
  );

  GeneratedColumn<String> get translation => $composableBuilder(
    column: $table.translation,
    builder: (column) => column,
  );
}

class $$AyahsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AyahsTable,
          AyahRow,
          $$AyahsTableFilterComposer,
          $$AyahsTableOrderingComposer,
          $$AyahsTableAnnotationComposer,
          $$AyahsTableCreateCompanionBuilder,
          $$AyahsTableUpdateCompanionBuilder,
          (AyahRow, BaseReferences<_$AppDatabase, $AyahsTable, AyahRow>),
          AyahRow,
          PrefetchHooks Function()
        > {
  $$AyahsTableTableManager(_$AppDatabase db, $AyahsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AyahsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AyahsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AyahsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> surahNumber = const Value.absent(),
                Value<int> ayahNumber = const Value.absent(),
                Value<String> arabicText = const Value.absent(),
                Value<String?> translation = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AyahsCompanion(
                surahNumber: surahNumber,
                ayahNumber: ayahNumber,
                arabicText: arabicText,
                translation: translation,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required int surahNumber,
                required int ayahNumber,
                required String arabicText,
                Value<String?> translation = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AyahsCompanion.insert(
                surahNumber: surahNumber,
                ayahNumber: ayahNumber,
                arabicText: arabicText,
                translation: translation,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AyahsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AyahsTable,
      AyahRow,
      $$AyahsTableFilterComposer,
      $$AyahsTableOrderingComposer,
      $$AyahsTableAnnotationComposer,
      $$AyahsTableCreateCompanionBuilder,
      $$AyahsTableUpdateCompanionBuilder,
      (AyahRow, BaseReferences<_$AppDatabase, $AyahsTable, AyahRow>),
      AyahRow,
      PrefetchHooks Function()
    >;
typedef $$SurahsTableCreateCompanionBuilder =
    SurahsCompanion Function({
      Value<int> number,
      required String name,
      required String englishName,
      required String englishNameTranslation,
      required int numberOfAyahs,
      required String revelationType,
    });
typedef $$SurahsTableUpdateCompanionBuilder =
    SurahsCompanion Function({
      Value<int> number,
      Value<String> name,
      Value<String> englishName,
      Value<String> englishNameTranslation,
      Value<int> numberOfAyahs,
      Value<String> revelationType,
    });

class $$SurahsTableFilterComposer
    extends Composer<_$AppDatabase, $SurahsTable> {
  $$SurahsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get number => $composableBuilder(
    column: $table.number,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get englishName => $composableBuilder(
    column: $table.englishName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get englishNameTranslation => $composableBuilder(
    column: $table.englishNameTranslation,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get numberOfAyahs => $composableBuilder(
    column: $table.numberOfAyahs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get revelationType => $composableBuilder(
    column: $table.revelationType,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SurahsTableOrderingComposer
    extends Composer<_$AppDatabase, $SurahsTable> {
  $$SurahsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get number => $composableBuilder(
    column: $table.number,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get englishName => $composableBuilder(
    column: $table.englishName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get englishNameTranslation => $composableBuilder(
    column: $table.englishNameTranslation,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get numberOfAyahs => $composableBuilder(
    column: $table.numberOfAyahs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get revelationType => $composableBuilder(
    column: $table.revelationType,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SurahsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SurahsTable> {
  $$SurahsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get number =>
      $composableBuilder(column: $table.number, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get englishName => $composableBuilder(
    column: $table.englishName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get englishNameTranslation => $composableBuilder(
    column: $table.englishNameTranslation,
    builder: (column) => column,
  );

  GeneratedColumn<int> get numberOfAyahs => $composableBuilder(
    column: $table.numberOfAyahs,
    builder: (column) => column,
  );

  GeneratedColumn<String> get revelationType => $composableBuilder(
    column: $table.revelationType,
    builder: (column) => column,
  );
}

class $$SurahsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SurahsTable,
          SurahRow,
          $$SurahsTableFilterComposer,
          $$SurahsTableOrderingComposer,
          $$SurahsTableAnnotationComposer,
          $$SurahsTableCreateCompanionBuilder,
          $$SurahsTableUpdateCompanionBuilder,
          (SurahRow, BaseReferences<_$AppDatabase, $SurahsTable, SurahRow>),
          SurahRow,
          PrefetchHooks Function()
        > {
  $$SurahsTableTableManager(_$AppDatabase db, $SurahsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SurahsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SurahsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SurahsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> number = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> englishName = const Value.absent(),
                Value<String> englishNameTranslation = const Value.absent(),
                Value<int> numberOfAyahs = const Value.absent(),
                Value<String> revelationType = const Value.absent(),
              }) => SurahsCompanion(
                number: number,
                name: name,
                englishName: englishName,
                englishNameTranslation: englishNameTranslation,
                numberOfAyahs: numberOfAyahs,
                revelationType: revelationType,
              ),
          createCompanionCallback:
              ({
                Value<int> number = const Value.absent(),
                required String name,
                required String englishName,
                required String englishNameTranslation,
                required int numberOfAyahs,
                required String revelationType,
              }) => SurahsCompanion.insert(
                number: number,
                name: name,
                englishName: englishName,
                englishNameTranslation: englishNameTranslation,
                numberOfAyahs: numberOfAyahs,
                revelationType: revelationType,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SurahsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SurahsTable,
      SurahRow,
      $$SurahsTableFilterComposer,
      $$SurahsTableOrderingComposer,
      $$SurahsTableAnnotationComposer,
      $$SurahsTableCreateCompanionBuilder,
      $$SurahsTableUpdateCompanionBuilder,
      (SurahRow, BaseReferences<_$AppDatabase, $SurahsTable, SurahRow>),
      SurahRow,
      PrefetchHooks Function()
    >;
typedef $$BookmarksTableCreateCompanionBuilder =
    BookmarksCompanion Function({
      required String id,
      required DateTime updatedAt,
      Value<DateTime?> deletedAt,
      required String deviceId,
      Value<String?> userId,
      required int surahNumber,
      required int ayahNumber,
      Value<int> rowid,
    });
typedef $$BookmarksTableUpdateCompanionBuilder =
    BookmarksCompanion Function({
      Value<String> id,
      Value<DateTime> updatedAt,
      Value<DateTime?> deletedAt,
      Value<String> deviceId,
      Value<String?> userId,
      Value<int> surahNumber,
      Value<int> ayahNumber,
      Value<int> rowid,
    });

class $$BookmarksTableFilterComposer
    extends Composer<_$AppDatabase, $BookmarksTable> {
  $$BookmarksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get updatedAt =>
      $composableBuilder(
        column: $table.updatedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<DateTime?, DateTime, int> get deletedAt =>
      $composableBuilder(
        column: $table.deletedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get surahNumber => $composableBuilder(
    column: $table.surahNumber,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get ayahNumber => $composableBuilder(
    column: $table.ayahNumber,
    builder: (column) => ColumnFilters(column),
  );
}

class $$BookmarksTableOrderingComposer
    extends Composer<_$AppDatabase, $BookmarksTable> {
  $$BookmarksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get surahNumber => $composableBuilder(
    column: $table.surahNumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get ayahNumber => $composableBuilder(
    column: $table.ayahNumber,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$BookmarksTableAnnotationComposer
    extends Composer<_$AppDatabase, $BookmarksTable> {
  $$BookmarksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime?, int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => column);

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<int> get surahNumber => $composableBuilder(
    column: $table.surahNumber,
    builder: (column) => column,
  );

  GeneratedColumn<int> get ayahNumber => $composableBuilder(
    column: $table.ayahNumber,
    builder: (column) => column,
  );
}

class $$BookmarksTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BookmarksTable,
          BookmarkRow,
          $$BookmarksTableFilterComposer,
          $$BookmarksTableOrderingComposer,
          $$BookmarksTableAnnotationComposer,
          $$BookmarksTableCreateCompanionBuilder,
          $$BookmarksTableUpdateCompanionBuilder,
          (
            BookmarkRow,
            BaseReferences<_$AppDatabase, $BookmarksTable, BookmarkRow>,
          ),
          BookmarkRow,
          PrefetchHooks Function()
        > {
  $$BookmarksTableTableManager(_$AppDatabase db, $BookmarksTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BookmarksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BookmarksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BookmarksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<String> deviceId = const Value.absent(),
                Value<String?> userId = const Value.absent(),
                Value<int> surahNumber = const Value.absent(),
                Value<int> ayahNumber = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BookmarksCompanion(
                id: id,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                deviceId: deviceId,
                userId: userId,
                surahNumber: surahNumber,
                ayahNumber: ayahNumber,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required DateTime updatedAt,
                Value<DateTime?> deletedAt = const Value.absent(),
                required String deviceId,
                Value<String?> userId = const Value.absent(),
                required int surahNumber,
                required int ayahNumber,
                Value<int> rowid = const Value.absent(),
              }) => BookmarksCompanion.insert(
                id: id,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                deviceId: deviceId,
                userId: userId,
                surahNumber: surahNumber,
                ayahNumber: ayahNumber,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$BookmarksTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BookmarksTable,
      BookmarkRow,
      $$BookmarksTableFilterComposer,
      $$BookmarksTableOrderingComposer,
      $$BookmarksTableAnnotationComposer,
      $$BookmarksTableCreateCompanionBuilder,
      $$BookmarksTableUpdateCompanionBuilder,
      (
        BookmarkRow,
        BaseReferences<_$AppDatabase, $BookmarksTable, BookmarkRow>,
      ),
      BookmarkRow,
      PrefetchHooks Function()
    >;
typedef $$SettingsTableCreateCompanionBuilder =
    SettingsCompanion Function({
      required String id,
      required DateTime updatedAt,
      Value<DateTime?> deletedAt,
      required String deviceId,
      Value<String?> userId,
      required String key,
      required String value,
      Value<int> rowid,
    });
typedef $$SettingsTableUpdateCompanionBuilder =
    SettingsCompanion Function({
      Value<String> id,
      Value<DateTime> updatedAt,
      Value<DateTime?> deletedAt,
      Value<String> deviceId,
      Value<String?> userId,
      Value<String> key,
      Value<String> value,
      Value<int> rowid,
    });

class $$SettingsTableFilterComposer
    extends Composer<_$AppDatabase, $SettingsTable> {
  $$SettingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get updatedAt =>
      $composableBuilder(
        column: $table.updatedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<DateTime?, DateTime, int> get deletedAt =>
      $composableBuilder(
        column: $table.deletedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SettingsTableOrderingComposer
    extends Composer<_$AppDatabase, $SettingsTable> {
  $$SettingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SettingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SettingsTable> {
  $$SettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime?, int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => column);

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$SettingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SettingsTable,
          SettingRow,
          $$SettingsTableFilterComposer,
          $$SettingsTableOrderingComposer,
          $$SettingsTableAnnotationComposer,
          $$SettingsTableCreateCompanionBuilder,
          $$SettingsTableUpdateCompanionBuilder,
          (
            SettingRow,
            BaseReferences<_$AppDatabase, $SettingsTable, SettingRow>,
          ),
          SettingRow,
          PrefetchHooks Function()
        > {
  $$SettingsTableTableManager(_$AppDatabase db, $SettingsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<String> deviceId = const Value.absent(),
                Value<String?> userId = const Value.absent(),
                Value<String> key = const Value.absent(),
                Value<String> value = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SettingsCompanion(
                id: id,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                deviceId: deviceId,
                userId: userId,
                key: key,
                value: value,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required DateTime updatedAt,
                Value<DateTime?> deletedAt = const Value.absent(),
                required String deviceId,
                Value<String?> userId = const Value.absent(),
                required String key,
                required String value,
                Value<int> rowid = const Value.absent(),
              }) => SettingsCompanion.insert(
                id: id,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                deviceId: deviceId,
                userId: userId,
                key: key,
                value: value,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SettingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SettingsTable,
      SettingRow,
      $$SettingsTableFilterComposer,
      $$SettingsTableOrderingComposer,
      $$SettingsTableAnnotationComposer,
      $$SettingsTableCreateCompanionBuilder,
      $$SettingsTableUpdateCompanionBuilder,
      (SettingRow, BaseReferences<_$AppDatabase, $SettingsTable, SettingRow>),
      SettingRow,
      PrefetchHooks Function()
    >;
typedef $$PlaylistsTableCreateCompanionBuilder =
    PlaylistsCompanion Function({
      required String id,
      required DateTime updatedAt,
      Value<DateTime?> deletedAt,
      required String deviceId,
      Value<String?> userId,
      required String name,
      required DateTime createdAt,
      Value<int> rowid,
    });
typedef $$PlaylistsTableUpdateCompanionBuilder =
    PlaylistsCompanion Function({
      Value<String> id,
      Value<DateTime> updatedAt,
      Value<DateTime?> deletedAt,
      Value<String> deviceId,
      Value<String?> userId,
      Value<String> name,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });

class $$PlaylistsTableFilterComposer
    extends Composer<_$AppDatabase, $PlaylistsTable> {
  $$PlaylistsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get updatedAt =>
      $composableBuilder(
        column: $table.updatedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<DateTime?, DateTime, int> get deletedAt =>
      $composableBuilder(
        column: $table.deletedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get createdAt =>
      $composableBuilder(
        column: $table.createdAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );
}

class $$PlaylistsTableOrderingComposer
    extends Composer<_$AppDatabase, $PlaylistsTable> {
  $$PlaylistsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PlaylistsTableAnnotationComposer
    extends Composer<_$AppDatabase, $PlaylistsTable> {
  $$PlaylistsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime?, int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => column);

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$PlaylistsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PlaylistsTable,
          PlaylistRow,
          $$PlaylistsTableFilterComposer,
          $$PlaylistsTableOrderingComposer,
          $$PlaylistsTableAnnotationComposer,
          $$PlaylistsTableCreateCompanionBuilder,
          $$PlaylistsTableUpdateCompanionBuilder,
          (
            PlaylistRow,
            BaseReferences<_$AppDatabase, $PlaylistsTable, PlaylistRow>,
          ),
          PlaylistRow,
          PrefetchHooks Function()
        > {
  $$PlaylistsTableTableManager(_$AppDatabase db, $PlaylistsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PlaylistsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PlaylistsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PlaylistsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<String> deviceId = const Value.absent(),
                Value<String?> userId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PlaylistsCompanion(
                id: id,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                deviceId: deviceId,
                userId: userId,
                name: name,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required DateTime updatedAt,
                Value<DateTime?> deletedAt = const Value.absent(),
                required String deviceId,
                Value<String?> userId = const Value.absent(),
                required String name,
                required DateTime createdAt,
                Value<int> rowid = const Value.absent(),
              }) => PlaylistsCompanion.insert(
                id: id,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                deviceId: deviceId,
                userId: userId,
                name: name,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PlaylistsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PlaylistsTable,
      PlaylistRow,
      $$PlaylistsTableFilterComposer,
      $$PlaylistsTableOrderingComposer,
      $$PlaylistsTableAnnotationComposer,
      $$PlaylistsTableCreateCompanionBuilder,
      $$PlaylistsTableUpdateCompanionBuilder,
      (
        PlaylistRow,
        BaseReferences<_$AppDatabase, $PlaylistsTable, PlaylistRow>,
      ),
      PlaylistRow,
      PrefetchHooks Function()
    >;
typedef $$PlaylistItemsTableCreateCompanionBuilder =
    PlaylistItemsCompanion Function({
      required String id,
      required DateTime updatedAt,
      Value<DateTime?> deletedAt,
      required String deviceId,
      Value<String?> userId,
      required String playlistId,
      required int position,
      required String trackKey,
      Value<int> rowid,
    });
typedef $$PlaylistItemsTableUpdateCompanionBuilder =
    PlaylistItemsCompanion Function({
      Value<String> id,
      Value<DateTime> updatedAt,
      Value<DateTime?> deletedAt,
      Value<String> deviceId,
      Value<String?> userId,
      Value<String> playlistId,
      Value<int> position,
      Value<String> trackKey,
      Value<int> rowid,
    });

class $$PlaylistItemsTableFilterComposer
    extends Composer<_$AppDatabase, $PlaylistItemsTable> {
  $$PlaylistItemsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get updatedAt =>
      $composableBuilder(
        column: $table.updatedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<DateTime?, DateTime, int> get deletedAt =>
      $composableBuilder(
        column: $table.deletedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get playlistId => $composableBuilder(
    column: $table.playlistId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get trackKey => $composableBuilder(
    column: $table.trackKey,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PlaylistItemsTableOrderingComposer
    extends Composer<_$AppDatabase, $PlaylistItemsTable> {
  $$PlaylistItemsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get playlistId => $composableBuilder(
    column: $table.playlistId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get trackKey => $composableBuilder(
    column: $table.trackKey,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PlaylistItemsTableAnnotationComposer
    extends Composer<_$AppDatabase, $PlaylistItemsTable> {
  $$PlaylistItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime?, int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => column);

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get playlistId => $composableBuilder(
    column: $table.playlistId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<String> get trackKey =>
      $composableBuilder(column: $table.trackKey, builder: (column) => column);
}

class $$PlaylistItemsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PlaylistItemsTable,
          PlaylistItemRow,
          $$PlaylistItemsTableFilterComposer,
          $$PlaylistItemsTableOrderingComposer,
          $$PlaylistItemsTableAnnotationComposer,
          $$PlaylistItemsTableCreateCompanionBuilder,
          $$PlaylistItemsTableUpdateCompanionBuilder,
          (
            PlaylistItemRow,
            BaseReferences<_$AppDatabase, $PlaylistItemsTable, PlaylistItemRow>,
          ),
          PlaylistItemRow,
          PrefetchHooks Function()
        > {
  $$PlaylistItemsTableTableManager(_$AppDatabase db, $PlaylistItemsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PlaylistItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PlaylistItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PlaylistItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<String> deviceId = const Value.absent(),
                Value<String?> userId = const Value.absent(),
                Value<String> playlistId = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<String> trackKey = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PlaylistItemsCompanion(
                id: id,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                deviceId: deviceId,
                userId: userId,
                playlistId: playlistId,
                position: position,
                trackKey: trackKey,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required DateTime updatedAt,
                Value<DateTime?> deletedAt = const Value.absent(),
                required String deviceId,
                Value<String?> userId = const Value.absent(),
                required String playlistId,
                required int position,
                required String trackKey,
                Value<int> rowid = const Value.absent(),
              }) => PlaylistItemsCompanion.insert(
                id: id,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                deviceId: deviceId,
                userId: userId,
                playlistId: playlistId,
                position: position,
                trackKey: trackKey,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PlaylistItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PlaylistItemsTable,
      PlaylistItemRow,
      $$PlaylistItemsTableFilterComposer,
      $$PlaylistItemsTableOrderingComposer,
      $$PlaylistItemsTableAnnotationComposer,
      $$PlaylistItemsTableCreateCompanionBuilder,
      $$PlaylistItemsTableUpdateCompanionBuilder,
      (
        PlaylistItemRow,
        BaseReferences<_$AppDatabase, $PlaylistItemsTable, PlaylistItemRow>,
      ),
      PlaylistItemRow,
      PrefetchHooks Function()
    >;
typedef $$TrackStatesTableCreateCompanionBuilder =
    TrackStatesCompanion Function({
      required String id,
      required DateTime updatedAt,
      Value<DateTime?> deletedAt,
      required String deviceId,
      Value<String?> userId,
      required String trackKey,
      Value<bool> isFavorite,
      Value<DateTime?> lastPlayed,
      Value<int> rowid,
    });
typedef $$TrackStatesTableUpdateCompanionBuilder =
    TrackStatesCompanion Function({
      Value<String> id,
      Value<DateTime> updatedAt,
      Value<DateTime?> deletedAt,
      Value<String> deviceId,
      Value<String?> userId,
      Value<String> trackKey,
      Value<bool> isFavorite,
      Value<DateTime?> lastPlayed,
      Value<int> rowid,
    });

class $$TrackStatesTableFilterComposer
    extends Composer<_$AppDatabase, $TrackStatesTable> {
  $$TrackStatesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get updatedAt =>
      $composableBuilder(
        column: $table.updatedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<DateTime?, DateTime, int> get deletedAt =>
      $composableBuilder(
        column: $table.deletedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get trackKey => $composableBuilder(
    column: $table.trackKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isFavorite => $composableBuilder(
    column: $table.isFavorite,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime?, DateTime, int> get lastPlayed =>
      $composableBuilder(
        column: $table.lastPlayed,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );
}

class $$TrackStatesTableOrderingComposer
    extends Composer<_$AppDatabase, $TrackStatesTable> {
  $$TrackStatesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get trackKey => $composableBuilder(
    column: $table.trackKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isFavorite => $composableBuilder(
    column: $table.isFavorite,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastPlayed => $composableBuilder(
    column: $table.lastPlayed,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$TrackStatesTableAnnotationComposer
    extends Composer<_$AppDatabase, $TrackStatesTable> {
  $$TrackStatesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime?, int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => column);

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get trackKey =>
      $composableBuilder(column: $table.trackKey, builder: (column) => column);

  GeneratedColumn<bool> get isFavorite => $composableBuilder(
    column: $table.isFavorite,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<DateTime?, int> get lastPlayed =>
      $composableBuilder(
        column: $table.lastPlayed,
        builder: (column) => column,
      );
}

class $$TrackStatesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TrackStatesTable,
          TrackStateRow,
          $$TrackStatesTableFilterComposer,
          $$TrackStatesTableOrderingComposer,
          $$TrackStatesTableAnnotationComposer,
          $$TrackStatesTableCreateCompanionBuilder,
          $$TrackStatesTableUpdateCompanionBuilder,
          (
            TrackStateRow,
            BaseReferences<_$AppDatabase, $TrackStatesTable, TrackStateRow>,
          ),
          TrackStateRow,
          PrefetchHooks Function()
        > {
  $$TrackStatesTableTableManager(_$AppDatabase db, $TrackStatesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TrackStatesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TrackStatesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TrackStatesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<String> deviceId = const Value.absent(),
                Value<String?> userId = const Value.absent(),
                Value<String> trackKey = const Value.absent(),
                Value<bool> isFavorite = const Value.absent(),
                Value<DateTime?> lastPlayed = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TrackStatesCompanion(
                id: id,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                deviceId: deviceId,
                userId: userId,
                trackKey: trackKey,
                isFavorite: isFavorite,
                lastPlayed: lastPlayed,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required DateTime updatedAt,
                Value<DateTime?> deletedAt = const Value.absent(),
                required String deviceId,
                Value<String?> userId = const Value.absent(),
                required String trackKey,
                Value<bool> isFavorite = const Value.absent(),
                Value<DateTime?> lastPlayed = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TrackStatesCompanion.insert(
                id: id,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                deviceId: deviceId,
                userId: userId,
                trackKey: trackKey,
                isFavorite: isFavorite,
                lastPlayed: lastPlayed,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$TrackStatesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TrackStatesTable,
      TrackStateRow,
      $$TrackStatesTableFilterComposer,
      $$TrackStatesTableOrderingComposer,
      $$TrackStatesTableAnnotationComposer,
      $$TrackStatesTableCreateCompanionBuilder,
      $$TrackStatesTableUpdateCompanionBuilder,
      (
        TrackStateRow,
        BaseReferences<_$AppDatabase, $TrackStatesTable, TrackStateRow>,
      ),
      TrackStateRow,
      PrefetchHooks Function()
    >;
typedef $$ReadingSessionsTableCreateCompanionBuilder =
    ReadingSessionsCompanion Function({
      required String id,
      required DateTime updatedAt,
      Value<DateTime?> deletedAt,
      required String deviceId,
      Value<String?> userId,
      required DateTime startedAt,
      Value<DateTime?> endedAt,
      required int surahNumber,
      required int fromAyah,
      required int toAyah,
      Value<int> rowid,
    });
typedef $$ReadingSessionsTableUpdateCompanionBuilder =
    ReadingSessionsCompanion Function({
      Value<String> id,
      Value<DateTime> updatedAt,
      Value<DateTime?> deletedAt,
      Value<String> deviceId,
      Value<String?> userId,
      Value<DateTime> startedAt,
      Value<DateTime?> endedAt,
      Value<int> surahNumber,
      Value<int> fromAyah,
      Value<int> toAyah,
      Value<int> rowid,
    });

class $$ReadingSessionsTableFilterComposer
    extends Composer<_$AppDatabase, $ReadingSessionsTable> {
  $$ReadingSessionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get updatedAt =>
      $composableBuilder(
        column: $table.updatedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<DateTime?, DateTime, int> get deletedAt =>
      $composableBuilder(
        column: $table.deletedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get startedAt =>
      $composableBuilder(
        column: $table.startedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<DateTime?, DateTime, int> get endedAt =>
      $composableBuilder(
        column: $table.endedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get surahNumber => $composableBuilder(
    column: $table.surahNumber,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get fromAyah => $composableBuilder(
    column: $table.fromAyah,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get toAyah => $composableBuilder(
    column: $table.toAyah,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ReadingSessionsTableOrderingComposer
    extends Composer<_$AppDatabase, $ReadingSessionsTable> {
  $$ReadingSessionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get startedAt => $composableBuilder(
    column: $table.startedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get endedAt => $composableBuilder(
    column: $table.endedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get surahNumber => $composableBuilder(
    column: $table.surahNumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get fromAyah => $composableBuilder(
    column: $table.fromAyah,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get toAyah => $composableBuilder(
    column: $table.toAyah,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ReadingSessionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ReadingSessionsTable> {
  $$ReadingSessionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime?, int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => column);

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime?, int> get endedAt =>
      $composableBuilder(column: $table.endedAt, builder: (column) => column);

  GeneratedColumn<int> get surahNumber => $composableBuilder(
    column: $table.surahNumber,
    builder: (column) => column,
  );

  GeneratedColumn<int> get fromAyah =>
      $composableBuilder(column: $table.fromAyah, builder: (column) => column);

  GeneratedColumn<int> get toAyah =>
      $composableBuilder(column: $table.toAyah, builder: (column) => column);
}

class $$ReadingSessionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ReadingSessionsTable,
          ReadingSessionRow,
          $$ReadingSessionsTableFilterComposer,
          $$ReadingSessionsTableOrderingComposer,
          $$ReadingSessionsTableAnnotationComposer,
          $$ReadingSessionsTableCreateCompanionBuilder,
          $$ReadingSessionsTableUpdateCompanionBuilder,
          (
            ReadingSessionRow,
            BaseReferences<
              _$AppDatabase,
              $ReadingSessionsTable,
              ReadingSessionRow
            >,
          ),
          ReadingSessionRow,
          PrefetchHooks Function()
        > {
  $$ReadingSessionsTableTableManager(
    _$AppDatabase db,
    $ReadingSessionsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ReadingSessionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ReadingSessionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ReadingSessionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<String> deviceId = const Value.absent(),
                Value<String?> userId = const Value.absent(),
                Value<DateTime> startedAt = const Value.absent(),
                Value<DateTime?> endedAt = const Value.absent(),
                Value<int> surahNumber = const Value.absent(),
                Value<int> fromAyah = const Value.absent(),
                Value<int> toAyah = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ReadingSessionsCompanion(
                id: id,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                deviceId: deviceId,
                userId: userId,
                startedAt: startedAt,
                endedAt: endedAt,
                surahNumber: surahNumber,
                fromAyah: fromAyah,
                toAyah: toAyah,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required DateTime updatedAt,
                Value<DateTime?> deletedAt = const Value.absent(),
                required String deviceId,
                Value<String?> userId = const Value.absent(),
                required DateTime startedAt,
                Value<DateTime?> endedAt = const Value.absent(),
                required int surahNumber,
                required int fromAyah,
                required int toAyah,
                Value<int> rowid = const Value.absent(),
              }) => ReadingSessionsCompanion.insert(
                id: id,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                deviceId: deviceId,
                userId: userId,
                startedAt: startedAt,
                endedAt: endedAt,
                surahNumber: surahNumber,
                fromAyah: fromAyah,
                toAyah: toAyah,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ReadingSessionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ReadingSessionsTable,
      ReadingSessionRow,
      $$ReadingSessionsTableFilterComposer,
      $$ReadingSessionsTableOrderingComposer,
      $$ReadingSessionsTableAnnotationComposer,
      $$ReadingSessionsTableCreateCompanionBuilder,
      $$ReadingSessionsTableUpdateCompanionBuilder,
      (
        ReadingSessionRow,
        BaseReferences<_$AppDatabase, $ReadingSessionsTable, ReadingSessionRow>,
      ),
      ReadingSessionRow,
      PrefetchHooks Function()
    >;
typedef $$HadithBookmarksTableCreateCompanionBuilder =
    HadithBookmarksCompanion Function({
      required String id,
      required DateTime updatedAt,
      Value<DateTime?> deletedAt,
      required String deviceId,
      Value<String?> userId,
      required String hadithKey,
      Value<int> rowid,
    });
typedef $$HadithBookmarksTableUpdateCompanionBuilder =
    HadithBookmarksCompanion Function({
      Value<String> id,
      Value<DateTime> updatedAt,
      Value<DateTime?> deletedAt,
      Value<String> deviceId,
      Value<String?> userId,
      Value<String> hadithKey,
      Value<int> rowid,
    });

class $$HadithBookmarksTableFilterComposer
    extends Composer<_$AppDatabase, $HadithBookmarksTable> {
  $$HadithBookmarksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get updatedAt =>
      $composableBuilder(
        column: $table.updatedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<DateTime?, DateTime, int> get deletedAt =>
      $composableBuilder(
        column: $table.deletedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hadithKey => $composableBuilder(
    column: $table.hadithKey,
    builder: (column) => ColumnFilters(column),
  );
}

class $$HadithBookmarksTableOrderingComposer
    extends Composer<_$AppDatabase, $HadithBookmarksTable> {
  $$HadithBookmarksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hadithKey => $composableBuilder(
    column: $table.hadithKey,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$HadithBookmarksTableAnnotationComposer
    extends Composer<_$AppDatabase, $HadithBookmarksTable> {
  $$HadithBookmarksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime?, int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => column);

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get hadithKey =>
      $composableBuilder(column: $table.hadithKey, builder: (column) => column);
}

class $$HadithBookmarksTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $HadithBookmarksTable,
          HadithBookmarkRow,
          $$HadithBookmarksTableFilterComposer,
          $$HadithBookmarksTableOrderingComposer,
          $$HadithBookmarksTableAnnotationComposer,
          $$HadithBookmarksTableCreateCompanionBuilder,
          $$HadithBookmarksTableUpdateCompanionBuilder,
          (
            HadithBookmarkRow,
            BaseReferences<
              _$AppDatabase,
              $HadithBookmarksTable,
              HadithBookmarkRow
            >,
          ),
          HadithBookmarkRow,
          PrefetchHooks Function()
        > {
  $$HadithBookmarksTableTableManager(
    _$AppDatabase db,
    $HadithBookmarksTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$HadithBookmarksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$HadithBookmarksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$HadithBookmarksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<String> deviceId = const Value.absent(),
                Value<String?> userId = const Value.absent(),
                Value<String> hadithKey = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => HadithBookmarksCompanion(
                id: id,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                deviceId: deviceId,
                userId: userId,
                hadithKey: hadithKey,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required DateTime updatedAt,
                Value<DateTime?> deletedAt = const Value.absent(),
                required String deviceId,
                Value<String?> userId = const Value.absent(),
                required String hadithKey,
                Value<int> rowid = const Value.absent(),
              }) => HadithBookmarksCompanion.insert(
                id: id,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                deviceId: deviceId,
                userId: userId,
                hadithKey: hadithKey,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$HadithBookmarksTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $HadithBookmarksTable,
      HadithBookmarkRow,
      $$HadithBookmarksTableFilterComposer,
      $$HadithBookmarksTableOrderingComposer,
      $$HadithBookmarksTableAnnotationComposer,
      $$HadithBookmarksTableCreateCompanionBuilder,
      $$HadithBookmarksTableUpdateCompanionBuilder,
      (
        HadithBookmarkRow,
        BaseReferences<_$AppDatabase, $HadithBookmarksTable, HadithBookmarkRow>,
      ),
      HadithBookmarkRow,
      PrefetchHooks Function()
    >;
typedef $$TracksTableCreateCompanionBuilder =
    TracksCompanion Function({
      Value<int> id,
      required String title,
      Value<String?> artist,
      required String type,
      required String filePath,
      Value<int> durationMs,
      Value<String?> surahNumber,
      required String trackKey,
      required String source,
    });
typedef $$TracksTableUpdateCompanionBuilder =
    TracksCompanion Function({
      Value<int> id,
      Value<String> title,
      Value<String?> artist,
      Value<String> type,
      Value<String> filePath,
      Value<int> durationMs,
      Value<String?> surahNumber,
      Value<String> trackKey,
      Value<String> source,
    });

class $$TracksTableFilterComposer
    extends Composer<_$AppDatabase, $TracksTable> {
  $$TracksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get artist => $composableBuilder(
    column: $table.artist,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get filePath => $composableBuilder(
    column: $table.filePath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get surahNumber => $composableBuilder(
    column: $table.surahNumber,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get trackKey => $composableBuilder(
    column: $table.trackKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnFilters(column),
  );
}

class $$TracksTableOrderingComposer
    extends Composer<_$AppDatabase, $TracksTable> {
  $$TracksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get artist => $composableBuilder(
    column: $table.artist,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get filePath => $composableBuilder(
    column: $table.filePath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get surahNumber => $composableBuilder(
    column: $table.surahNumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get trackKey => $composableBuilder(
    column: $table.trackKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$TracksTableAnnotationComposer
    extends Composer<_$AppDatabase, $TracksTable> {
  $$TracksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get artist =>
      $composableBuilder(column: $table.artist, builder: (column) => column);

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get filePath =>
      $composableBuilder(column: $table.filePath, builder: (column) => column);

  GeneratedColumn<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => column,
  );

  GeneratedColumn<String> get surahNumber => $composableBuilder(
    column: $table.surahNumber,
    builder: (column) => column,
  );

  GeneratedColumn<String> get trackKey =>
      $composableBuilder(column: $table.trackKey, builder: (column) => column);

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);
}

class $$TracksTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TracksTable,
          TrackRow,
          $$TracksTableFilterComposer,
          $$TracksTableOrderingComposer,
          $$TracksTableAnnotationComposer,
          $$TracksTableCreateCompanionBuilder,
          $$TracksTableUpdateCompanionBuilder,
          (TrackRow, BaseReferences<_$AppDatabase, $TracksTable, TrackRow>),
          TrackRow,
          PrefetchHooks Function()
        > {
  $$TracksTableTableManager(_$AppDatabase db, $TracksTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TracksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TracksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TracksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String?> artist = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<String> filePath = const Value.absent(),
                Value<int> durationMs = const Value.absent(),
                Value<String?> surahNumber = const Value.absent(),
                Value<String> trackKey = const Value.absent(),
                Value<String> source = const Value.absent(),
              }) => TracksCompanion(
                id: id,
                title: title,
                artist: artist,
                type: type,
                filePath: filePath,
                durationMs: durationMs,
                surahNumber: surahNumber,
                trackKey: trackKey,
                source: source,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String title,
                Value<String?> artist = const Value.absent(),
                required String type,
                required String filePath,
                Value<int> durationMs = const Value.absent(),
                Value<String?> surahNumber = const Value.absent(),
                required String trackKey,
                required String source,
              }) => TracksCompanion.insert(
                id: id,
                title: title,
                artist: artist,
                type: type,
                filePath: filePath,
                durationMs: durationMs,
                surahNumber: surahNumber,
                trackKey: trackKey,
                source: source,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$TracksTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TracksTable,
      TrackRow,
      $$TracksTableFilterComposer,
      $$TracksTableOrderingComposer,
      $$TracksTableAnnotationComposer,
      $$TracksTableCreateCompanionBuilder,
      $$TracksTableUpdateCompanionBuilder,
      (TrackRow, BaseReferences<_$AppDatabase, $TracksTable, TrackRow>),
      TrackRow,
      PrefetchHooks Function()
    >;
typedef $$DownloadItemsTableCreateCompanionBuilder =
    DownloadItemsCompanion Function({
      required String fileId,
      required String packId,
      required String url,
      required String relativePath,
      Value<int?> bytesTotal,
      Value<int> bytesDone,
      required String status,
      Value<String?> error,
      Value<String?> checksum,
      Value<int> rowid,
    });
typedef $$DownloadItemsTableUpdateCompanionBuilder =
    DownloadItemsCompanion Function({
      Value<String> fileId,
      Value<String> packId,
      Value<String> url,
      Value<String> relativePath,
      Value<int?> bytesTotal,
      Value<int> bytesDone,
      Value<String> status,
      Value<String?> error,
      Value<String?> checksum,
      Value<int> rowid,
    });

class $$DownloadItemsTableFilterComposer
    extends Composer<_$AppDatabase, $DownloadItemsTable> {
  $$DownloadItemsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get fileId => $composableBuilder(
    column: $table.fileId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get packId => $composableBuilder(
    column: $table.packId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get url => $composableBuilder(
    column: $table.url,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get relativePath => $composableBuilder(
    column: $table.relativePath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get bytesTotal => $composableBuilder(
    column: $table.bytesTotal,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get bytesDone => $composableBuilder(
    column: $table.bytesDone,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get error => $composableBuilder(
    column: $table.error,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get checksum => $composableBuilder(
    column: $table.checksum,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DownloadItemsTableOrderingComposer
    extends Composer<_$AppDatabase, $DownloadItemsTable> {
  $$DownloadItemsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get fileId => $composableBuilder(
    column: $table.fileId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get packId => $composableBuilder(
    column: $table.packId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get url => $composableBuilder(
    column: $table.url,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get relativePath => $composableBuilder(
    column: $table.relativePath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get bytesTotal => $composableBuilder(
    column: $table.bytesTotal,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get bytesDone => $composableBuilder(
    column: $table.bytesDone,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get error => $composableBuilder(
    column: $table.error,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get checksum => $composableBuilder(
    column: $table.checksum,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DownloadItemsTableAnnotationComposer
    extends Composer<_$AppDatabase, $DownloadItemsTable> {
  $$DownloadItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get fileId =>
      $composableBuilder(column: $table.fileId, builder: (column) => column);

  GeneratedColumn<String> get packId =>
      $composableBuilder(column: $table.packId, builder: (column) => column);

  GeneratedColumn<String> get url =>
      $composableBuilder(column: $table.url, builder: (column) => column);

  GeneratedColumn<String> get relativePath => $composableBuilder(
    column: $table.relativePath,
    builder: (column) => column,
  );

  GeneratedColumn<int> get bytesTotal => $composableBuilder(
    column: $table.bytesTotal,
    builder: (column) => column,
  );

  GeneratedColumn<int> get bytesDone =>
      $composableBuilder(column: $table.bytesDone, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get error =>
      $composableBuilder(column: $table.error, builder: (column) => column);

  GeneratedColumn<String> get checksum =>
      $composableBuilder(column: $table.checksum, builder: (column) => column);
}

class $$DownloadItemsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DownloadItemsTable,
          DownloadItemRow,
          $$DownloadItemsTableFilterComposer,
          $$DownloadItemsTableOrderingComposer,
          $$DownloadItemsTableAnnotationComposer,
          $$DownloadItemsTableCreateCompanionBuilder,
          $$DownloadItemsTableUpdateCompanionBuilder,
          (
            DownloadItemRow,
            BaseReferences<_$AppDatabase, $DownloadItemsTable, DownloadItemRow>,
          ),
          DownloadItemRow,
          PrefetchHooks Function()
        > {
  $$DownloadItemsTableTableManager(_$AppDatabase db, $DownloadItemsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DownloadItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DownloadItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DownloadItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> fileId = const Value.absent(),
                Value<String> packId = const Value.absent(),
                Value<String> url = const Value.absent(),
                Value<String> relativePath = const Value.absent(),
                Value<int?> bytesTotal = const Value.absent(),
                Value<int> bytesDone = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String?> error = const Value.absent(),
                Value<String?> checksum = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DownloadItemsCompanion(
                fileId: fileId,
                packId: packId,
                url: url,
                relativePath: relativePath,
                bytesTotal: bytesTotal,
                bytesDone: bytesDone,
                status: status,
                error: error,
                checksum: checksum,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String fileId,
                required String packId,
                required String url,
                required String relativePath,
                Value<int?> bytesTotal = const Value.absent(),
                Value<int> bytesDone = const Value.absent(),
                required String status,
                Value<String?> error = const Value.absent(),
                Value<String?> checksum = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DownloadItemsCompanion.insert(
                fileId: fileId,
                packId: packId,
                url: url,
                relativePath: relativePath,
                bytesTotal: bytesTotal,
                bytesDone: bytesDone,
                status: status,
                error: error,
                checksum: checksum,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DownloadItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DownloadItemsTable,
      DownloadItemRow,
      $$DownloadItemsTableFilterComposer,
      $$DownloadItemsTableOrderingComposer,
      $$DownloadItemsTableAnnotationComposer,
      $$DownloadItemsTableCreateCompanionBuilder,
      $$DownloadItemsTableUpdateCompanionBuilder,
      (
        DownloadItemRow,
        BaseReferences<_$AppDatabase, $DownloadItemsTable, DownloadItemRow>,
      ),
      DownloadItemRow,
      PrefetchHooks Function()
    >;
typedef $$DeviceSettingsTableCreateCompanionBuilder =
    DeviceSettingsCompanion Function({
      required String key,
      required String value,
      Value<int> rowid,
    });
typedef $$DeviceSettingsTableUpdateCompanionBuilder =
    DeviceSettingsCompanion Function({
      Value<String> key,
      Value<String> value,
      Value<int> rowid,
    });

class $$DeviceSettingsTableFilterComposer
    extends Composer<_$AppDatabase, $DeviceSettingsTable> {
  $$DeviceSettingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DeviceSettingsTableOrderingComposer
    extends Composer<_$AppDatabase, $DeviceSettingsTable> {
  $$DeviceSettingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DeviceSettingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $DeviceSettingsTable> {
  $$DeviceSettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$DeviceSettingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DeviceSettingsTable,
          DeviceSettingRow,
          $$DeviceSettingsTableFilterComposer,
          $$DeviceSettingsTableOrderingComposer,
          $$DeviceSettingsTableAnnotationComposer,
          $$DeviceSettingsTableCreateCompanionBuilder,
          $$DeviceSettingsTableUpdateCompanionBuilder,
          (
            DeviceSettingRow,
            BaseReferences<
              _$AppDatabase,
              $DeviceSettingsTable,
              DeviceSettingRow
            >,
          ),
          DeviceSettingRow,
          PrefetchHooks Function()
        > {
  $$DeviceSettingsTableTableManager(
    _$AppDatabase db,
    $DeviceSettingsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DeviceSettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DeviceSettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DeviceSettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> key = const Value.absent(),
                Value<String> value = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) =>
                  DeviceSettingsCompanion(key: key, value: value, rowid: rowid),
          createCompanionCallback:
              ({
                required String key,
                required String value,
                Value<int> rowid = const Value.absent(),
              }) => DeviceSettingsCompanion.insert(
                key: key,
                value: value,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DeviceSettingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DeviceSettingsTable,
      DeviceSettingRow,
      $$DeviceSettingsTableFilterComposer,
      $$DeviceSettingsTableOrderingComposer,
      $$DeviceSettingsTableAnnotationComposer,
      $$DeviceSettingsTableCreateCompanionBuilder,
      $$DeviceSettingsTableUpdateCompanionBuilder,
      (
        DeviceSettingRow,
        BaseReferences<_$AppDatabase, $DeviceSettingsTable, DeviceSettingRow>,
      ),
      DeviceSettingRow,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $HadithSearchTableManager get hadithSearch =>
      $HadithSearchTableManager(_db, _db.hadithSearch);
  $$HadithsTableTableManager get hadiths =>
      $$HadithsTableTableManager(_db, _db.hadiths);
  $$HadithCollectionsTableTableManager get hadithCollections =>
      $$HadithCollectionsTableTableManager(_db, _db.hadithCollections);
  $$ContentPacksTableTableManager get contentPacks =>
      $$ContentPacksTableTableManager(_db, _db.contentPacks);
  $$HadithCategoriesTableTableManager get hadithCategories =>
      $$HadithCategoriesTableTableManager(_db, _db.hadithCategories);
  $$HadithCategoryLinksTableTableManager get hadithCategoryLinks =>
      $$HadithCategoryLinksTableTableManager(_db, _db.hadithCategoryLinks);
  $$QuranTranslationsTableTableManager get quranTranslations =>
      $$QuranTranslationsTableTableManager(_db, _db.quranTranslations);
  $$TafsirEntriesTableTableManager get tafsirEntries =>
      $$TafsirEntriesTableTableManager(_db, _db.tafsirEntries);
  $$WordTranslationsTableTableManager get wordTranslations =>
      $$WordTranslationsTableTableManager(_db, _db.wordTranslations);
  $$QuranWordsTableTableManager get quranWords =>
      $$QuranWordsTableTableManager(_db, _db.quranWords);
  $AyahSearchTableManager get ayahSearch =>
      $AyahSearchTableManager(_db, _db.ayahSearch);
  $$AyahsTableTableManager get ayahs =>
      $$AyahsTableTableManager(_db, _db.ayahs);
  $$SurahsTableTableManager get surahs =>
      $$SurahsTableTableManager(_db, _db.surahs);
  $$BookmarksTableTableManager get bookmarks =>
      $$BookmarksTableTableManager(_db, _db.bookmarks);
  $$SettingsTableTableManager get settings =>
      $$SettingsTableTableManager(_db, _db.settings);
  $$PlaylistsTableTableManager get playlists =>
      $$PlaylistsTableTableManager(_db, _db.playlists);
  $$PlaylistItemsTableTableManager get playlistItems =>
      $$PlaylistItemsTableTableManager(_db, _db.playlistItems);
  $$TrackStatesTableTableManager get trackStates =>
      $$TrackStatesTableTableManager(_db, _db.trackStates);
  $$ReadingSessionsTableTableManager get readingSessions =>
      $$ReadingSessionsTableTableManager(_db, _db.readingSessions);
  $$HadithBookmarksTableTableManager get hadithBookmarks =>
      $$HadithBookmarksTableTableManager(_db, _db.hadithBookmarks);
  $$TracksTableTableManager get tracks =>
      $$TracksTableTableManager(_db, _db.tracks);
  $$DownloadItemsTableTableManager get downloadItems =>
      $$DownloadItemsTableTableManager(_db, _db.downloadItems);
  $$DeviceSettingsTableTableManager get deviceSettings =>
      $$DeviceSettingsTableTableManager(_db, _db.deviceSettings);
}

class SearchHadithsResult {
  final int id;
  final String collectionId;
  final String hadithKey;
  final String number;
  final String? title;
  final String? titleArabic;
  final String? textArabic;
  final String? textEnglish;
  final String collectionTitle;
  SearchHadithsResult({
    required this.id,
    required this.collectionId,
    required this.hadithKey,
    required this.number,
    this.title,
    this.titleArabic,
    this.textArabic,
    this.textEnglish,
    required this.collectionTitle,
  });
}

class SearchAyahsResult {
  final int surahNumber;
  final int ayahNumber;
  final String arabicText;
  final String? translation;
  final String englishName;
  final String surahName;
  SearchAyahsResult({
    required this.surahNumber,
    required this.ayahNumber,
    required this.arabicText,
    this.translation,
    required this.englishName,
    required this.surahName,
  });
}
