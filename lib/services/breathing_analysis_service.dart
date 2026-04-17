import 'dart:math';

/// ============================================================
///  ADVANCED BREATHING ANALYSIS ENGINE v3.0
/// ============================================================
///
///  Multi-domain DSP analysis using REAL microphone amplitude
///  data (dBFS) collected at ~10 Hz during a 10-second window.
///
///  Metrics computed:
///   1. Noise-floor calibration (first 10% of samples)
///   2. Breathing Rate — 3 independent estimators + weighted fusion
///   3. Inspiratory-to-Expiratory ratio (I:E ratio)
///   4. Amplitude Modulation Depth (AMD) — effort estimation
///   5. Spectral Entropy — regularity of breathing pattern
///   6. Approximate Entropy (ApEn) — signal complexity / chaos
///   7. Hurst Exponent (R/S analysis) — persistence / long-range correlation
///   8. Zero-Crossing Rate — high-frequency vocal-cord/wheeze proxy
///   9. Signal Kurtosis & Skewness — distribution shape
///  10. RMS Energy & Dynamic Range
///  11. Rhythm Consistency (CV of inter-peak intervals)
///  12. Confidence Score — multi-factor weighted scoring
///
///  Classification uses a multi-dimensional risk matrix that
///  combines breathing rate, rhythm irregularity, spectral
///  entropy, amplitude chaos, and kurtosis to score severity.
/// ============================================================
class BreathingAnalysisService {
  static const double _calibrationFraction = 0.10;
  static const double _minSnr = 0.025;
  static const double _sampleRate = 10.0; // Hz

