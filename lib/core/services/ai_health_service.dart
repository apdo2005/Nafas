import 'dart:math';

import '../../models/health_models.dart';

class DailyHealthAssessment {
  static const safe = 'آمن';
  static const caution = 'محتاج حرص';
  static const danger = 'خطر';

  final String riskLevel;
  final List<String> dangerousHours;
  final String bestTimeToGoOut;
  final String onePracticalAdvice;
  final String explanation;

  const DailyHealthAssessment({
    required this.riskLevel,
    required this.dangerousHours,
    required this.bestTimeToGoOut,
    required this.onePracticalAdvice,
    required this.explanation,
  });
}

enum _Group { respiratory, heart, allergy, healthy }

enum _Season { winter, spring, summer, autumn }

/// الحدود اللي الحالة دي بتبدأ تتأثر عندها.
class _Sensitivity {
  final _Group group;
  final String label;
  final double aqiLimit;
  final double pm25Limit; // µg/m³
  final double no2Limit; // µg/m³

  const _Sensitivity(
    this.group,
    this.label,
    this.aqiLimit,
    this.pm25Limit,
    this.no2Limit,
  );
}

/// محرك تقييم صحي بالقواعد (Rule-Based)، بيشتغل Offline ومن غير API Key.
class AiHealthService {
  const AiHealthService();

  static const _cautionScore = 0.7;
  static const _dangerScore = 1.0;

  // ---------------- Public API ----------------

  /// بترجع true لو القراءة دي تعدّي حد الأمان لحالة المستخدم.
  bool isDangerous(AirQualityLog log, String conditionType) {
    final sens = _sensitivityFor(conditionType);
    return _score(log, sens, 1.0) >= _dangerScore;
  }

  String _levelFromScore(double score) {
    if (score >= _dangerScore) return DailyHealthAssessment.danger;
    if (score >= _cautionScore) return DailyHealthAssessment.caution;
    return DailyHealthAssessment.safe;
  }

  String riskForReading(
    AirQualityLog log,
    String conditionType, {
    int? lastFeelingLevel,
  }) {
    final sens = _sensitivityFor(conditionType);
    final factor = _symptomFactor(lastFeelingLevel);
    return _levelFromScore(_score(log, sens, factor));
  }

  String riskForAqi(
    num aqi,
    String conditionType, {
    int? lastFeelingLevel,
  }) {
    final sens = _sensitivityFor(conditionType);
    final factor = _symptomFactor(lastFeelingLevel);
    return _levelFromScore((aqi / sens.aqiLimit) * factor);
  }

  String riskForPm25(
    double pm25,
    String conditionType, {
    int? lastFeelingLevel,
  }) {
    final sens = _sensitivityFor(conditionType);
    final factor = _symptomFactor(lastFeelingLevel);
    return _levelFromScore((pm25 / sens.pm25Limit) * factor);
  }

  String riskForNo2(
    double no2,
    String conditionType, {
    int? lastFeelingLevel,
  }) {
    final sens = _sensitivityFor(conditionType);
    final factor = _symptomFactor(lastFeelingLevel);
    return _levelFromScore((no2 / sens.no2Limit) * factor);
  }

  String mainPollutant(AirQualityLog log, String conditionType) {
    final sens = _sensitivityFor(conditionType);
    final pmRatio = log.pm25 / sens.pm25Limit;
    final no2Ratio = log.no2 / sens.no2Limit;
    final aqiRatio = log.aqi / sens.aqiLimit;

    if (pmRatio >= no2Ratio && pmRatio >= aqiRatio) return 'PM2.5';
    if (no2Ratio >= pmRatio && no2Ratio >= aqiRatio) return 'NO2';
    return 'AQI';
  }

