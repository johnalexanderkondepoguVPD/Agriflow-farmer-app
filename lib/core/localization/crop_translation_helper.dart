import 'package:flutter/material.dart';

class CropTranslationHelper {
  static bool isTelugu(BuildContext? context) {
    if (context == null) return false;
    return Localizations.localeOf(context).languageCode == 'te';
  }

  static bool isHindi(BuildContext? context) {
    if (context == null) return false;
    return Localizations.localeOf(context).languageCode == 'hi';
  }

  static String currentLang(BuildContext? context) {
    if (context == null) return 'en';
    return Localizations.localeOf(context).languageCode;
  }

  /// Translate Category / Crop Type for filter chips and dropdowns
  static String translateCategory(String category, BuildContext? context) {
    final lang = currentLang(context);
    final trimmed = category.trim();
    final lower = trimmed.toLowerCase();

    if (lang == 'te') {
      if (lower == 'all') return 'అన్నీ';
      if (lower == 'cotton') return 'పత్తి';
      if (lower == 'rice' || lower == 'paddy') return 'వరి';
      if (lower == 'wheat') return 'గోధుమ';
      if (lower == 'maize' || lower == 'corn') return 'మొక్కజొన్న';
      if (lower == 'chilli' || lower == 'chili') return 'మిరప';
      if (lower == 'groundnut' || lower == 'peanut') return 'వేరుశనగ';
      if (lower == 'pulses' || lower == 'gram') return 'పప్పుధాన్యాలు';
      if (lower == 'soybean') return 'సోయాబీన్';
      if (lower == 'barley') return 'బార్లీ';
      if (lower == 'chia') return 'చియా';
      if (lower == 'bajra' || lower == 'millet') return 'సజ్జలు';
      if (lower == 'sugarcane') return 'చెరకు';
      if (lower == 'turmeric') return 'పసుపు';
      if (lower == 'sweet corn') return 'తీపి మొక్కజొన్న';
    } else if (lang == 'hi') {
      if (lower == 'all') return 'सभी';
      if (lower == 'cotton') return 'कपास';
      if (lower == 'rice' || lower == 'paddy') return 'धान (चावल)';
      if (lower == 'wheat') return 'गेहूं';
      if (lower == 'maize' || lower == 'corn') return 'मक्का';
      if (lower == 'chilli' || lower == 'chili') return 'मिर्च';
      if (lower == 'groundnut' || lower == 'peanut') return 'मूंगफली';
      if (lower == 'pulses' || lower == 'gram') return 'दालें';
      if (lower == 'soybean') return 'सोयाबीन';
      if (lower == 'barley') return 'जौ';
      if (lower == 'chia') return 'चिया';
      if (lower == 'bajra' || lower == 'millet') return 'बाजरा';
      if (lower == 'sugarcane') return 'गन्ना';
      if (lower == 'turmeric') return 'हल्दी';
      if (lower == 'sweet corn') return 'स्वीट कॉर्न';
    }

    return trimmed;
  }

  /// Translate Crop Name (e.g. on Mandi prices, Fields, etc.)
  static String translateCropName(String crop, BuildContext? context) {
    return translateCategory(crop, context);
  }