  // ----------------------------------------------------------------
  //  PUBLIC ENTRY POINT
  // ----------------------------------------------------------------
  static BreathingAnalysisResult analyze(List<double> rawDbSamples) {
    if (rawDbSamples.isEmpty || rawDbSamples.length < 10) {
      return BreathingAnalysisResult(
        breathingRate: 0, status: 'No Data', severity: 0,
        pattern: 'Insufficient recording data. Please try again.',
        confidence: 0.0, metrics: {}, signalDetected: false,
      );
    }

    // ── STEP 1: Convert dBFS → linear amplitude [0, 1] ──────────────
    final amplitudes = rawDbSamples.map((db) {
      final clamped = db.clamp(-60.0, 0.0);
      return ((clamped + 60.0) / 60.0).clamp(0.0, 1.0);
    }).toList();

    // ── STEP 2: Noise-floor calibration ─────────────────────────────
    final calCount = max(5, (amplitudes.length * _calibrationFraction).round());
    final calSamples = amplitudes.sublist(0, min(calCount, amplitudes.length));
    final noiseFloor = _mean(calSamples);
    final noiseStd = _stdDev(calSamples);

    // ── STEP 3: Noise subtraction → signal-above-noise ──────────────
    final san = amplitudes.map((a) => (a - noiseFloor).clamp(0.0, 1.0)).toList();

    // ── STEP 4: Signal presence check ───────────────────────────────
    final maxSan = san.reduce(max);
    final avgSan = _mean(san);
    final sanStd = _stdDev(san);
    final snr = maxSan;

    if (snr < _minSnr && sanStd < 0.01) {
      return BreathingAnalysisResult(
        breathingRate: 0, status: 'No Signal', severity: 0,
        pattern: 'No breathing detected. Ensure microphone is uncovered and breathe audibly.',
        confidence: 0.0, signalDetected: false,
        metrics: _noSignalMetrics(noiseFloor, noiseStd, maxSan, avgSan, sanStd, snr, rawDbSamples),
      );
    }

    // ── STEP 5: Smooth for peak detection ───────────────────────────
    final smoothed = _smooth(san, windowSize: 5);

    // ── STEP 6: Peak detection ───────────────────────────────────────
    final peaks = _detectPeaks(smoothed, noiseStd);
    final valleys = _detectValleys(smoothed, noiseStd);

    // ── STEP 7: Three breathing-rate estimators ──────────────────────
    final dur = smoothed.length / _sampleRate;
    final rateA = (peaks.length / dur * 60.0).clamp(0.0, 60.0);
    double rateB = 0.0;
    if (peaks.length >= 2) {
      final avgInterval = (peaks.last - peaks.first) / (peaks.length - 1) / _sampleRate;
      if (avgInterval > 0) rateB = (60.0 / avgInterval).clamp(0.0, 60.0);
    }
    final rateC = smoothed.length >= 30 ? _autocorrelationRate(smoothed, _sampleRate) : 0.0;

    double weightedRate;
    if (peaks.length >= 3) {
      weightedRate = rateA * 0.30 + rateB * 0.35 + rateC * 0.35;
    } else if (peaks.length >= 2) {
      weightedRate = rateA * 0.25 + rateB * 0.30 + rateC * 0.45;
    } else if (peaks.length == 1) {
      weightedRate = rateC > 0 ? rateC * 0.7 + rateA * 0.3 : rateA;
    } else {
      if (rateC > 0) {
        weightedRate = rateC;
      } else {
        return BreathingAnalysisResult(
          breathingRate: 0, status: 'Unclear', severity: 0,
          pattern: 'Signal detected but no clear breathing pattern. Breathe more steadily.',
          confidence: 0.1, signalDetected: true,
          metrics: {'noiseFloor': noiseFloor, 'snr': snr, 'peakCount': 0, 'rateAutocorr': rateC},
        );
      }
    }
    final finalRate = weightedRate.round().clamp(8, 55);

    // ── STEP 8: Advanced metrics ──────────────────────────────────────

    // 8a. I:E Ratio (Inspiratory vs Expiratory time)
    final ieRatio = _computeIERatio(smoothed, peaks, valleys);

    // 8b. Amplitude Modulation Depth — breathing effort indicator
    final amd = _amplitudeModulationDepth(smoothed, peaks, valleys);

    // 8c. Spectral Entropy — 0 = periodic, 1 = noise-like
    final specEntropy = _spectralEntropy(san);

    // 8d. Approximate Entropy — signal complexity / chaos
    final apEn = _approximateEntropy(san, m: 2, r: 0.2 * sanStd);

    // 8e. Hurst Exponent (R/S analysis) — persistence
    final hurst = _hurstExponent(san);

    // 8f. Zero-Crossing Rate — high-freq vocal / wheeze proxy
    final zcr = _zeroCrossingRate(san);

    // 8g. Kurtosis & Skewness — signal distribution shape
    final kurtosis = _kurtosis(san);
    final skewness = _skewness(san);

    // 8h. RMS Energy & Dynamic Range
    final rmsEnergy = _rmsEnergy(san);
    final dynamicRange = _dynamicRange(amplitudes);

    // 8i. Signal Strength (normalized above noise, 0–100%)
    final signalStrength = (avgSan * 2.0).clamp(0.0, 1.0);

    // 8j. Rhythm Consistency
    final rhythmMap = _rhythmConsistency(peaks, smoothed.length);
    final rhythmConsistency = rhythmMap['consistency']!;
    final breathingCV = rhythmMap['cv']!;

    // 8k. Inhalation-Exhalation symmetry
    final ieSymmetry = _ieSymmetry(ieRatio);

    // ── STEP 9: Multi-dimensional classification ──────────────────────
    final classification = _classify(
      rate: finalRate,
      variance: _variance(san),
      rmsEnergy: rmsEnergy,
      rhythmConsistency: rhythmConsistency,
      snr: snr,
      specEntropy: specEntropy,
      apEn: apEn,
      hurst: hurst,
      kurtosis: kurtosis,
      amd: amd,
      ieRatio: ieRatio,
      breathingCV: breathingCV,
    );

    // ── STEP 10: Confidence score ─────────────────────────────────────
    final confidence = _confidence(
      snr: snr, peakCount: peaks.length, sampleCount: smoothed.length,
      rhythmConsistency: rhythmConsistency, specEntropy: specEntropy, hurst: hurst,
    );

    return BreathingAnalysisResult(
      breathingRate: finalRate,
      status: classification['status']!,
      severity: int.parse(classification['severity']!),
      pattern: classification['pattern']!,
      confidence: confidence,
      signalDetected: true,
      metrics: {
        // Signal health
        'noiseFloor': noiseFloor,
        'noiseStdDev': noiseStd,
        'signalStrength': signalStrength,
        'snr': snr,
        'dynamicRange': dynamicRange,
        'avgDb': rawDbSamples.reduce((a, b) => a + b) / rawDbSamples.length,
        'rmsEnergy': rmsEnergy,
        'rawSamples': rawDbSamples.length.toDouble(),
        // Rate estimators
        'peakCount': peaks.length.toDouble(),
        'rateFromPeaks': rateA,
        'rateFromIntervals': rateB,
        'rateFromAutocorr': rateC,
        'weightedRate': weightedRate,
        // Rhythm & pattern
        'rhythmConsistency': rhythmConsistency,
        'breathingCV': breathingCV,
        'ieRatio': ieRatio,
        'ieSymmetry': ieSymmetry,
        'amd': amd,
        // Signal complexity
        'spectralEntropy': specEntropy,
        'approximateEntropy': apEn,
        'hurstExponent': hurst,
        'zeroCrossingRate': zcr,
        'kurtosis': kurtosis,
        'skewness': skewness,
        'amplitudeVariance': _variance(san),
        // Severity risk factors (for UI display)
        'riskScore': double.parse(classification['severity']!),
        'breathingPattern': 0, // encoded: 0=normal,1=rapid,2=irregular,3=labored
      },
    );
  }