  DailyHealthAssessment assess({
    required String conditionType,
    required AirQualityLog current,
    required List<AirQualityLog> next24Hours,
    int? lastFeelingLevel,
    DateTime? now,
  }) {
    final sens = _sensitivityFor(conditionType);
    final symptomFactor = _symptomFactor(lastFeelingLevel);
    final season = _seasonOf((now ?? DateTime.now()).month);

    final day = [current, ...next24Hours];
    final scores = [for (final r in day) _score(r, sens, symptomFactor)];

    final currentScore = scores.first;
    final peakScore = scores.reduce(max);
    final peakReading = day[scores.indexOf(peakScore)];
    final dangerCount = scores.where((s) => s >= _dangerScore).length;

    final String risk;
    if (currentScore >= _dangerScore || dangerCount >= 4) {
      risk = DailyHealthAssessment.danger;
    } else if (currentScore >= _cautionScore || peakScore >= _dangerScore) {
      risk = DailyHealthAssessment.caution;
    } else {
      risk = DailyHealthAssessment.safe;
    }

    return DailyHealthAssessment(
      riskLevel: risk,
      dangerousHours: _dangerousHours(day, scores),
      bestTimeToGoOut: _bestTimeToGoOut(day, scores, current.date),
      onePracticalAdvice: _advice(
        sens,
        season,
        risk,
        lastFeelingLevel,
        // لو الخطر جاي بعدين مش دلوقتي، بنقول للمستخدم إمتى بيبدأ.
        currentScore >= _dangerScore ? null : _firstDangerHour(day, scores),
      ),
      explanation: _explanation(current, sens, season, risk, peakReading),
    );
  }

  // ---------------- Scoring ----------------

  /// score = أعلى نسبة بين (القراءة ÷ حد الحالة) × معامل الأعراض.
  /// 1.0 أو أكتر يعني إن القراءة عدّت الحد اللي الحالة دي بتتأثر عنده.
  double _score(AirQualityLog r, _Sensitivity s, double symptomFactor) {
    final ratio = [
      r.aqi / s.aqiLimit,
      r.pm25 / s.pm25Limit,
      r.no2 / s.no2Limit,
    ].reduce(max);
    return ratio * symptomFactor;
  }

  /// الحدود مأخوذة من نفس شرايح الـ European AQI اللي Open-Meteo بيستخدمها:
  ///   AQI 60  ⇔ PM2.5 25 ⇔ NO2 120  (بداية "سيئ")      → الربو/الصدر/القلب
  ///   AQI 80  ⇔ PM2.5 50 ⇔ NO2 230  (بداية "سيئ جداً") → الحساسية
  ///   AQI 100 ⇔ PM2.5 75 ⇔ NO2 340  (بداية "خطير")     → الشخص السليم
  _Sensitivity _sensitivityFor(String conditionType) {
    final c = conditionType.toLowerCase();
    bool has(List<String> keys) => keys.any(c.contains);

    if (has(['asthma', 'ربو'])) {
      return const _Sensitivity(_Group.respiratory, 'ربو', 60, 25, 120);
    }
    if (has(['copd', 'chest', 'lung', 'صدر', 'رئ'])) {
      return const _Sensitivity(_Group.respiratory, 'مرض صدري', 60, 25, 120);
    }
    if (has(['heart', 'cardio', 'قلب'])) {
      return const _Sensitivity(_Group.heart, 'قلب', 60, 25, 120);
    }
    if (has(['allerg', 'حساسي'])) {
      return const _Sensitivity(_Group.allergy, 'حساسية', 80, 50, 230);
    }
    return const _Sensitivity(_Group.healthy, 'سليم', 100, 75, 340);
  }

  /// لو المستخدم تعبان أصلاً، نفس الجو بيأثر عليه أكتر.
  double _symptomFactor(int? feelingLevel) => switch (feelingLevel) {
    SymptomLog.bad => 1.25,
    SymptomLog.moderate => 1.1,
    _ => 1.0,
  };

  _Season _seasonOf(int month) => switch (month) {
    12 || 1 || 2 => _Season.winter,
    3 || 4 || 5 => _Season.spring,
    6 || 7 || 8 => _Season.summer,
    _ => _Season.autumn,
  };

  // ---------------- Hours ----------------

  /// أخطر 4 ساعات (اللي عدّت الحد بس)، مترتبة حسب الوقت.
  List<String> _dangerousHours(List<AirQualityLog> day, List<double> scores) {
    final indices = [
      for (var i = 0; i < day.length; i++)
        if (scores[i] >= _dangerScore) i,
    ]..sort((a, b) => scores[b].compareTo(scores[a]));

    final top = indices.take(4).toList()..sort();
    return [for (final i in top) _formatHour(day[i].hour)];
  }