  /// Translate Seed Product Name while retaining official variety code alongside Telugu
  static String translateSeedName(String rawName, BuildContext? context) {
    final lang = currentLang(context);
    final trimmed = rawName.trim();
    final lower = trimmed.toLowerCase();

    if (lang == 'te') {
      if (lower.contains('bg-ii') || lower.contains('bg2') || (lower.contains('cotton') && lower.contains('bt'))) {
        return 'BG-II బిటి పత్తి విత్తనాలు (BG-II Bt Cotton)';
      }
      if (lower.contains('bpt 5204') || lower.contains('samba mahsuri') || lower.contains('bpt')) {
        return 'బిపిటి 5204 వరి - సాంబ మసూరి (BPT 5204 Paddy)';
      }
      if (lower.contains('chia')) {
        return 'చియా విత్తనాలు (Chia Seeds)';
      }
      if (lower == 'barley' || lower.contains('barley seeds')) {
        return 'బార్లీ విత్తనాలు (Barley Seeds)';
      }
      if (lower.contains('hd-2967') || (lower.contains('wheat') && lower.contains('hd'))) {
        return 'హెచ్‌డి-2967 గోధుమ విత్తనాలు (HD-2967 Wheat)';
      }
      if (lower.contains('ir-36') || (lower.contains('rice') && lower.contains('ir'))) {
        return 'ఐఆర్-36 వరి విత్తనాలు (IR-36 Rice)';
      }
      if (lower.contains('dhm-117') || (lower.contains('maize') && lower.contains('dhm'))) {
        return 'డిహెచ్‌ఎం-117 మొక్కజొన్న (DHM-117 Maize)';
      }
      if (lower.contains('sweet corn') || lower.contains('sugar-75') || lower == 'light') {
        return 'షుగర్-75 తీపి మొక్కజొన్న (Sugar-75 Sweet Corn)';
      }
      if (lower.contains('cotton')) {
        return 'పత్తి విత్తనాలు ($trimmed)';
      }
      if (lower.contains('paddy') || lower.contains('rice')) {
        return 'వరి విత్తనాలు ($trimmed)';
      }
      if (lower.contains('wheat')) {
        return 'గోధుమ విత్తనాలు ($trimmed)';
      }
      if (lower.contains('maize') || lower.contains('corn')) {
        return 'మొక్కజొన్న విత్తనాలు ($trimmed)';
      }
      if (lower == 'seed order' || lower.startsWith('seed order')) {
        return 'విత్తన ఆర్డర్';
      }
      if (lower.contains('groundnut')) {
        return 'వేరుశనగ విత్తనాలు ($trimmed)';
      }
    } else if (lang == 'hi') {
      if (lower == 'seed order' || lower.startsWith('seed order')) {
        return 'बीज ऑर्डर';
      }
      if (lower.contains('bg-ii') || lower.contains('bg2') || (lower.contains('cotton') && lower.contains('bt'))) {
        return 'बीजी-II बीटी कपास के बीज (BG-II Bt Cotton)';
      }
      if (lower.contains('bpt 5204') || lower.contains('samba mahsuri') || lower.contains('bpt')) {
        return 'बीपीटी 5204 धान - सांबा महसूरी (BPT 5204 Paddy)';
      }
      if (lower.contains('chia')) {
        return 'चिया बीज (Chia Seeds)';
      }
      if (lower == 'barley' || lower.contains('barley seeds')) {
        return 'जौ के बीज (Barley Seeds)';
      }
      if (lower.contains('hd-2967')) {
        return 'एचडी-2967 गेहूं के बीज (HD-2967 Wheat)';
      }
      if (lower.contains('ir-36')) {
        return 'आईआर-36 धान के बीज (IR-36 Rice)';
      }
      if (lower.contains('dhm-117')) {
        return 'डीएचएम-117 मक्का (DHM-117 Maize)';
      }
      if (lower.contains('sweet corn') || lower.contains('sugar-75') || lower == 'light') {
        return 'शुगर-75 स्वीट कॉर्न (Sugar-75 Sweet Corn)';
      }
    }

    if (lower == 'light') {
      return 'Sweet Corn (Hybrid Maize)';
    }

    return trimmed;
  }

  /// Translate Seed Variety / Description Subtitle
  static String translateSeedVariety(String rawVariety, BuildContext? context) {
    final lang = currentLang(context);
    final trimmed = rawVariety.trim();
    final lower = trimmed.toLowerCase();

    if (lang == 'te') {
      if (lower == 'bollgard ii' || lower.contains('bollgard')) {
        return 'బోల్‌గార్డ్ II';
      }
      if (lower == 'fine grain' || lower.contains('fine grain')) {
        return 'సన్న రకం ధాన్యం';
      }
      if (lower == 'standard') {
        return 'ప్రామాణిక నాణ్యత';
      }
      if (lower == 'high quality seeds' || lower.contains('high quality')) {
        return 'ఉత్తమ నాణ్యమైన విత్తనాలు';
      }
      if (lower == 'hybrid' || lower.contains('hybrid')) {
        return 'హైబ్రిడ్ రకం';
      }
      if (lower == 'certified' || lower.contains('certified')) {
        return 'ధృవీకరించబడిన విత్తనాలు';
      }
      if (lower == 'sugar-75 sweet corn') {
        return 'షుగర్-75 తీపి హైబ్రిడ్';
      }
    } else if (lang == 'hi') {
      if (lower == 'bollgard ii' || lower.contains('bollgard')) {
        return 'बोलगार्ड II';
      }
      if (lower == 'fine grain') {
        return 'महीन दाना';
      }
      if (lower == 'standard') {
        return 'मानक गुणवत्ता';
      }
      if (lower == 'high quality seeds') {
        return 'उच्च गुणवत्ता वाले बीज';
      }
      if (lower == 'hybrid') {
        return 'हाइब्रिड';
      }
    }

    if (lower == 'light') {
      return 'Sugar-75 Sweet Corn';
    }

    return trimmed.isNotEmpty ? trimmed : (lang == 'te' ? 'ఉత్తమ నాణ్యమైన విత్తనాలు' : 'High quality seeds');
  }