  // ================================================================
  //  ADVANCED METRIC COMPUTATIONS
  // ================================================================

  /// Computes I:E ratio from breathing peaks and valleys.
  /// Normal I:E ≈ 1:2 (0.5). >0.7 suggests air-trapping/obstruction.
  static double _computeIERatio(List<double> signal, List<int> peaks, List<int> valleys) {
    if (peaks.length < 2 || valleys.isEmpty) return 0.5;

    double totalInspiratory = 0;
    double totalExpiratory = 0;
    int pairs = 0;

    for (int pi = 0; pi < peaks.length - 1; pi++) {
      final p = peaks[pi];
      final nextP = peaks[pi + 1];
      // Find the valley between these two peaks
      final vInRange = valleys.where((v) => v > p && v < nextP).toList();
      if (vInRange.isEmpty) continue;
      final v = vInRange.first;
      // Inspiration: from valley to peak
      final insTime = (v - p).abs().toDouble();
      // Expiration: from peak to valley
      final expTime = (nextP - v).toDouble();
      if (expTime > 0) {
        totalInspiratory += insTime;
        totalExpiratory += expTime;
        pairs++;
      }
    }

    if (pairs == 0 || totalExpiratory == 0) return 0.5;
    return (totalInspiratory / totalExpiratory).clamp(0.1, 3.0);
  }

  /// I:E symmetry: 1.0 = perfect, <0.5 = very asymmetric
  static double _ieSymmetry(double ieRatio) {
    final deviation = (ieRatio - 0.5).abs();
    return (1.0 - deviation * 2.0).clamp(0.0, 1.0);
  }

  /// Amplitude Modulation Depth — ratio of peak-to-valley amplitude.
  /// Low AMD → weak/shallow breathing. High AMD → deep or labored.
  static double _amplitudeModulationDepth(List<double> signal, List<int> peaks, List<int> valleys) {
    if (peaks.isEmpty || valleys.isEmpty) return 0.0;
    final avgPeak = peaks.map((i) => signal[i]).reduce((a, b) => a + b) / peaks.length;
    final avgValley = valleys.map((i) => signal[i]).reduce((a, b) => a + b) / valleys.length;
    if (avgPeak == 0) return 0.0;
    return ((avgPeak - avgValley) / avgPeak).clamp(0.0, 1.0);
  }

  /// Spectral Entropy via DFT power spectrum.
  /// 0.0 = single-frequency (very periodic), 1.0 = white noise.
  /// Healthy breathing ≈ 0.3–0.55. Wheezy/irregular > 0.7.
  static double _spectralEntropy(List<double> signal) {
    if (signal.length < 8) return 0.5;
    final n = signal.length;
    final power = List<double>.filled(n ~/ 2, 0.0);
    double totalPower = 0;

    for (int k = 0; k < n ~/ 2; k++) {
      double re = 0, im = 0;
      for (int t = 0; t < n; t++) {
        final angle = -2.0 * pi * k * t / n;
        re += signal[t] * cos(angle);
        im += signal[t] * sin(angle);
      }
      power[k] = re * re + im * im;
      totalPower += power[k];
    }

    if (totalPower == 0) return 0.5;
    double entropy = 0;
    for (int k = 0; k < power.length; k++) {
      final p = power[k] / totalPower;
      if (p > 1e-12) entropy -= p * log(p);
    }
    final maxEntropy = log(power.length.toDouble());
    return maxEntropy > 0 ? (entropy / maxEntropy).clamp(0.0, 1.0) : 0.5;
  }

