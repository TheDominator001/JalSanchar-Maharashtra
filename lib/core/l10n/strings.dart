import 'package:flutter/widgets.dart';

import '../settings/app_settings.dart';

export 'phrases.dart';

/// App text in English, Hindi and Marathi (module 30). Screens call
/// `tr('key')`; a key without a translation falls back to English, and an
/// unknown key is shown as it is.
const Map<String, Map<String, String>> _strings = {
  // Bottom menu
  'nav.home': {'en': 'Home', 'hi': 'होम', 'mr': 'मुख्यपृष्ठ'},
  'nav.updates': {'en': 'Updates', 'hi': 'अपडेट', 'mr': 'अपडेट्स'},
  'nav.myArea': {'en': 'My Area', 'hi': 'मेरा क्षेत्र', 'mr': 'माझा परिसर'},
  'nav.complaint': {'en': 'Complaint', 'hi': 'शिकायत', 'mr': 'तक्रार'},

  // Home
  'home.chooseArea': {
    'en': 'Choose your area',
    'hi': 'अपना क्षेत्र चुनें',
    'mr': 'तुमचा परिसर निवडा',
  },
  'home.change': {'en': 'Change', 'hi': 'बदलें', 'mr': 'बदला'},
  'home.nextSupply': {
    'en': 'NEXT WATER SUPPLY',
    'hi': 'अगली जल आपूर्ति',
    'mr': 'पुढील पाणीपुरवठा',
  },
  'home.chooseAreaBody': {
    'en': 'Select your village or city to see its water supply timing.',
    'hi': 'जल आपूर्ति का समय देखने के लिए अपना गाँव या शहर चुनें।',
    'mr': 'पाणीपुरवठ्याची वेळ पाहण्यासाठी तुमचे गाव किंवा शहर निवडा.',
  },
  'home.selectArea': {
    'en': 'Select area',
    'hi': 'क्षेत्र चुनें',
    'mr': 'परिसर निवडा',
  },
  'home.noSchedule': {
    'en': 'No supply timing published yet',
    'hi': 'अभी तक आपूर्ति का समय प्रकाशित नहीं हुआ',
    'mr': 'अद्याप पाणीपुरवठ्याची वेळ प्रसिद्ध झालेली नाही',
  },
  'home.noScheduleBody': {
    'en':
        'Your local water office has not published a schedule for this area '
        'in the app yet.',
    'hi': 'आपके स्थानीय जल कार्यालय ने इस क्षेत्र का समय ऐप में अभी प्रकाशित नहीं किया है।',
    'mr': 'तुमच्या स्थानिक पाणी कार्यालयाने या भागाचे वेळापत्रक अद्याप ॲपमध्ये प्रसिद्ध केलेले नाही.',
  },
  'home.openCalendar': {
    'en': 'Open water calendar',
    'hi': 'जल कैलेंडर खोलें',
    'mr': 'पाणी कॅलेंडर उघडा',
  },
  'home.services': {'en': 'Services', 'hi': 'सेवाएँ', 'mr': 'सेवा'},
  'home.supplyNow': {
    'en': 'WATER IS ON NOW',
    'hi': 'अभी पानी आ रहा है',
    'mr': 'आता पाणी सुरू आहे',
  },
  'home.today': {'en': 'Today', 'hi': 'आज', 'mr': 'आज'},
  'home.tomorrow': {'en': 'Tomorrow', 'hi': 'कल', 'mr': 'उद्या'},
  'home.morning': {'en': 'morning', 'hi': 'सुबह', 'mr': 'सकाळी'},
  'home.afternoon': {'en': 'afternoon', 'hi': 'दोपहर', 'mr': 'दुपारी'},
  'home.evening': {'en': 'evening', 'hi': 'शाम', 'mr': 'संध्याकाळी'},
  'home.night': {'en': 'night', 'hi': 'रात', 'mr': 'रात्री'},
  'home.until': {
    'en': 'Until {time}',
    'hi': '{time} तक',
    'mr': '{time} पर्यंत',
  },
  'home.source': {'en': 'Source', 'hi': 'स्रोत', 'mr': 'स्रोत'},
  'home.updated': {'en': 'Updated', 'hi': 'अपडेट', 'mr': 'अद्ययावत'},
  'home.daily': {'en': 'Every day', 'hi': 'हर दिन', 'mr': 'दररोज'},
  'home.everyDays': {
    'en': 'Every {n} days',
    'hi': 'हर {n} दिन में',
    'mr': 'दर {n} दिवसांनी',
  },
  'home.weekly': {
    'en': 'Once a week',
    'hi': 'सप्ताह में एक बार',
    'mr': 'आठवड्यातून एकदा',
  },
  'home.problemTitle': {
    'en': 'Water problem in your area?',
    'hi': 'आपके क्षेत्र में पानी की समस्या?',
    'mr': 'तुमच्या भागात पाण्याची समस्या?',
  },
  'home.problemBody': {
    'en':
        'No water, low pressure, leaking pipeline or dirty water? Tell your '
        'local water office.',
    'hi': 'पानी नहीं, कम दबाव, पाइपलाइन रिसाव या गंदा पानी? अपने स्थानीय जल कार्यालय को बताएं।',
    'mr': 'पाणी नाही, कमी दाब, गळती किंवा गढूळ पाणी? तुमच्या स्थानिक पाणी कार्यालयाला कळवा.',
  },
  'home.register': {'en': 'Register', 'hi': 'दर्ज करें', 'mr': 'नोंदवा'},
  'home.track': {'en': 'Track', 'hi': 'स्थिति देखें', 'mr': 'स्थिती पहा'},
  'home.latestNotices': {
    'en': 'Latest Notices',
    'hi': 'ताज़ा सूचनाएँ',
    'mr': 'नवीन सूचना',
  },
  'home.emergencyContacts': {
    'en': 'Emergency Contacts',
    'hi': 'आपातकालीन संपर्क',
    'mr': 'आपत्कालीन संपर्क',
  },
  'home.viewAll': {'en': 'View all', 'hi': 'सभी देखें', 'mr': 'सर्व पहा'},
  'home.noNotices': {
    'en': 'No notices for your area right now.',
    'hi': 'अभी आपके क्षेत्र के लिए कोई सूचना नहीं है।',
    'mr': 'सध्या तुमच्या भागासाठी कोणतीही सूचना नाही.',
  },

  // Service tiles
  'tile.calendar': {
    'en': 'Water Calendar',
    'hi': 'जल कैलेंडर',
    'mr': 'पाणी कॅलेंडर',
  },
  'tile.notices': {'en': 'Notices', 'hi': 'सूचनाएँ', 'mr': 'सूचना'},
  'tile.dams': {'en': 'Dam Levels', 'hi': 'बाँध जलस्तर', 'mr': 'धरण पाणीसाठा'},
  'tile.tankers': {
    'en': 'Water Tankers',
    'hi': 'पानी टैंकर',
    'mr': 'पाणी टँकर',
  },
  'tile.complaint': {'en': 'Complaint', 'hi': 'शिकायत', 'mr': 'तक्रार'},
  'tile.schemes': {'en': 'Schemes', 'hi': 'योजनाएँ', 'mr': 'योजना'},
  'tile.contacts': {
    'en': 'Help Contacts',
    'hi': 'सहायता संपर्क',
    'mr': 'मदत संपर्क',
  },
  'tile.videos': {
    'en': 'Video Gallery',
    'hi': 'वीडियो गैलरी',
    'mr': 'व्हिडिओ गॅलरी',
  },

  // Drawer
  'drawer.account': {'en': 'My Account', 'hi': 'मेरा खाता', 'mr': 'माझे खाते'},
  'drawer.appearance': {'en': 'Appearance', 'hi': 'रूप', 'mr': 'दिसणे'},
  'drawer.settings': {'en': 'Settings', 'hi': 'सेटिंग्स', 'mr': 'सेटिंग्ज'},
  'drawer.language': {
    'en': 'Select Language',
    'hi': 'भाषा चुनें',
    'mr': 'भाषा निवडा',
  },
  'drawer.savedDams': {
    'en': 'Saved Dams',
    'hi': 'सहेजे गए बाँध',
    'mr': 'जतन केलेली धरणे',
  },
  'drawer.notices': {
    'en': 'Important Notices',
    'hi': 'महत्वपूर्ण सूचनाएँ',
    'mr': 'महत्त्वाच्या सूचना',
  },
  'drawer.videos': {
    'en': 'Video Gallery',
    'hi': 'वीडियो गैलरी',
    'mr': 'व्हिडिओ गॅलरी',
  },
  'drawer.quality': {
    'en': 'Water Quality',
    'hi': 'जल गुणवत्ता',
    'mr': 'पाण्याची गुणवत्ता',
  },
  'drawer.emergency': {
    'en': 'Emergency Support',
    'hi': 'आपातकालीन सहायता',
    'mr': 'आपत्कालीन मदत',
  },
  'drawer.privacy': {
    'en': 'Privacy Policy',
    'hi': 'गोपनीयता नीति',
    'mr': 'गोपनीयता धोरण',
  },
  'drawer.feedback': {
    'en': 'Feedback & Suggestions',
    'hi': 'प्रतिक्रिया और सुझाव',
    'mr': 'अभिप्राय आणि सूचना',
  },
  'drawer.tagline': {
    'en': 'Water information and citizen services',
    'hi': 'जल जानकारी और नागरिक सेवाएँ',
    'mr': 'पाणी माहिती आणि नागरिक सेवा',
  },

  // Screens
  'calendar.title': {
    'en': 'Water Calendar',
    'hi': 'जल कैलेंडर',
    'mr': 'पाणी कॅलेंडर',
  },
  'complaint.title': {
    'en': 'Register a Complaint',
    'hi': 'शिकायत दर्ज करें',
    'mr': 'तक्रार नोंदवा',
  },
  'complaint.fillForm': {
    'en': 'Fill Form',
    'hi': 'फ़ॉर्म भरें',
    'mr': 'फॉर्म भरा',
  },
  'complaint.recording': {
    'en': 'Recording',
    'hi': 'रिकॉर्डिंग',
    'mr': 'रेकॉर्डिंग',
  },
  'village.myVillage': {
    'en': 'My Village',
    'hi': 'मेरा गाँव',
    'mr': 'माझे गाव',
  },
  'village.myCity': {'en': 'My City', 'hi': 'मेरा शहर', 'mr': 'माझे शहर'},
  'village.disruptions': {
    'en': 'Water Disruptions',
    'hi': 'जल आपूर्ति बाधाएँ',
    'mr': 'पाणीपुरवठ्यातील अडथळे',
  },
  'village.complaints': {
    'en': 'Complaint Status',
    'hi': 'शिकायत की स्थिति',
    'mr': 'तक्रारीची स्थिती',
  },
  'village.contacts': {
    'en': 'Officials and Help Contacts',
    'hi': 'अधिकारी और सहायता संपर्क',
    'mr': 'अधिकारी आणि मदत संपर्क',
  },
  'gallery.title': {
    'en': 'Video Gallery',
    'hi': 'वीडियो गैलरी',
    'mr': 'व्हिडिओ गॅलरी',
  },
  'language.title': {
    'en': 'Select Language',
    'hi': 'भाषा चुनें',
    'mr': 'भाषा निवडा',
  },
  'language.note': {
    'en':
        'Menus and the main screens change language now. More screens are '
        'being translated.',
    'hi': 'मेनू और मुख्य स्क्रीन अब भाषा बदलती हैं। बाकी स्क्रीन का अनुवाद जारी है।',
    'mr': 'मेनू आणि मुख्य स्क्रीन आता भाषा बदलतात. इतर स्क्रीनचे भाषांतर सुरू आहे.',
  },
};

/// Languages offered, with their names written in that language.
const Map<String, String> appLanguages = {
  'en': 'English',
  'hi': 'हिंदी',
  'mr': 'मराठी',
};

String tr(String key) {
  final entry = _strings[key];
  if (entry == null) return key;
  return entry[AppSettings.language.value] ?? entry['en'] ?? key;
}

/// All keys and languages, for tests.
@visibleForTesting
Map<String, Map<String, String>> get allStrings => _strings;