  /// Translate Order / Booking Status
  static String translateStatus(String status, BuildContext? context) {
    final lang = currentLang(context);
    final lower = status.trim().toLowerCase();

    if (lang == 'te') {
      if (lower == 'pending') return 'పెండింగ్';
      if (lower == 'paid') return 'చెల్లించబడింది';
      if (lower == 'unpaid') return 'చెల్లించలేదు';
      if (lower == 'cancelled' || lower == 'canceled') return 'రద్దు చేయబడింది';
      if (lower == 'confirmed') return 'నిర్ధారించబడింది';
      if (lower == 'completed') return 'పూర్తయింది';
      if (lower == 'delivered') return 'డెలివరీ చేయబడింది';
      if (lower == 'in transit' || lower == 'transit') return 'రవాణాలో ఉంది';
      if (lower == 'processing') return 'ప్రాసెసింగ్';
      if (lower == 'approved') return 'ఆమోదించబడింది';
      if (lower == 'rejected') return 'తిరస్కరించబడింది';
      if (lower == 'scheduled') return 'షెడ్యూల్ చేయబడింది';
      if (lower == 'growing') return 'పెరుగుదల';
      if (lower == 'sowing') return 'విత్తడం';
      if (lower == 'harvest') return 'కోత';
      if (lower == 'maturity') return 'పక్వత';
      if (lower.contains('pending')) return 'పెండింగ్';
      if (lower.contains('paid')) return 'చెల్లించబడింది';
      if (lower.contains('cancel')) return 'రద్దు చేయబడింది';
    } else if (lang == 'hi') {
      if (lower == 'pending') return 'लंबित';
      if (lower == 'paid') return 'भुगतान हुआ';
      if (lower == 'unpaid') return 'अदत्त';
      if (lower == 'cancelled' || lower == 'canceled') return 'रद्द';
      if (lower == 'confirmed') return 'पुष्ट';
      if (lower == 'completed') return 'पूर्ण';
      if (lower == 'delivered') return 'वितरित';
      if (lower == 'in transit' || lower == 'transit') return 'पारगमन में';
      if (lower == 'processing') return 'प्रसंस्करण';
      if (lower == 'approved') return 'स्वीकृत';
      if (lower == 'rejected') return 'अस्वीकृत';
      if (lower == 'scheduled') return 'अनुसूचित';
      if (lower == 'growing') return 'विकास';
      if (lower == 'sowing') return 'बुवाई';
      if (lower == 'harvest') return 'कटाई';
      if (lower == 'maturity') return 'परिपक्वता';
    }

    if (lower.isEmpty) return 'Pending';
    if (lower == 'paid at warehouse') return 'Paid at Warehouse';
    if (status.trim().toLowerCase() == status.trim()) {
      return status.trim().split(' ').map((w) => w.isNotEmpty ? w[0].toUpperCase() + w.substring(1) : '').join(' ');
    }
    return status.trim();
  }

  /// Translate Grade Label (e.g. Grade A, Standard, FAQ)
  static String translateGrade(String? grade, BuildContext? context) {
    if (grade == null || grade.trim().isEmpty) return '';
    final lang = currentLang(context);
    final str = grade.replaceAll('Grade', '').replaceAll('గ్రేడ్', '').replaceAll('ग्रेड', '').trim();
    final lower = grade.trim().toLowerCase();

    if (lang == 'te') {
      if (lower.contains('grade a') || lower == 'a' || lower == 'grade_a') return 'గ్రేడ్ A';
      if (lower.contains('grade b') || lower == 'b' || lower == 'grade_b') return 'గ్రేడ్ B';
      if (lower.contains('grade c') || lower == 'c' || lower == 'grade_c') return 'గ్రేడ్ C';
      if (lower.contains('faq')) return 'ఎఫ్ఎక్యూ';
      if (lower.contains('standard')) return 'ప్రామాణికం';
      if (lower.contains('superior')) return 'ఉత్తమ రకం';
      return 'గ్రేడ్ $str';
    } else if (lang == 'hi') {
      if (lower.contains('grade a') || lower == 'a' || lower == 'grade_a') return 'ग्रेड A';
      if (lower.contains('grade b') || lower == 'b' || lower == 'grade_b') return 'ग्रेड B';
      if (lower.contains('grade c') || lower == 'c' || lower == 'grade_c') return 'ग्रेड C';
      if (lower.contains('faq')) return 'एफएक्यू';
      if (lower.contains('standard')) return 'मानक';
      return 'ग्रेड $str';
    }

    if (lower.contains('grade a') || lower == 'a' || lower == 'grade_a') return 'Grade A';
    if (lower.contains('grade b') || lower == 'b' || lower == 'grade_b') return 'Grade B';
    if (lower.contains('grade c') || lower == 'c' || lower == 'grade_c') return 'Grade C';
    if (lower.contains('faq')) return 'FAQ';
    if (lower.contains('standard')) return 'Standard';
    return 'Grade $str';
  }