  /// Approximate Entropy (ApEn) — measures regularity of signal.
  /// Lower = more regular (healthy). Higher = more chaotic. Uses m=2, r=tolerance.
  static double _approximateEntropy(List<double> signal, {int m = 2, double r = 0.05}) {
    final n = signal.length;
    if (n < m + 2) return 0.0;
    final tolerance = r < 0.001 ? 0.05 : r;

    double _phi(int m) {
      int count = 0;
      for (int i = 0; i <= n - m; i++) {
        for (int j = 0; j <= n - m; j++) {
          if (i == j) continue;
          bool match = true;
          for (int k = 0; k < m; k++) {
            if ((signal[i + k] - signal[j + k]).abs() > tolerance) { match = false; break; }
          }
          if (match) count++;
        }
      }
      final C = count / ((n - m + 1).toDouble() * (n - m).toDouble());
      return C > 0 ? log(C) : -5.0;
    }

    final result = (_phi(m) - _phi(m + 1)).abs();
    return result.clamp(0.0, 3.0);
  }

  /// Hurst Exponent via R/S analysis.
  /// H ≈ 0.5 → random walk. H > 0.5 → persistent (breathing momentum).
  /// H < 0.5 → anti-persistent (very irregular, rapid direction changes).
  static double _hurstExponent(List<double> signal) {
    final n = signal.length;
    if (n < 8) return 0.5;

    final sizes = <int>[];
    int s = 4;
    while (s <= n ~/ 2) { sizes.add(s); s = (s * 1.5).round(); }
    if (sizes.isEmpty) return 0.5;

    final rsValues = <double>[];
    for (final size in sizes) {
      final segments = n ~/ size;
      if (segments == 0) continue;
      double rsSum = 0;
      int validSegs = 0;
      for (int seg = 0; seg < segments; seg++) {
        final sub = signal.sublist(seg * size, (seg + 1) * size);
        final m = _mean(sub);
        List<double> devCum = [];
        double cum = 0;
        for (final v in sub) { cum += v - m; devCum.add(cum); }
        final R = devCum.reduce(max) - devCum.reduce(min);
        final S = _stdDev(sub);
        if (S > 0) { rsSum += R / S; validSegs++; }
      }
      if (validSegs > 0) rsValues.add(rsSum / validSegs);
    }

    if (rsValues.length < 2) return 0.5;
    // Linear regression of log(RS) vs log(size)
    final logSizes = sizes.sublist(0, rsValues.length).map((s) => log(s.toDouble())).toList();
    final logRS = rsValues.map((v) => log(v + 1e-10)).toList();
    return _linearSlope(logSizes, logRS).clamp(0.0, 1.0);
  }

  /// Zero-Crossing Rate — high values indicate high-frequency components (wheeze proxy).
  static double _zeroCrossingRate(List<double> signal) {
    if (signal.length < 2) return 0.0;
    final mean = _mean(signal);
    int crossings = 0;
    for (int i = 1; i < signal.length; i++) {
      if ((signal[i] - mean) * (signal[i - 1] - mean) < 0) crossings++;
    }
    return crossings / (signal.length - 1.0);
  }

  /// Kurtosis — peakedness of amplitude distribution.
  /// Normal ≈ 3. High kurtosis → impulse-like (cough bursts, wheeze spikes).
  static double _kurtosis(List<double> signal) {
    if (signal.length < 4) return 3.0;
    final m = _mean(signal);
    final s = _stdDev(signal);
    if (s < 1e-10) return 3.0;
    final n = signal.length.toDouble();
    final fourthMoment = signal.map((v) => pow((v - m) / s, 4).toDouble()).reduce((a, b) => a + b) / n;
    return fourthMoment.clamp(1.0, 20.0);
  }