  /// أنضف ساعتين ورا بعض بين 6 الصبح و9 بالليل.
  String _bestTimeToGoOut(
    List<AirQualityLog> day,
    List<double> scores,
    String today,
  ) {
    int? bestStart;
    var bestAvg = double.infinity;

    for (var i = 0; i < day.length - 1; i++) {
      final a = day[i], b = day[i + 1];
      final consecutive = a.date == b.date && b.hour == a.hour + 1;
      final daytime = a.hour >= 6 && b.hour <= 20;
      if (!consecutive || !daytime) continue;

      final avg = (scores[i] + scores[i + 1]) / 2;
      if (avg < bestAvg) {
        bestAvg = avg;
        bestStart = i;
      }
    }

    if (bestStart == null) return 'مفيش بيانات كفاية لتحديد وقت مناسب.';

    final start = day[bestStart];
    final when = start.date == today ? 'النهاردة' : 'بكرة';
    final range =
        'من ${_formatHour(start.hour)} لـ ${_formatHour((start.hour + 2) % 24)}';

    if (bestAvg >= _dangerScore) {
      return 'مفيش وقت آمن فعلاً، ولو لازم تخرج يبقى $when $range وبكمامة N95.';
    }
    return '$when $range';
  }

  String _formatHour(int hour) {
    final h12 = hour % 12 == 0 ? 12 : hour % 12;
    final period = hour < 12 ? 'ص' : 'م';
    return '${h12.toString().padLeft(2, '0')}:00 $period';
  }

  // ---------------- Advice ----------------

  static const _seasonalAdvice = <_Group, Map<_Season, String>>{
    _Group.respiratory: {
      _Season.winter:
          'الهوا البارد بيضيّق الشعب الهوائية: غطّي بقك ومناخيرك بكوفية وانت خارج عشان النفس يدفى قبل ما يوصل صدرك.',
      _Season.spring:
          'موسم الخماسين والتراب: اقفل الشبابيك وقت الرياح وخلي البخاخة في جيبك على طول.',
      _Season.summer:
          'الحر والأوزون بيعلوا الضهر: خلي خروجك الصبح بدري واشرب مية كتير عشان الإفرازات ما تتقلش.',
      _Season.autumn:
          'ده موسم حرق قش الرز: لو شميت ريحة دخان اقفل الشبابيك فوراً وشغّل منقي الهوا لو عندك.',
    },
    _Group.heart: {
      _Season.winter:
          'البرد بيضيّق الأوعية الدموية ويتعب القلب: البس طبقات واتجنب أي مجهود عنيف الصبح بدري.',
      _Season.spring:
          'التراب بيزود الالتهابات اللي بتتعب القلب: امشي في أماكن مقفولة وقت الرياح وخد أدويتك في مواعيدها.',
      _Season.summer:
          'الحر بيجهد القلب: ما تخرجش من 12 الضهر لـ 4 العصر، واشرب مية على فترات.',
      _Season.autumn:
          'دخان السحابة السودا بيرفع الضغط على القلب: قلل المشي جنب الطرق المزدحمة بالليل.',
    },
    _Group.allergy: {
      _Season.winter:
          'في الشتا الحساسية بتيجي من التراب والعفن جوه البيت: هوّي الأوضة وقت الضهر لما الهوا يكون أنضف.',
      _Season.spring:
          'حبوب اللقاح في عزّها: اغسل وشك وغيّر هدومك أول ما ترجع البيت.',
      _Season.summer:
          'التكييف المتسخ بيهيّج الحساسية: نضّف فلتر التكييف كل أسبوعين.',
      _Season.autumn:
          'تقلب الجو بيهيّج الجيوب الأنفية: اغسل مناخيرك بمحلول ملحي الصبح وبالليل.',
    },
    _Group.healthy: {
      _Season.winter:
          'استغل ساعات الضهر المشمسة في المشي، وابعد عن الطرق الزحمة وقت الذروة.',
      _Season.spring:
          'لو فيه رياح محمّلة تراب، أجّل الرياضة في الشارع ليوم تاني.',
      _Season.summer: 'خلي رياضتك الصبح بدري قبل ما الأوزون يعلى مع الشمس.',
      _Season.autumn: 'لو الجو فيه شبورة دخان بالليل، خلي رياضتك جوه البيت.',
    },
  };

  String? _firstDangerHour(List<AirQualityLog> day, List<double> scores) {
    final i = scores.indexWhere((s) => s >= _dangerScore);
    return i == -1 ? null : _formatHour(day[i].hour);
  }