  /// Translate Weight & Rate Units
  static String translateUnit(String unit, BuildContext? context) {
    final lang = currentLang(context);
    final lower = unit.trim().toLowerCase();

    if (lang == 'te') {
      if (lower == 'kg' || lower == '1 kg') return 'కిలో';
      if (lower == '/kg') return '/కిలో';
      if (lower == 'qtl') return 'క్వింటాలు';
      if (lower == '/qtl') return '/క్వింటా';
      if (lower == 'acres' || lower == 'ac') return 'ఎకరాలు';
      if (lower.contains('1 kg')) return '1 కిలో';
    } else if (lang == 'hi') {
      if (lower == 'kg' || lower == '1 kg') return 'किग्रा';
      if (lower == '/kg') return '/किग्रा';
      if (lower == 'qtl') return 'क्विंटल';
      if (lower == '/qtl') return '/क्विंटल';
      if (lower == 'acres' || lower == 'ac') return 'एकड़';
      if (lower.contains('1 kg')) return '1 किग्रा';
    }

    return unit;
  }

  /// Translate Order / Booking Card Titles
  static String translateOrderTitle(String rawTitle, BuildContext? context) {
    final lang = currentLang(context);
    final trimmed = rawTitle.trim();

    if (lang == 'te') {
      if (trimmed.startsWith('Grain Booking')) {
        return trimmed.replaceFirst('Grain Booking', 'ధాన్యం బుకింగ్');
      }
      if (trimmed.startsWith('Seed Order')) {
        return trimmed.replaceFirst('Seed Order', 'విత్తన ఆర్డర్');
      }
      if (trimmed.startsWith('Warehouse Slot')) {
        return trimmed.replaceFirst('Warehouse Slot', 'వేర్‌హౌస్ స్లాట్');
      }
    } else if (lang == 'hi') {
      if (trimmed.startsWith('Grain Booking')) {
        return trimmed.replaceFirst('Grain Booking', 'अनाज बुकिंग');
      }
      if (trimmed.startsWith('Seed Order')) {
        return trimmed.replaceFirst('Seed Order', 'बीज ऑर्डर');
      }
      if (trimmed.startsWith('Warehouse Slot')) {
        return trimmed.replaceFirst('Warehouse Slot', 'गोदाम स्लॉट');
      }
    }

    return trimmed;
  }

  /// Translate Warehouse Names
  static String translateWarehouseName(String rawName, BuildContext? context) {
    final lang = currentLang(context);
    final trimmed = rawName.trim();
    final lower = trimmed.toLowerCase();

    if (lang == 'te') {
      if (lower.contains('central warehouse a') || lower == 'central warehouse a') return 'సెంట్రల్ వేర్‌హౌస్ A';
      if (lower.contains('kurnool central warehouse hub') || lower == 'kurnool central warehouse hub') return 'కర్నూలు సెంట్రల్ వేర్‌హౌస్ హబ్';
      if (lower == 'dhaniya' || lower.contains('dhaniya')) return 'ధనియాల గిడ్డంగి (DHANIYA)';
      if (lower == 'help' || lower.contains('help')) return 'సహాయక కేంద్రం (Help)';
      if (lower.contains('warehouse')) return trimmed.replaceAll('Warehouse', 'వేర్‌హౌస్');
    } else if (lang == 'hi') {
      if (lower.contains('central warehouse a')) return 'केंद्रीय गोदाम A';
      if (lower.contains('kurnool central warehouse hub')) return 'कुरनूल सेंट्रल वेयरहाउस हब';
      if (lower.contains('dhaniya')) return 'धनिया गोदाम (DHANIYA)';
      if (lower.contains('help')) return 'सहायता केंद्र (Help)';
    }

    return trimmed;
  }

  /// Translate Warehouse Status Badges
  static String translateWarehouseStatus(String rawStatus, BuildContext? context) {
    final lang = currentLang(context);
    final lower = rawStatus.trim().toLowerCase();

    if (lang == 'te') {
      if (lower.contains('available')) return 'అందుబాటులో ఉంది';
      if (lower.contains('moderate')) return 'మితమైనది';
      if (lower.contains('high capacity')) return 'అధిక సామర్థ్యం';
      if (lower.contains('medium capacity')) return 'మధ్యస్థ సామర్థ్యం';
      if (lower.contains('low capacity')) return 'తక్కువ సామర్థ్యం';
      if (lower.contains('full')) return 'నిండిపోయింది';
    } else if (lang == 'hi') {
      if (lower.contains('available')) return 'उपलब्ध';
      if (lower.contains('moderate')) return 'मध्यम';
      if (lower.contains('high capacity')) return 'उच्च क्षमता';
      if (lower.contains('medium capacity')) return 'मध्यम क्षमता';
      if (lower.contains('low capacity')) return 'कम क्षमता';
      if (lower.contains('full')) return 'भरा हुआ';
    }

    return rawStatus;
  }
}