  /// Skewness — asymmetry of amplitude distribution.
  /// Positive skew → long inhalation tail. Negative → long exhalation tail.
  static double _skewness(List<double> signal) {
    if (signal.length < 3) return 0.0;
    final m = _mean(signal);
    final s = _stdDev(signal);
    if (s < 1e-10) return 0.0;
    final n = signal.length.toDouble();
    final thirdMoment = signal.map((v) => pow((v - m) / s, 3).toDouble()).reduce((a, b) => a + b) / n;
    return thirdMoment.clamp(-5.0, 5.0);
  }

  /// Dynamic Range in dB between loudest and quietest samples.
  static double _dynamicRange(List<double> amplitudes) {
    if (amplitudes.isEmpty) return 0.0;
    final maxA = amplitudes.reduce(max);
    final minA = amplitudes.reduce(min);
    if (maxA < 1e-10) return 0.0;
    return (20.0 * log(maxA / (minA + 1e-10)) / ln10).clamp(0.0, 60.0);
  }

  /// RMS Energy of the noise-subtracted signal
  static double _rmsEnergy(List<double> signal) {
    if (signal.isEmpty) return 0.0;
    final sumSq = signal.map((s) => s * s).reduce((a, b) => a + b);
    return sqrt(sumSq / signal.length);
  }

  // ================================================================
  //  CORE DSP HELPERS
  // ================================================================

  static double _mean(List<double> v) =>
      v.isEmpty ? 0.0 : v.reduce((a, b) => a + b) / v.length;

  static double _stdDev(List<double> values) {
    if (values.isEmpty) return 0.0;
    final m = _mean(values);
    return sqrt(values.map((v) => (v - m) * (v - m)).reduce((a, b) => a + b) / values.length);
  }

  static double _variance(List<double> values) {
    final s = _stdDev(values);
    return s * s;
  }

  static List<double> _smooth(List<double> data, {int windowSize = 5}) {
    final result = <double>[];
    final half = windowSize ~/ 2;
    for (int i = 0; i < data.length; i++) {
      double sum = 0; int count = 0;
      for (int j = i - half; j <= i + half; j++) {
        if (j >= 0 && j < data.length) { sum += data[j]; count++; }
      }
      result.add(sum / count);
    }
    return result;
  }

  static List<int> _detectPeaks(List<double> signal, double noiseStd) {
    if (signal.length < 5) return [];
    final mean = _mean(signal);
    final sigStd = _stdDev(signal);
    final threshold = mean + max(1.2 * noiseStd, 0.4 * sigStd);
    const minDist = 6;
    final peaks = <int>[];
    for (int i = 2; i < signal.length - 2; i++) {
      if (signal[i] > threshold &&
          signal[i] >= signal[i - 1] && signal[i] >= signal[i - 2] &&
          signal[i] >= signal[i + 1] && signal[i] >= signal[i + 2]) {
        if (peaks.isEmpty || (i - peaks.last) >= minDist) peaks.add(i);
      }
    }
    return peaks;
  }

  static List<int> _detectValleys(List<double> signal, double noiseStd) {
    if (signal.length < 5) return [];
    final mean = _mean(signal);
    const minDist = 6;
    final valleys = <int>[];
    for (int i = 2; i < signal.length - 2; i++) {
      if (signal[i] < mean &&
          signal[i] <= signal[i - 1] && signal[i] <= signal[i - 2] &&
          signal[i] <= signal[i + 1] && signal[i] <= signal[i + 2]) {
        if (valleys.isEmpty || (i - valleys.last) >= minDist) valleys.add(i);
      }
    }
    return valleys;
  }