  String _advice(
    _Sensitivity s,
    _Season season,
    String risk,
    int? lastFeeling,
    String? dangerStartsAt,
  ) {
    final sensitive = s.group != _Group.healthy;

    if (lastFeeling == SymptomLog.bad && sensitive) {
      return s.group == _Group.respiratory
          ? 'إنت سجلت إنك تعبان: خلي البخاخة معاك طول اليوم، ولو النهجان زاد أو البخاخة ما جابتش نتيجة كلم دكتورك فوراً.'
          : 'إنت سجلت إنك تعبان: خليك في البيت النهاردة، ولو حسيت بضيق في الصدر أو دوخة كلم دكتورك فوراً.';
    }

    if (risk == DailyHealthAssessment.danger && dangerStartsAt != null) {
      return 'الهوا هيبقى فوق حد الأمان لحالتك من حوالي $dangerStartsAt: '
          'خلّص مشاويرك قبلها واقفل الشبابيك'
          '${sensitive ? '، وخلي علاجك جنبك.' : '، وأجّل الرياضة في الشارع.'}';
    }

    if (risk == DailyHealthAssessment.danger) {
      return sensitive
          ? 'الجو فوق حد الأمان لحالتك: خليك في البيت والشبابيك مقفولة، ولو لازم تخرج البس كمامة N95 وخد علاجك الوقائي.'
          : 'التلوث عالي حتى للشخص السليم: أجّل أي رياضة في الشارع، ولو خرجت البس كمامة.';
    }

    return _seasonalAdvice[s.group]![season]!;
  }

  // ---------------- Explanation ----------------

  /// لو اليوم مش آمن بنشرح أسوأ ساعة، مش الساعة الحالية بس.
  String _explanation(
    AirQualityLog current,
    _Sensitivity s,
    _Season season,
    String risk,
    AirQualityLog peak,
  ) {
    final r = risk == DailyHealthAssessment.safe ? current : peak;
    final isPeak = r.date != current.date || r.hour != current.hour;
    final whenLabel =
        isPeak ? 'في ذروة اليوم (${_formatHour(r.hour)})' : 'النهاردة';
    final pmRatio = r.pm25 / s.pm25Limit;
    final no2Ratio = r.no2 / s.no2Limit;
    final aqiRatio = r.aqi / s.aqiLimit;

    final String cause;
    if (max(aqiRatio, max(pmRatio, no2Ratio)) < 0.5) {
      cause =
          'الهوا $whenLabel نضيف نسبياً (AQI ${r.aqi}) والرياح بتشتت الملوثات كويس.';
    } else if (no2Ratio > pmRatio) {
      cause =
          'نسبة ثاني أكسيد النيتروجين عالية $whenLabel (${r.no2.toStringAsFixed(0)} µg/m³) ودي جاية من عوادم العربيات، وبتزيد وقت الزحمة الصبح وبالليل.';
    } else {
      final pm = r.pm25.toStringAsFixed(0);
      cause = switch (season) {
        _Season.winter =>
          'الهوا $whenLabel محمّل بذرات دقيقة (PM2.5 = $pm) بسبب سكون الرياح في الشتا، والهوا البارد بيحبس الدخان والتراب قريب من الأرض.',
        _Season.spring =>
          'الهوا $whenLabel محمّل بذرات دقيقة (PM2.5 = $pm) بسبب التراب اللي بتشيله رياح الربيع والخماسين.',
        _Season.summer =>
          'الهوا $whenLabel محمّل بذرات دقيقة (PM2.5 = $pm) بسبب الحر والتراب العالق مع قلة الأمطار.',
        _Season.autumn =>
          'الهوا $whenLabel محمّل بذرات دقيقة (PM2.5 = $pm) غالباً بسبب حرق المخلفات الزراعية وسكون الهوا بالليل.',
      };
    }

    final peakTime = _formatHour(peak.hour);
    final impact = switch (risk) {
      DailyHealthAssessment.danger =>
        'وبالنسبة لحالتك (${s.label}) المستويات دي فوق الحد المسموح ليك، وأسوأ وقت حوالي $peakTime.',
      DailyHealthAssessment.caution =>
        'وبالنسبة لحالتك (${s.label}) المستويات قريبة من الحد اللي بتتأثر عنده، فخلي بالك وقت الذروة حوالي $peakTime.',
      _ =>
        'وبالنسبة لحالتك (${s.label}) المستويات تحت حد التأثير، فيومك عادي إن شاء الله.',
    };

    return '$cause\n$impact';
  }
}