  static double _autocorrelationRate(List<double> signal, double sampleRate) {
    final mean = _mean(signal);
    final centered = signal.map((s) => s - mean).toList();
    double bestCorr = -1.0;
    int bestLag = 0;
    final minLag = max(6, (sampleRate * 1.2).round());
    final maxLag = min((sampleRate * 7.5).round(), centered.length ~/ 2);
    for (int lag = minLag; lag <= maxLag; lag++) {
      double corr = 0, norm1 = 0, norm2 = 0;
      for (int i = 0; i < centered.length - lag; i++) {
        corr += centered[i] * centered[i + lag];
        norm1 += centered[i] * centered[i];
        norm2 += centered[i + lag] * centered[i + lag];
      }
      final normFactor = sqrt(norm1 * norm2);
      final nc = normFactor > 0 ? corr / normFactor : 0.0;
      if (nc > bestCorr) { bestCorr = nc; bestLag = lag; }
    }
    if (bestCorr > 0.12 && bestLag > 0) {
      return (60.0 / (bestLag / sampleRate)).clamp(8.0, 55.0);
    }
    return 0.0;
  }

  static Map<String, double> _rhythmConsistency(List<int> peaks, int totalSamples) {
    if (peaks.length < 3) return {'consistency': 0.4, 'cv': 1.0};
    final intervals = <double>[];
    for (int i = 1; i < peaks.length; i++) {
      intervals.add((peaks[i] - peaks[i - 1]).toDouble());
    }
    final avg = _mean(intervals);
    final std = _stdDev(intervals);
    final cv = avg > 0 ? std / avg : 1.0;
    final consistency = (1.0 - (cv / 0.5)).clamp(0.0, 1.0);
    return {'consistency': consistency, 'cv': cv};
  }

  static double _linearSlope(List<double> x, List<double> y) {
    final n = min(x.length, y.length).toDouble();
    if (n < 2) return 0.5;
    final sumX = x.reduce((a, b) => a + b);
    final sumY = y.reduce((a, b) => a + b);
    double sumXY = 0, sumX2 = 0;
    for (int i = 0; i < n.toInt(); i++) { sumXY += x[i] * y[i]; sumX2 += x[i] * x[i]; }
    final denom = n * sumX2 - sumX * sumX;
    return denom != 0 ? (n * sumXY - sumX * sumY) / denom : 0.5;
  }

  static Map<String, double> _noSignalMetrics(
      double nf, double ns, double ms, double as, double ss, double snr, List<double> raw) => {
    'noiseFloor': nf, 'noiseStdDev': ns, 'maxSignalAboveNoise': ms,
    'avgSignalAboveNoise': as, 'signalStdDev': ss, 'snr': snr,
    'rawSamples': raw.length.toDouble(),
    'avgDb': raw.isEmpty ? -60.0 : raw.reduce((a, b) => a + b) / raw.length,
  };

  // ================================================================
  //  MULTI-DIMENSIONAL CLASSIFICATION
  // ================================================================
  static Map<String, String> _classify({
    required int rate,
    required double variance,
    required double rmsEnergy,
    required double rhythmConsistency,
    required double snr,
    required double specEntropy,
    required double apEn,
    required double hurst,
    required double kurtosis,
    required double amd,
    required double ieRatio,
    required double breathingCV,
  }) {
    // ── Base classification from breathing rate ──────────────────────
    String status; int baseSev; String pattern;
    if (rate <= 12) {
      status = 'Normal'; baseSev = 1; pattern = 'Resting / very calm breathing';
    } else if (rate <= 16) {
      status = 'Normal'; baseSev = 2; pattern = 'Normal calm breathing';
    } else if (rate <= 20) {
      status = 'Normal'; baseSev = 3; pattern = 'Normal steady breathing';
    } else if (rate <= 24) {
      status = 'Elevated'; baseSev = 4; pattern = 'Slightly elevated breathing rate';
    } else if (rate <= 28) {
      status = 'High'; baseSev = 6; pattern = 'Rapid breathing pattern';
    } else if (rate <= 35) {
      status = 'High Risk'; baseSev = 8; pattern = 'Very rapid, labored breathing';
    } else {
      status = 'High Risk'; baseSev = 9; pattern = 'Severely rapid breathing — possible respiratory distress';
    }

    // ── Risk factor adjustments ──────────────────────────────────────
    double adj = 0.0;
    final List<String> flags = [];

    // Rhythm irregularity
    if (rhythmConsistency < 0.25) {
      adj += 2.0; flags.add('highly irregular rhythm');
    } else if (rhythmConsistency < 0.45) {
      adj += 1.0; flags.add('irregular rhythm');
    } else if (rhythmConsistency < 0.65) {
      adj += 0.5;
    }

    // Spectral entropy — signal chaos
    if (specEntropy > 0.80) {
      adj += 1.5; flags.add('chaotic/noisy spectrum');
    } else if (specEntropy > 0.65) {
      adj += 0.75; flags.add('irregular respiratory pattern');
    }

    // Approximate Entropy — signal complexity
    if (apEn > 1.0) {
      adj += 1.0; flags.add('high respiratory complexity');
    } else if (apEn > 0.5) {
      adj += 0.5;
    }

    // Hurst exponent — anti-persistent (very noisy) or over-persistent
    if (hurst < 0.35) {
      adj += 1.0; flags.add('anti-persistent breathing (rapid switching)');
    } else if (hurst > 0.85 && rate > 20) {
      adj += 0.5; flags.add('high momentum pattern');
    }

    // Kurtosis — impulsive events (cough, wheeze bursts)
    if (kurtosis > 8.0) {
      adj += 1.5; flags.add('high kurtosis — wheeze/cough spikes');
    } else if (kurtosis > 5.0) {
      adj += 0.75; flags.add('impulsive breathing events');
    }

    // I:E ratio — airway obstruction proxy
    if (ieRatio > 0.75) {
      adj += 1.0; flags.add('prolonged exhalation (air-trapping)');
    } else if (ieRatio < 0.25) {
      adj += 0.5; flags.add('very short inspiration');
    }

    // Amplitude modulation depth — shallow breathing
    if (amd < 0.15 && rate > 18) {
      adj += 1.0; flags.add('shallow breathing');
    } else if (amd < 0.08) {
      adj += 0.5; flags.add('very low breath depth');
    }

    // Low SNR → reduce severity
    if (snr < 0.05 && baseSev >= 6) adj -= 1.0;

    // Variance adjustments
    if (variance > 0.008) adj += 0.5;

    // ── Compose pattern string ────────────────────────────────────────
    if (flags.isNotEmpty) pattern += ' with ${flags.join(', ')}';

    final finalSev = (baseSev + adj).round().clamp(1, 10);
    if (finalSev >= 8 && status != 'High Risk') status = 'High Risk';
    else if (finalSev >= 6 && status == 'Elevated') status = 'High';
    else if (finalSev >= 4 && status == 'Normal') status = 'Elevated';

    return {'status': status, 'severity': finalSev.toString(), 'pattern': pattern};
  }

  // ================================================================
  //  MULTI-FACTOR CONFIDENCE SCORE
  // ================================================================
  static double _confidence({
    required double snr,
    required int peakCount,
    required int sampleCount,
    required double rhythmConsistency,
    required double specEntropy,
    required double hurst,
  }) {
    double score = 0;
    // SNR (max 0.30)
    score += (snr / 0.3 * 0.30).clamp(0.0, 0.30);
    // Peak count (max 0.20)
    if (peakCount >= 3 && peakCount <= 10) score += 0.20;
    else if (peakCount >= 2) score += 0.12;
    else if (peakCount >= 1) score += 0.06;
    // Sample count (max 0.10)
    score += (sampleCount / 100.0 * 0.10).clamp(0.0, 0.10);
    // Rhythm (max 0.20)
    score += (rhythmConsistency * 0.20).clamp(0.0, 0.20);
    // Spectral entropy quality: lower entropy = cleaner signal = more confident
    score += ((1.0 - specEntropy) * 0.12).clamp(0.0, 0.12);
    // Hurst: H near 0.5–0.8 ideal for breathing
    final hurstScore = hurst >= 0.45 && hurst <= 0.80 ? 0.08 : 0.03;
    score += hurstScore;
    return score.clamp(0.0, 1.0);
  }
}

// ================================================================
//  RESULT MODEL
// ================================================================
class BreathingAnalysisResult {
  final int breathingRate;
  final String status;
  final int severity;
  final String pattern;
  final double confidence;
  final Map<String, double> metrics;
  final bool signalDetected;

  const BreathingAnalysisResult({
    required this.breathingRate,
    required this.status,
    required this.severity,
    required this.pattern,
    required this.confidence,
    required this.metrics,
    required this.signalDetected,
  });
}
