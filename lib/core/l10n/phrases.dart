// Hindi and Marathi for the English text on citizen screens. Screens
// call `tx('English text')`; text without a translation stays English.

import '../settings/app_settings.dart';

const Map<String, List<String>> _phrases = {
  'Account reactivated.': [
    'खाता फिर से सक्रिय किया गया।',
    'खाते पुन्हा सक्रिय केले.',
  ],
  'Add New Dam': ['नया बाँध जोड़ें', 'नवीन धरण जोडा'],
  'Add tanker operator': ['टैंकर संचालक जोड़ें', 'टँकर चालक जोडा'],
  'Complaint details': ['शिकायत का विवरण', 'तक्रारीचा तपशील'],
  'Create Account': ['खाता बनाएँ', 'खाते तयार करा'],
  'Dam unpublished.': ['बाँध का प्रकाशन हटाया गया।', 'धरणाची प्रसिद्धी काढली.'],
  'Draft': ['ड्राफ़्ट', 'मसुदा'],
  'Edit entry': ['प्रविष्टि बदलें', 'नोंद संपादित करा'],
  'Help and Contacts': ['सहायता और संपर्क', 'मदत आणि संपर्क'],
  'Reactivate': ['फिर से सक्रिय करें', 'पुन्हा सक्रिय करा'],
  'Reason shown to the citizen': [
    'नागरिक को दिखने वाला कारण',
    'नागरिकाला दिसणारे कारण',
  ],
  'Reject request': ['अनुरोध अस्वीकृत करें', 'विनंती नाकारा'],
  'Reject video': ['वीडियो अस्वीकृत करें', 'व्हिडिओ नाकारा'],
  'Save Dam Record': ['बाँध रिकॉर्ड सहेजें', 'धरण नोंद जतन करा'],
  'Save Measurement': ['माप सहेजें', 'मोजणी जतन करा'],
  'Saved as a draft.': [
    'ड्राफ़्ट के रूप में सहेजा गया।',
    'मसुदा म्हणून जतन झाले.',
  ],
  'Saved as draft.': [
    'ड्राफ़्ट के रूप में सहेजा गया।',
    'मसुदा म्हणून जतन झाले.',
  ],
  'Schedule saved as a draft.': [
    'समय-सारणी ड्राफ़्ट के रूप में सहेजी गई।',
    'वेळापत्रक मसुदा म्हणून जतन झाले.',
  ],
  'Send OTP': ['OTP भेजें', 'OTP पाठवा'],
  'Submit Registration': ['पंजीकरण जमा करें', 'नोंदणी सादर करा'],
  'Tap to record': ['रिकॉर्ड करने के लिए दबाएँ', 'रेकॉर्ड करण्यासाठी दाबा'],
  'Unpublish dam?': ['बाँध का प्रकाशन हटाएँ?', 'धरणाची प्रसिद्धी काढायची?'],
  'Video rejected.': ['वीडियो अस्वीकृत किया गया।', 'व्हिडिओ नाकारला.'],
  'Access to administration modules depends on your official role and assigned jurisdiction. Database security rules independently enforce these permissions.':
      [
        'प्रशासन मॉड्यूल तक पहुँच आपकी आधिकारिक भूमिका और क्षेत्र पर निर्भर है। डेटाबेस सुरक्षा नियम भी इन अनुमतियों को अलग से लागू करते हैं।',
        'प्रशासन मॉड्यूलचा प्रवेश तुमच्या अधिकृत भूमिकेवर आणि कार्यक्षेत्रावर अवलंबून आहे. डेटाबेस सुरक्षा नियम या परवानग्या स्वतंत्रपणे लागू करतात.',
      ],
  'Access updated': ['पहुँच अपडेट हुई', 'प्रवेश अद्ययावत झाला'],
  'Account created successfully. Complete your official details.': [
    'खाता बन गया। अपनी आधिकारिक जानकारी पूरी करें।',
    'खाते तयार झाले. तुमची अधिकृत माहिती पूर्ण करा.',
  ],
  'Account security': ['खाता सुरक्षा', 'खाते सुरक्षा'],
  'Account suspended': ['खाता निलंबित', 'खाते निलंबित'],
  'Account suspended.': ['खाता निलंबित किया गया।', 'खाते निलंबित केले.'],
  'Actions': ['कार्रवाई', 'कृती'],
  'Active tankers': ['सक्रिय टैंकर', 'सक्रिय टँकर'],
  'Add': ['जोड़ें', 'जोडा'],
  'Add Announcement or Notice': [
    'घोषणा या सूचना जोड़ें',
    'घोषणा किंवा सूचना जोडा',
  ],
  'Add Dam': ['बाँध जोड़ें', 'धरण जोडा'],
  'Add Dam Measurement': ['बाँध माप जोड़ें', 'धरण मोजणी जोडा'],
  'Add Schedule': ['समय-सारणी जोड़ें', 'वेळापत्रक जोडा'],
  'Add document': ['दस्तावेज़ जोड़ें', 'दस्तऐवज जोडा'],
  'Add entry': ['प्रविष्टि जोड़ें', 'नोंद जोडा'],
  'Add operator': ['संचालक जोड़ें', 'चालक जोडा'],
  'Add scheme information and help contacts from official sources. Citizens see published entries.':
      [
        'आधिकारिक स्रोतों से योजना जानकारी और सहायता संपर्क जोड़ें। नागरिक प्रकाशित प्रविष्टियाँ देखते हैं।',
        'अधिकृत स्रोतांमधून योजनांची माहिती आणि मदत संपर्क जोडा. नागरिकांना प्रसिद्ध नोंदी दिसतात.',
      ],
  'Additional Information': ['अतिरिक्त जानकारी', 'अतिरिक्त माहिती'],
  'Additional information for verification': [
    'सत्यापन के लिए अतिरिक्त जानकारी',
    'पडताळणीसाठी अतिरिक्त माहिती',
  ],
  'Administration Dashboard': ['प्रशासन डैशबोर्ड', 'प्रशासन डॅशबोर्ड'],
  'Administration Modules': ['प्रशासन मॉड्यूल', 'प्रशासन मॉड्यूल'],
  'Administrator Approval': ['प्रशासक की मंज़ूरी', 'प्रशासकाची मान्यता'],
  'All': ['सभी', 'सर्व'],
  'All districts': ['सभी ज़िले', 'सर्व जिल्हे'],
  'Already existing': ['पहले से मौजूद', 'आधीपासून अस्तित्वात'],
  'Announcements and Notices': ['घोषणाएँ और सूचनाएँ', 'घोषणा आणि सूचना'],
  'Applicant Information': ['आवेदक की जानकारी', 'अर्जदाराची माहिती'],
  'Application Details': ['आवेदन का विवरण', 'अर्जाचा तपशील'],
  'Application Status': ['आवेदन की स्थिति', 'अर्जाची स्थिती'],
  'Application Submitted': ['आवेदन जमा हुआ', 'अर्ज सादर झाला'],
  'Application approved successfully.': [
    'आवेदन स्वीकृत हुआ।',
    'अर्ज मंजूर झाला.',
  ],
  'Application rejected successfully.': [
    'आवेदन अस्वीकृत किया गया।',
    'अर्ज नाकारला.',
  ],
  'Applies to': ['लागू है', 'लागू आहे'],
  'Approvals, verifications, edits and other official actions will be listed here.':
      [
        'मंज़ूरी, सत्यापन, बदलाव और अन्य आधिकारिक कार्रवाई यहाँ दिखेंगी।',
        'मान्यता, पडताळणी, बदल आणि इतर अधिकृत कृती येथे दिसतील.',
      ],
  'Approve': ['स्वीकृत करें', 'मंजूर करा'],
  'Approve Application': ['आवेदन स्वीकृत करें', 'अर्ज मंजूर करा'],
  'Approve Application?': ['आवेदन स्वीकृत करें?', 'अर्ज मंजूर करायचा?'],
  'Approve video': ['वीडियो स्वीकृत करें', 'व्हिडिओ मंजूर करा'],
  'Approved officials will appear here.': [
    'स्वीकृत अधिकारी यहाँ दिखेंगे।',
    'मंजूर अधिकारी येथे दिसतील.',
  ],
  'Approved private': ['स्वीकृत निजी', 'मंजूर खाजगी'],
  'Approved sellers': ['स्वीकृत विक्रेता', 'मंजूर विक्रेते'],
  'Are you a government official?': [
    'क्या आप सरकारी अधिकारी हैं?',
    'तुम्ही शासकीय अधिकारी आहात का?',
  ],
  'Are you sure you want to reject this application?': [
    'क्या आप यह आवेदन अस्वीकृत करना चाहते हैं?',
    'तुम्हाला हा अर्ज नक्की नाकारायचा आहे का?',
  ],
  'Assign Official Role': ['आधिकारिक भूमिका दें', 'अधिकृत भूमिका द्या'],
  'Assigned District': ['निर्धारित ज़िला', 'नेमलेला जिल्हा'],
  'Audit History': ['ऑडिट इतिहास', 'लेखापरीक्षण इतिहास'],
  'Authorized Scope': ['अधिकृत क्षेत्र', 'अधिकृत कार्यक्षेत्र'],
  'Authorized official': ['अधिकृत अधिकारी', 'अधिकृत अधिकारी'],
  'Awaiting approval': ['मंज़ूरी की प्रतीक्षा', 'मान्यतेच्या प्रतीक्षेत'],
  'By district': ['ज़िले के अनुसार', 'जिल्ह्यानुसार'],
  'Capacity (litres)': ['क्षमता (लीटर)', 'क्षमता (लिटर)'],
  'Change role, district or area': [
    'भूमिका, ज़िला या क्षेत्र बदलें',
    'भूमिका, जिल्हा किंवा परिसर बदला',
  ],
  'Check your connection and permissions.': [
    'अपना इंटरनेट और अनुमतियाँ जाँचें।',
    'तुमचे इंटरनेट आणि परवानग्या तपासा.',
  ],
  'Check your connection, and that your account is active.': [
    'अपना इंटरनेट जाँचें और देखें कि आपका खाता सक्रिय है।',
    'तुमचे इंटरनेट तपासा आणि तुमचे खाते सक्रिय आहे का ते पहा.',
  ],
  'Citizen data requests will appear here.': [
    'नागरिकों के डेटा अनुरोध यहाँ दिखेंगे।',
    'नागरिकांच्या माहिती विनंत्या येथे दिसतील.',
  ],
  'Citizens will no longer see this entry.': [
    'नागरिक अब यह प्रविष्टि नहीं देखेंगे।',
    'नागरिकांना ही नोंद आता दिसणार नाही.',
  ],
  'Citizens\' requests to access, correct or delete data': [
    'डेटा देखने, सुधारने या हटाने के नागरिकों के अनुरोध',
    'माहिती पाहणे, दुरुस्त करणे किंवा हटवण्याच्या नागरिकांच्या विनंत्या',
  ],
  'City (urban local body)': ['शहर (नगर निकाय)', 'शहर (नागरी स्वराज्य संस्था)'],
  'Clear dates': ['तारीखें हटाएँ', 'तारखा काढा'],
  'Complaints': ['शिकायतें', 'तक्रारी'],
  'Complaints from here come to this official first.': [
    'यहाँ की शिकायतें पहले इस अधिकारी को जाती हैं।',
    'येथील तक्रारी आधी या अधिकाऱ्याकडे जातात.',
  ],
  'Complaints submitted by citizens in this area will appear here.': [
    'इस क्षेत्र के नागरिकों की शिकायतें यहाँ दिखेंगी।',
    'या परिसरातील नागरिकांच्या तक्रारी येथे दिसतील.',
  ],
  'Completed': ['पूर्ण', 'पूर्ण'],
  'Confirm Approval': ['मंज़ूरी की पुष्टि करें', 'मान्यतेची खात्री करा'],
  'Confirm Password': ['पासवर्ड की पुष्टि करें', 'पासवर्डची खात्री करा'],
  'Confirm that you have checked this measurement and its source.': [
    'पुष्टि करें कि आपने यह माप और उसका स्रोत जाँच लिया है।',
    'ही मोजणी आणि तिचा स्रोत तपासल्याची खात्री करा.',
  ],
  'Confirm you have checked the operator\'s licence, vehicle and water source documents. Approved operators are listed for citizens with their contact number.':
      [
        'पुष्टि करें कि आपने संचालक का लाइसेंस, वाहन और जल स्रोत के दस्तावेज़ जाँच लिए हैं। स्वीकृत संचालक संपर्क नंबर के साथ नागरिकों को दिखते हैं।',
        'चालकाचा परवाना, वाहन आणि जलस्रोताची कागदपत्रे तपासल्याची खात्री करा. मंजूर चालक संपर्क क्रमांकासह नागरिकांना दिसतात.',
      ],
  'Contact': ['संपर्क', 'संपर्क'],
  'Contact Phone Number': ['संपर्क फ़ोन नंबर', 'संपर्क फोन क्रमांक'],
  'Continue': ['आगे बढ़ें', 'पुढे चला'],
  'Create Official Account': ['आधिकारिक खाता बनाएँ', 'अधिकृत खाते तयार करा'],
  'Create your Government Official Account': [
    'अपना सरकारी अधिकारी खाता बनाएँ',
    'तुमचे शासकीय अधिकारी खाते तयार करा',
  ],
  'Creating Account...': ['खाता बन रहा है...', 'खाते तयार होत आहे...'],
  'Creating an account does not grant administrator access. You must submit an application and receive approval.':
      [
        'खाता बनाने से प्रशासक पहुँच नहीं मिलती। आपको आवेदन जमा कर मंज़ूरी लेनी होगी।',
        'खाते तयार केल्याने प्रशासक प्रवेश मिळत नाही. तुम्हाला अर्ज सादर करून मान्यता घ्यावी लागेल.',
      ],
  'Dam': ['बाँध', 'धरण'],
  'Dam / Reservoir': ['बाँध / जलाशय', 'धरण / जलाशय'],
  'Dam Category': ['बाँध की श्रेणी', 'धरणाचा प्रकार'],
  'Dam ID': ['बाँध ID', 'धरण ID'],
  'Dam Information': ['बाँध की जानकारी', 'धरणाची माहिती'],
  'Dam Management': ['बाँध प्रबंधन', 'धरण व्यवस्थापन'],
  'Dam Measurements': ['बाँध माप', 'धरण मोजणी'],
  'Dam Name': ['बाँध का नाम', 'धरणाचे नाव'],
  'Dam actions': ['बाँध कार्रवाई', 'धरण कृती'],
  'Dam deleted.': ['बाँध हटाया गया।', 'धरण हटवले.'],
  'Dam list updated successfully.': [
    'बाँध सूची अपडेट हुई।',
    'धरण यादी अद्ययावत झाली.',
  ],
  'Dam measurements must pass verification before publication. Only verified and published readings should become visible to citizens.':
      [
        'बाँध माप प्रकाशन से पहले सत्यापित होने चाहिए। केवल सत्यापित और प्रकाशित रीडिंग नागरिकों को दिखनी चाहिए।',
        'धरण मोजणी प्रसिद्धीपूर्वी पडताळली गेली पाहिजे. फक्त पडताळलेल्या आणि प्रसिद्ध नोंदी नागरिकांना दिसाव्यात.',
      ],
  'Dam published.': ['बाँध प्रकाशित हुआ।', 'धरण प्रसिद्ध झाले.'],
  'Dam record updated successfully.': [
    'बाँध रिकॉर्ड अपडेट हुआ।',
    'धरणाची नोंद अद्ययावत झाली.',
  ],
  'Delete': ['हटाएँ', 'हटवा'],
  'Delete draft': ['ड्राफ़्ट हटाएँ', 'मसुदा हटवा'],
  'Department': ['विभाग', 'विभाग'],
  'Department or office': ['विभाग या कार्यालय', 'विभाग किंवा कार्यालय'],
  'Department unavailable': ['विभाग उपलब्ध नहीं', 'विभाग उपलब्ध नाही'],
  'Description': ['विवरण', 'वर्णन'],
  'Designation': ['पद', 'पद'],
  'Designation unavailable': ['पद उपलब्ध नहीं', 'पद उपलब्ध नाही'],
  'Document': ['दस्तावेज़', 'दस्तऐवज'],
  'Edit': ['बदलें', 'संपादित करा'],
  'Edit Dam': ['बाँध बदलें', 'धरण संपादित करा'],
  'Edit Schedule': ['समय-सारणी बदलें', 'वेळापत्रक संपादित करा'],
  'Edit dam': ['बाँध बदलें', 'धरण संपादित करा'],
  'Edit details': ['विवरण बदलें', 'तपशील संपादित करा'],
  'Edit operator': ['संचालक बदलें', 'चालक संपादित करा'],
  'Effective from (optional)': [
    'कब से लागू (वैकल्पिक)',
    'केव्हापासून लागू (ऐच्छिक)',
  ],
  'Eligibility (optional)': ['पात्रता (वैकल्पिक)', 'पात्रता (ऐच्छिक)'],
  'Email (optional)': ['ईमेल (वैकल्पिक)', 'ईमेल (ऐच्छिक)'],
  'Email Address': ['ईमेल पता', 'ईमेल पत्ता'],
  'Forgot password?': ['पासवर्ड भूल गए?', 'पासवर्ड विसरलात?'],
  'Email or password is not correct. Tap "Forgot password?" to set a new one.':
      [
        'ईमेल या पासवर्ड सही नहीं है। नया पासवर्ड बनाने के लिए "पासवर्ड भूल गए?" दबाएँ।',
        'ईमेल किंवा पासवर्ड बरोबर नाही. नवीन पासवर्डसाठी "पासवर्ड विसरलात?" दाबा.',
      ],
  'Enter your email address first.': [
    'पहले अपना ईमेल पता लिखें।',
    'आधी तुमचा ईमेल पत्ता लिहा.',
  ],
  'If this email has an account, a password reset link has been sent. Check your inbox and spam folder.':
      [
        'यदि इस ईमेल का खाता है, तो पासवर्ड बदलने का लिंक भेज दिया गया है। इनबॉक्स और स्पैम फ़ोल्डर देखें।',
        'या ईमेलचे खाते असल्यास पासवर्ड बदलण्याची लिंक पाठवली आहे. इनबॉक्स आणि स्पॅम फोल्डर पाहा.',
      ],
  'Could not send the reset email.': [
    'रीसेट ईमेल भेजा नहीं जा सका।',
    'रीसेट ईमेल पाठवता आला नाही.',
  ],
  'Email login failed.': ['ईमेल लॉगिन विफल।', 'ईमेल लॉगिन अयशस्वी.'],
  'Employee ID': ['कर्मचारी ID', 'कर्मचारी ID'],
  'End date (optional)': ['अंतिम तारीख (वैकल्पिक)', 'शेवटची तारीख (ऐच्छिक)'],
  'Enter SMS OTP': ['SMS OTP डालें', 'SMS OTP टाका'],
  'Enter a message of at least 10 characters.': [
    'कम से कम 10 अक्षरों का संदेश लिखें।',
    'किमान 10 अक्षरांचा संदेश लिहा.',
  ],
  'Enter a title of at least 3 characters.': [
    'कम से कम 3 अक्षरों का शीर्षक लिखें।',
    'किमान 3 अक्षरांचे शीर्षक लिहा.',
  ],
  'Enter a valid 10-digit mobile number.': [
    'सही 10 अंकों का मोबाइल नंबर डालें।',
    'योग्य 10 अंकी मोबाइल क्रमांक टाका.',
  ],
  'Enter approval or rejection remarks': [
    'मंज़ूरी या अस्वीकृति की टिप्पणी लिखें',
    'मान्यता किंवा नकाराचा शेरा लिहा',
  ],
  'Enter at least 3 characters.': [
    'कम से कम 3 अक्षर लिखें।',
    'किमान 3 अक्षरे लिहा.',
  ],
  'Enter official water level and storage readings': [
    'आधिकारिक जल स्तर और भंडारण रीडिंग डालें',
    'अधिकृत पाणीपातळी आणि साठ्याच्या नोंदी टाका',
  ],
  'Enter the issuing office or reference.': [
    'जारी करने वाला कार्यालय या संदर्भ लिखें।',
    'जारी करणारे कार्यालय किंवा संदर्भ लिहा.',
  ],
  'Enter the official source of this schedule.': [
    'इस समय-सारणी का आधिकारिक स्रोत लिखें।',
    'या वेळापत्रकाचा अधिकृत स्रोत लिहा.',
  ],
  'Enter the six-digit OTP.': ['छह अंकों का OTP डालें।', 'सहा अंकी OTP टाका.'],
  'Enter your email address': ['अपना ईमेल पता डालें', 'तुमचा ईमेल पत्ता टाका'],
  'Enter your email address and password.': [
    'अपना ईमेल पता और पासवर्ड डालें।',
    'तुमचा ईमेल पत्ता आणि पासवर्ड टाका.',
  ],
  'Every approval, verification, edit and assignment': [
    'हर मंज़ूरी, सत्यापन, बदलाव और नियुक्ति',
    'प्रत्येक मान्यता, पडताळणी, बदल आणि नेमणूक',
  ],
  'Example: Executive Engineer': [
    'उदाहरण: कार्यकारी अभियंता',
    'उदाहरण: कार्यकारी अभियंता',
  ],
  'Example: Water Resources Department': [
    'उदाहरण: जल संसाधन विभाग',
    'उदाहरण: जलसंपदा विभाग',
  ],
  'Explain why this measurement is incorrect.': [
    'बताएँ कि यह माप गलत क्यों है।',
    'ही मोजणी चुकीची का आहे ते सांगा.',
  ],
  'Feedback': ['प्रतिक्रिया', 'अभिप्राय'],
  'Filter by district': ['ज़िले से छाँटें', 'जिल्ह्यानुसार निवडा'],
  'For example: 6:00 AM to 8:00 AM': [
    'उदाहरण: सुबह 6:00 से 8:00',
    'उदाहरण: सकाळी 6:00 ते 8:00',
  ],
  'For example: Alternate-day supply, Ward 5': [
    'उदाहरण: एक दिन छोड़कर आपूर्ति, वार्ड 5',
    'उदाहरण: एक दिवसाआड पाणीपुरवठा, प्रभाग 5',
  ],
  'For example: Daily, alternate days': [
    'उदाहरण: रोज़, एक दिन छोड़कर',
    'उदाहरण: दररोज, एक दिवसाआड',
  ],
  'Full Name': ['पूरा नाम', 'पूर्ण नाव'],
  'Government Admin Portal': ['सरकारी प्रशासन पोर्टल', 'शासकीय प्रशासन पोर्टल'],
  'Government Official Registration': [
    'सरकारी अधिकारी पंजीकरण',
    'शासकीय अधिकारी नोंदणी',
  ],
  'Government operator added.': [
    'सरकारी संचालक जोड़ा गया।',
    'शासकीय चालक जोडला.',
  ],
  'Government operators you add are authorised immediately.': [
    'आपके जोड़े सरकारी संचालक तुरंत अधिकृत होते हैं।',
    'तुम्ही जोडलेले शासकीय चालक लगेच अधिकृत होतात.',
  ],
  'If you change the role, set the area afterwards in Official Accounts.': [
    'भूमिका बदलें तो बाद में आधिकारिक खाते में क्षेत्र तय करें।',
    'भूमिका बदलल्यास नंतर अधिकृत खाती मध्ये परिसर ठरवा.',
  ],
  'Import Completed': ['आयात पूरा हुआ', 'आयात पूर्ण झाली'],
  'Import Dam Database': ['बाँध डेटाबेस आयात करें', 'धरण डेटाबेस आयात करा'],
  'Imported records have pending verification and draft publication status.': [
    'आयातित रिकॉर्ड सत्यापन लंबित और ड्राफ़्ट स्थिति में हैं।',
    'आयात केलेल्या नोंदी पडताळणी प्रलंबित आणि मसुदा स्थितीत आहेत.',
  ],
  'Importing dam records into Firestore...': [
    'बाँध रिकॉर्ड Firestore में आयात हो रहे हैं...',
    'धरणाच्या नोंदी Firestore मध्ये आयात होत आहेत...',
  ],
  'Internal note (optional)': [
    'आंतरिक टिप्पणी (वैकल्पिक)',
    'अंतर्गत टीप (ऐच्छिक)',
  ],
  'Invalid records': ['अमान्य रिकॉर्ड', 'अवैध नोंदी'],
  'Issuing office, order number or notice reference': [
    'जारी करने वाला कार्यालय, आदेश संख्या या सूचना संदर्भ',
    'जारी करणारे कार्यालय, आदेश क्रमांक किंवा सूचना संदर्भ',
  ],
  'Jal Sanchar Admin': ['जल संचार प्रशासन', 'जल संचार प्रशासन'],
  'Jurisdiction': ['अधिकार क्षेत्र', 'कार्यक्षेत्र'],
  'Jurisdiction type': ['अधिकार क्षेत्र का प्रकार', 'कार्यक्षेत्राचा प्रकार'],
  'Latitude': ['अक्षांश', 'अक्षांश'],
  'Loading Maharashtra districts...': [
    'महाराष्ट्र के ज़िले लोड हो रहे हैं...',
    'महाराष्ट्रातील जिल्हे लोड होत आहेत...',
  ],
  'Loading applications...': [
    'आवेदन लोड हो रहे हैं...',
    'अर्ज लोड होत आहेत...',
  ],
  'Local administrators add government operators and approve private sellers here.':
      [
        'स्थानीय प्रशासक यहाँ सरकारी संचालक जोड़ते और निजी विक्रेताओं को स्वीकृत करते हैं।',
        'स्थानिक प्रशासक येथे शासकीय चालक जोडतात आणि खाजगी विक्रेत्यांना मान्यता देतात.',
      ],
  'Longitude': ['देशांतर', 'रेखांश'],
  'Maharashtra Dam Directory': ['महाराष्ट्र बाँध सूची', 'महाराष्ट्र धरण यादी'],
  'Manage Maharashtra dam directory': [
    'महाराष्ट्र बाँध सूची प्रबंधित करें',
    'महाराष्ट्र धरण यादी व्यवस्थापित करा',
  ],
  'Manage dam records within your authorized jurisdiction.': [
    'अपने अधिकृत क्षेत्र के बाँध रिकॉर्ड प्रबंधित करें।',
    'तुमच्या अधिकृत कार्यक्षेत्रातील धरणांच्या नोंदी व्यवस्थापित करा.',
  ],
  'Mark completed': ['पूर्ण चिह्नित करें', 'पूर्ण म्हणून नोंदवा'],
  'Mark feedback reviewed': [
    'प्रतिक्रिया देखी गई चिह्नित करें',
    'अभिप्राय पाहिला म्हणून नोंदवा',
  ],
  'Mark request completed': [
    'अनुरोध पूर्ण चिह्नित करें',
    'विनंती पूर्ण म्हणून नोंदवा',
  ],
  'Measurement Verification': ['माप सत्यापन', 'मोजणी पडताळणी'],
  'Measurement saved. It is pending verification.': [
    'माप सहेजा गया। सत्यापन लंबित है।',
    'मोजणी जतन झाली. पडताळणी प्रलंबित आहे.',
  ],
  'Mobile Number': ['मोबाइल नंबर', 'मोबाइल क्रमांक'],
  'Municipal Corporation': ['नगर निगम', 'महानगरपालिका'],
  'Municipal Council': ['नगर परिषद', 'नगरपरिषद'],
  'New official applications will appear here.': [
    'नए अधिकारी आवेदन यहाँ दिखेंगे।',
    'नवीन अधिकारी अर्ज येथे दिसतील.',
  ],
  'New submissions will appear here.': [
    'नई प्रविष्टियाँ यहाँ दिखेंगी।',
    'नवीन सादरीकरणे येथे दिसतील.',
  ],
  'No Pending Applications': ['कोई लंबित आवेदन नहीं', 'प्रलंबित अर्ज नाहीत'],
  'No administration modules are assigned to this account.': [
    'इस खाते को कोई प्रशासन मॉड्यूल नहीं दिया गया है।',
    'या खात्याला कोणतेही प्रशासन मॉड्यूल दिलेले नाही.',
  ],
  'No announcements or notices match this view. Use Add to publish one.': [
    'कोई घोषणा या सूचना नहीं मिली। प्रकाशित करने के लिए जोड़ें दबाएँ।',
    'कोणतीही घोषणा किंवा सूचना जुळत नाही. प्रसिद्ध करण्यासाठी जोडा दाबा.',
  ],
  'No complaints': ['कोई शिकायत नहीं', 'तक्रारी नाहीत'],
  'No dam records found': [
    'कोई बाँध रिकॉर्ड नहीं मिला',
    'धरणाच्या नोंदी सापडल्या नाहीत',
  ],
  'No entries yet': ['अभी कोई प्रविष्टि नहीं', 'अद्याप नोंदी नाहीत'],
  'No feedback yet': ['अभी कोई प्रतिक्रिया नहीं', 'अद्याप अभिप्राय नाही'],
  'No managed dam records are available in Firestore for this account scope yet.':
      [
        'इस खाते के क्षेत्र के लिए अभी कोई बाँध रिकॉर्ड उपलब्ध नहीं है।',
        'या खात्याच्या कार्यक्षेत्रासाठी अद्याप धरणाच्या नोंदी उपलब्ध नाहीत.',
      ],
  'No officials found': ['कोई अधिकारी नहीं मिला', 'अधिकारी सापडले नाहीत'],
  'No pending applications': ['कोई लंबित आवेदन नहीं', 'प्रलंबित अर्ज नाहीत'],
  'No pending measurements.': ['कोई लंबित माप नहीं।', 'प्रलंबित मोजणी नाही.'],
  'No project videos': ['कोई परियोजना वीडियो नहीं', 'प्रकल्प व्हिडिओ नाहीत'],
  'No recorded actions': ['कोई दर्ज कार्रवाई नहीं', 'नोंदवलेल्या कृती नाहीत'],
  'No registration application was found.': [
    'कोई पंजीकरण आवेदन नहीं मिला।',
    'नोंदणी अर्ज सापडला नाही.',
  ],
  'No requests': ['कोई अनुरोध नहीं', 'विनंत्या नाहीत'],
  'No schedules': ['कोई समय-सारणी नहीं', 'वेळापत्रके नाहीत'],
  'No tanker operators': ['कोई टैंकर संचालक नहीं', 'टँकर चालक नाहीत'],
  'No tankers registered': ['कोई टैंकर पंजीकृत नहीं', 'टँकर नोंदणीकृत नाहीत'],
  'No water schedules match this view. Use Add Schedule to enter one from an official order.':
      [
        'कोई समय-सारणी नहीं मिली। आधिकारिक आदेश से जोड़ने के लिए समय-सारणी जोड़ें दबाएँ।',
        'कोणतेही वेळापत्रक जुळत नाही. अधिकृत आदेशावरून जोडण्यासाठी वेळापत्रक जोडा दाबा.',
      ],
  'Not available': ['उपलब्ध नहीं', 'उपलब्ध नाही'],
  'Not provided': ['नहीं दिया', 'दिलेले नाही'],
  'Not yet published': ['अभी प्रकाशित नहीं', 'अद्याप प्रसिद्ध नाही'],
  'Note (optional)': ['टिप्पणी (वैकल्पिक)', 'टीप (ऐच्छिक)'],
  'Nothing here yet': ['अभी यहाँ कुछ नहीं', 'अद्याप येथे काही नाही'],
  'Number': ['नंबर', 'क्रमांक'],
  'OTP sending failed.': ['OTP भेजना विफल।', 'OTP पाठवणे अयशस्वी.'],
  'OTP verification failed.': ['OTP सत्यापन विफल।', 'OTP पडताळणी अयशस्वी.'],
  'Official Accounts': ['आधिकारिक खाते', 'अधिकृत खाती'],
  'Official Administration Portal': [
    'आधिकारिक प्रशासन पोर्टल',
    'अधिकृत प्रशासन पोर्टल',
  ],
  'Official Administrator': ['आधिकारिक प्रशासक', 'अधिकृत प्रशासक'],
  'Official Applications': ['अधिकारी आवेदन', 'अधिकारी अर्ज'],
  'Official Email': ['आधिकारिक ईमेल', 'अधिकृत ईमेल'],
  'Official Login': ['अधिकारी लॉगिन', 'अधिकारी लॉगिन'],
  'Official source (department, notification or GR number)': [
    'आधिकारिक स्रोत (विभाग, अधिसूचना या GR नंबर)',
    'अधिकृत स्रोत (विभाग, अधिसूचना किंवा शासन निर्णय क्रमांक)',
  ],
  'Official website (https://, optional)': [
    'आधिकारिक वेबसाइट (https://, वैकल्पिक)',
    'अधिकृत संकेतस्थळ (https://, ऐच्छिक)',
  ],
  'Only the State Administrator can view these.': [
    'इन्हें केवल राज्य प्रशासक देख सकते हैं।',
    'हे फक्त राज्य प्रशासक पाहू शकतात.',
  ],
  'Only the administrators can view audit history.': [
    'ऑडिट इतिहास केवल प्रशासक देख सकते हैं।',
    'लेखापरीक्षण इतिहास फक्त प्रशासक पाहू शकतात.',
  ],
  'Open': ['खुली', 'खुली'],
  'Open complaints': ['खुली शिकायतें', 'खुल्या तक्रारी'],
  'Operator name': ['संचालक का नाम', 'चालकाचे नाव'],
  'Operator updated.': ['संचालक अपडेट हुआ।', 'चालक अद्ययावत झाला.'],
  'Operators': ['संचालक', 'चालक'],
  'Password': ['पासवर्ड', 'पासवर्ड'],
  'Password must contain at least 6 characters.': [
    'पासवर्ड में कम से कम 6 अक्षर होने चाहिए।',
    'पासवर्डमध्ये किमान 6 अक्षरे असावीत.',
  ],
  'Passwords do not match.': ['पासवर्ड मेल नहीं खाते।', 'पासवर्ड जुळत नाहीत.'],
  'Permission required': ['अनुमति आवश्यक', 'परवानगी आवश्यक'],
  'Personal Data Requests': [
    'व्यक्तिगत डेटा अनुरोध',
    'वैयक्तिक माहिती विनंत्या',
  ],
  'Phone (optional)': ['फ़ोन (वैकल्पिक)', 'फोन (ऐच्छिक)'],
  'Please choose your district and, for your role, your area.': [
    'कृपया अपना ज़िला और अपनी भूमिका के लिए क्षेत्र चुनें।',
    'कृपया तुमचा जिल्हा आणि तुमच्या भूमिकेसाठी परिसर निवडा.',
  ],
  'Please complete all account information fields.': [
    'कृपया खाते की सभी जानकारी भरें।',
    'कृपया खात्याची सर्व माहिती भरा.',
  ],
  'Please create your account first.': [
    'कृपया पहले अपना खाता बनाएँ।',
    'कृपया आधी तुमचे खाते तयार करा.',
  ],
  'Please enter a reason for rejection.': [
    'कृपया अस्वीकृति का कारण लिखें।',
    'कृपया नकाराचे कारण लिहा.',
  ],
  'Please enter a reason of at least 5 characters.': [
    'कृपया कम से कम 5 अक्षरों का कारण लिखें।',
    'कृपया किमान 5 अक्षरांचे कारण लिहा.',
  ],
  'Please select a dam': ['कृपया बाँध चुनें', 'कृपया धरण निवडा'],
  'Please select a dam first.': [
    'कृपया पहले बाँध चुनें।',
    'कृपया आधी धरण निवडा.',
  ],
  'Please select an administrator role.': [
    'कृपया प्रशासक भूमिका चुनें।',
    'कृपया प्रशासक भूमिका निवडा.',
  ],
  'Please select the assigned district.': [
    'कृपया निर्धारित ज़िला चुनें।',
    'कृपया नेमलेला जिल्हा निवडा.',
  ],
  'Please select your requested role.': [
    'कृपया अपनी माँगी गई भूमिका चुनें।',
    'कृपया तुम्हाला हवी असलेली भूमिका निवडा.',
  ],
  'Please sign in again.': [
    'कृपया फिर से साइन इन करें।',
    'कृपया पुन्हा साइन इन करा.',
  ],
  'Private': ['निजी', 'खाजगी'],
  'Project Videos': ['परियोजना वीडियो', 'प्रकल्प व्हिडिओ'],
  'Project video approved': [
    'परियोजना वीडियो स्वीकृत',
    'प्रकल्प व्हिडिओ मंजूर',
  ],
  'Project videos': ['परियोजना वीडियो', 'प्रकल्प व्हिडिओ'],
  'Publication safeguards': ['प्रकाशन सुरक्षा', 'प्रसिद्धी सुरक्षा'],
  'Publication status': ['प्रकाशन स्थिति', 'प्रसिद्धी स्थिती'],
  'Publish': ['प्रकाशित करें', 'प्रसिद्ध करा'],
  'Publish for Citizens': [
    'नागरिकों के लिए प्रकाशित करें',
    'नागरिकांसाठी प्रसिद्ध करा',
  ],
  'Publish measurement?': ['माप प्रकाशित करें?', 'मोजणी प्रसिद्ध करायची?'],
  'Publish official updates and important notices': [
    'आधिकारिक अपडेट और महत्वपूर्ण सूचनाएँ प्रकाशित करें',
    'अधिकृत अपडेट्स आणि महत्त्वाच्या सूचना प्रसिद्ध करा',
  ],
  'Publish scheme information and help contacts': [
    'योजना जानकारी और सहायता संपर्क प्रकाशित करें',
    'योजनांची माहिती आणि मदत संपर्क प्रसिद्ध करा',
  ],
  'Publish water supply and dam release schedules': [
    'जल आपूर्ति और बाँध से पानी छोड़ने की समय-सारणी प्रकाशित करें',
    'पाणीपुरवठा आणि धरण विसर्गाची वेळापत्रके प्रसिद्ध करा',
  ],
  'Published.': ['प्रकाशित हुआ।', 'प्रसिद्ध झाले.'],
  'Ratings and comments from citizens will appear here.': [
    'नागरिकों की रेटिंग और टिप्पणियाँ यहाँ दिखेंगी।',
    'नागरिकांचे रेटिंग आणि अभिप्राय येथे दिसतील.',
  ],
  'Reactivate access': ['पहुँच फिर से शुरू करें', 'प्रवेश पुन्हा सुरू करा'],
  'Reason': ['कारण', 'कारण'],
  'Reason for rejection': ['अस्वीकृति का कारण', 'नकाराचे कारण'],
  'Reason for suspension': ['निलंबन का कारण', 'निलंबनाचे कारण'],
  'Record licence, permit or water source certificate numbers you checked. These are visible only to officials and the operator.':
      [
        'आपके जाँचे लाइसेंस, परमिट या जल स्रोत प्रमाणपत्र नंबर दर्ज करें। ये केवल अधिकारी और संचालक देख सकते हैं।',
        'तुम्ही तपासलेले परवाना, परमिट किंवा जलस्रोत प्रमाणपत्र क्रमांक नोंदवा. हे फक्त अधिकारी आणि चालक पाहू शकतात.',
      ],
  'Record official reservoir measurements. Saved records remain unpublished until verified and approved.':
      [
        'आधिकारिक जलाशय माप दर्ज करें। सहेजे गए रिकॉर्ड सत्यापन और मंज़ूरी तक अप्रकाशित रहते हैं।',
        'अधिकृत जलाशय मोजणी नोंदवा. जतन केलेल्या नोंदी पडताळणी व मान्यता होईपर्यंत अप्रसिद्ध राहतात.',
      ],
  'Refresh': ['ताज़ा करें', 'रिफ्रेश करा'],
  'Refresh which areas have an official': [
    'कौन से क्षेत्रों में अधिकारी हैं, ताज़ा करें',
    'कोणत्या परिसरांत अधिकारी आहेत ते रिफ्रेश करा',
  ],
  'Register': ['पंजीकरण करें', 'नोंदणी करा'],
  'Register as Government Official': [
    'सरकारी अधिकारी के रूप में पंजीकरण करें',
    'शासकीय अधिकारी म्हणून नोंदणी करा',
  ],
  'Register tanker': ['टैंकर पंजीकृत करें', 'टँकर नोंदवा'],
  'Registered Email': ['पंजीकृत ईमेल', 'नोंदणीकृत ईमेल'],
  'Reject': ['अस्वीकृत करें', 'नाकारा'],
  'Reject Application': ['आवेदन अस्वीकृत करें', 'अर्ज नाकारा'],
  'Reject Application?': ['आवेदन अस्वीकृत करें?', 'अर्ज नाकारायचा?'],
  'Reject measurement': ['माप अस्वीकृत करें', 'मोजणी नाकारा'],
  'Remove end date': ['अंतिम तारीख हटाएँ', 'शेवटची तारीख काढा'],
  'Reports and Statistics': ['रिपोर्ट और आँकड़े', 'अहवाल आणि आकडेवारी'],
  'Requests, deliveries, complaints and operators by area': [
    'क्षेत्र के अनुसार अनुरोध, आपूर्ति, शिकायतें और संचालक',
    'परिसरानुसार विनंत्या, पुरवठा, तक्रारी आणि चालक',
  ],
  'Respond to citizen complaints and update their status': [
    'नागरिकों की शिकायतों का जवाब दें और स्थिति अपडेट करें',
    'नागरिकांच्या तक्रारींना उत्तर द्या आणि स्थिती अद्ययावत करा',
  ],
  'Response to the citizen': ['नागरिक को जवाब', 'नागरिकाला उत्तर'],
  'Restricted access for authorized government officials only.': [
    'केवल अधिकृत सरकारी अधिकारियों के लिए।',
    'फक्त अधिकृत शासकीय अधिकाऱ्यांसाठी.',
  ],
  'Review Application': ['आवेदन देखें', 'अर्ज तपासा'],
  'Review Remarks': ['समीक्षा टिप्पणी', 'तपासणी शेरा'],
  'Review submitted reservoir measurements': [
    'जमा किए गए जलाशय माप देखें',
    'सादर केलेल्या जलाशय मोजणी तपासा',
  ],
  'Review this submission before verifying or rejecting it.': [
    'सत्यापित या अस्वीकृत करने से पहले इसे देखें।',
    'पडताळण्यापूर्वी किंवा नाकारण्यापूर्वी हे तपासा.',
  ],
  'Review, approve and reject official registrations': [
    'अधिकारी पंजीकरण देखें, स्वीकृत या अस्वीकृत करें',
    'अधिकारी नोंदणी तपासा, मंजूर करा किंवा नाकारा',
  ],
  'Reviewed': ['देखा गया', 'तपासले'],
  'River': ['नदी', 'नदी'],
  'Role': ['भूमिका', 'भूमिका'],
  'Save': ['सहेजें', 'जतन करा'],
  'Save changes': ['बदलाव सहेजें', 'बदल जतन करा'],
  'Save draft': ['ड्राफ़्ट सहेजें', 'मसुदा जतन करा'],
  'Saved.': ['सहेजा गया।', 'जतन झाले.'],
  'Saving...': ['सहेजा जा रहा है...', 'जतन होत आहे...'],
  'Schedule actions': ['समय-सारणी कार्रवाई', 'वेळापत्रक कृती'],
  'Schedule updated.': ['समय-सारणी अपडेट हुई।', 'वेळापत्रक अद्ययावत झाले.'],
  'Scheme': ['योजना', 'योजना'],
  'Scheme name': ['योजना का नाम', 'योजनेचे नाव'],
  'Schemes and Help Contacts': [
    'योजनाएँ और सहायता संपर्क',
    'योजना आणि मदत संपर्क',
  ],
  'Scope ID': ['क्षेत्र ID', 'कार्यक्षेत्र ID'],
  'Search by name': ['नाम से खोजें', 'नावाने शोधा'],
  'Search dam name, ID, district or river': [
    'बाँध का नाम, ID, ज़िला या नदी खोजें',
    'धरणाचे नाव, ID, जिल्हा किंवा नदी शोधा',
  ],
  'Select a district.': ['ज़िला चुनें।', 'जिल्हा निवडा.'],
  'Select a jurisdiction': ['अधिकार क्षेत्र चुनें', 'कार्यक्षेत्र निवडा'],
  'Select a start date.': ['शुरुआती तारीख चुनें।', 'सुरुवातीची तारीख निवडा.'],
  'Select an area.': ['क्षेत्र चुनें।', 'परिसर निवडा.'],
  'Select requested role': ['माँगी गई भूमिका चुनें', 'हवी असलेली भूमिका निवडा'],
  'Send': ['भेजें', 'पाठवा'],
  'Send older complaints to districts': [
    'पुरानी शिकायतें ज़िलों को भेजें',
    'जुन्या तक्रारी जिल्ह्यांकडे पाठवा',
  ],
  'Send older complaints to districts?': [
    'पुरानी शिकायतें ज़िलों को भेजें?',
    'जुन्या तक्रारी जिल्ह्यांकडे पाठवायच्या?',
  ],
  'Service areas': ['सेवा क्षेत्र', 'सेवा क्षेत्रे'],
  'Something went wrong while creating your account.': [
    'आपका खाता बनाते समय कुछ गड़बड़ हुई।',
    'तुमचे खाते तयार करताना काहीतरी चुकले.',
  ],
  'Something went wrong. Please try again.': [
    'कुछ गड़बड़ हुई। कृपया फिर से प्रयास करें।',
    'काहीतरी चुकले. कृपया पुन्हा प्रयत्न करा.',
  ],
  'Start Import': ['आयात शुरू करें', 'आयात सुरू करा'],
  'Start date': ['शुरुआती तारीख', 'सुरुवातीची तारीख'],
  'State-wide': ['पूरे राज्य में', 'संपूर्ण राज्यात'],
  'Status': ['स्थिति', 'स्थिती'],
  'Submit your details for verification by the Jal Sanchar State Administrator.':
      [
        'जल संचार राज्य प्रशासक द्वारा सत्यापन के लिए अपना विवरण जमा करें।',
        'जल संचार राज्य प्रशासकाच्या पडताळणीसाठी तुमचा तपशील सादर करा.',
      ],
  'Submitting this form does not grant administrator access. The office above yours, or the State Administrator, must approve your application.':
      [
        'यह फ़ॉर्म जमा करने से प्रशासक पहुँच नहीं मिलती। आपके ऊपर के कार्यालय या राज्य प्रशासक को आपका आवेदन स्वीकृत करना होगा।',
        'हा फॉर्म सादर केल्याने प्रशासक प्रवेश मिळत नाही. तुमच्या वरच्या कार्यालयाने किंवा राज्य प्रशासकाने तुमचा अर्ज मंजूर केला पाहिजे.',
      ],
  'Submitting...': ['जमा हो रहा है...', 'सादर होत आहे...'],
  'Successfully imported': ['सफलतापूर्वक आयात', 'यशस्वीपणे आयात'],
  'Suspend': ['निलंबित करें', 'निलंबित करा'],
  'Suspend access': ['पहुँच निलंबित करें', 'प्रवेश निलंबित करा'],
  'Suspend, reactivate or change an official\'s role and district': [
    'अधिकारी को निलंबित करें, फिर से शुरू करें या भूमिका और ज़िला बदलें',
    'अधिकाऱ्याला निलंबित करा, पुन्हा सुरू करा किंवा भूमिका व जिल्हा बदला',
  ],
  'Suspended': ['निलंबित', 'निलंबित'],
  'Taluka, village, ward or locality': [
    'तालुका, गाँव, वार्ड या मोहल्ला',
    'तालुका, गाव, प्रभाग किंवा वस्ती',
  ],
  'Talukas, villages or wards, separated by commas': [
    'तालुका, गाँव या वार्ड, अल्पविराम से अलग',
    'तालुके, गावे किंवा प्रभाग, स्वल्पविरामाने वेगळे',
  ],
  'Tanker Sellers': ['टैंकर विक्रेता', 'टँकर विक्रेते'],
  'Tanker activated.': ['टैंकर सक्रिय हुआ।', 'टँकर सक्रिय झाला.'],
  'Tanker vehicles of approved operators appear here.': [
    'स्वीकृत संचालकों के टैंकर वाहन यहाँ दिखते हैं।',
    'मंजूर चालकांची टँकर वाहने येथे दिसतात.',
  ],
  'Tankers': ['टैंकर', 'टँकर'],
  'This dam has no administrative scope assigned.': [
    'इस बाँध का कोई प्रशासनिक क्षेत्र तय नहीं है।',
    'या धरणाला प्रशासकीय कार्यक्षेत्र दिलेले नाही.',
  ],
  'This is published. Changes are visible to citizens as soon as you save.': [
    'यह प्रकाशित है। सहेजते ही बदलाव नागरिकों को दिखेंगे।',
    'हे प्रसिद्ध आहे. जतन करताच बदल नागरिकांना दिसतील.',
  ],
  'This record will be saved as Pending Verification and Draft. It will not appear in the citizen app until the official verification and publication process is completed.':
      [
        'यह रिकॉर्ड सत्यापन लंबित और ड्राफ़्ट के रूप में सहेजा जाएगा। आधिकारिक सत्यापन और प्रकाशन पूरा होने तक यह नागरिक ऐप में नहीं दिखेगा।',
        'ही नोंद पडताळणी प्रलंबित आणि मसुदा म्हणून जतन होईल. अधिकृत पडताळणी व प्रसिद्धी पूर्ण होईपर्यंत ती नागरिक ॲपमध्ये दिसणार नाही.',
      ],
  'This schedule is published. Changes are visible to citizens as soon as you save.':
      [
        'यह समय-सारणी प्रकाशित है। सहेजते ही बदलाव नागरिकों को दिखेंगे।',
        'हे वेळापत्रक प्रसिद्ध आहे. जतन करताच बदल नागरिकांना दिसतील.',
      ],
  'This verified reading will become available to citizens.': [
    'यह सत्यापित रीडिंग नागरिकों को दिखेगी।',
    'ही पडताळलेली नोंद नागरिकांना दिसेल.',
  ],
  'Total records': ['कुल रिकॉर्ड', 'एकूण नोंदी'],
  'Unable to load': ['लोड नहीं हो सका', 'लोड होऊ शकले नाही'],
  'Unable to load accounts': [
    'खाते लोड नहीं हो सके',
    'खाती लोड होऊ शकली नाहीत',
  ],
  'Unable to load application count': [
    'आवेदन संख्या लोड नहीं हो सकी',
    'अर्जांची संख्या लोड होऊ शकली नाही',
  ],
  'Unable to load audit history': [
    'ऑडिट इतिहास लोड नहीं हो सका',
    'लेखापरीक्षण इतिहास लोड होऊ शकला नाही',
  ],
  'Unable to load complaints': [
    'शिकायतें लोड नहीं हो सकीं',
    'तक्रारी लोड होऊ शकल्या नाहीत',
  ],
  'Unable to load districts.': [
    'ज़िले लोड नहीं हो सके।',
    'जिल्हे लोड होऊ शकले नाहीत.',
  ],
  'Unable to load reports': [
    'रिपोर्ट लोड नहीं हो सकीं',
    'अहवाल लोड होऊ शकले नाहीत',
  ],
  'Unable to load requests': [
    'अनुरोध लोड नहीं हो सके',
    'विनंत्या लोड होऊ शकल्या नाहीत',
  ],
  'Unable to load schedules': [
    'समय-सारणी लोड नहीं हो सकी',
    'वेळापत्रके लोड होऊ शकली नाहीत',
  ],
  'Unable to load updates': [
    'अपडेट लोड नहीं हो सके',
    'अपडेट्स लोड होऊ शकले नाहीत',
  ],
  'Unable to load your application status.': [
    'आपके आवेदन की स्थिति लोड नहीं हो सकी।',
    'तुमच्या अर्जाची स्थिती लोड होऊ शकली नाही.',
  ],
  'Unknown Applicant': ['अज्ञात आवेदक', 'अज्ञात अर्जदार'],
  'Unmapped locations': ['बिना मिलान वाले स्थान', 'न जुळलेली ठिकाणे'],
  'Unmapped records': ['बिना मिलान वाले रिकॉर्ड', 'न जुळलेल्या नोंदी'],
  'Unpublish': ['प्रकाशन हटाएँ', 'प्रसिद्धी काढा'],
  'Until (optional)': ['तक (वैकल्पिक)', 'पर्यंत (ऐच्छिक)'],
  'Update or reply': [
    'अपडेट करें या जवाब दें',
    'अद्ययावत करा किंवा उत्तर द्या',
  ],
  'Vehicle registration number': ['वाहन पंजीकरण नंबर', 'वाहन नोंदणी क्रमांक'],
  'Verification documents': ['सत्यापन दस्तावेज़', 'पडताळणी कागदपत्रे'],
  'Verified': ['सत्यापित', 'पडताळलेले'],
  'Verified operator': ['सत्यापित संचालक', 'पडताळलेला चालक'],
  'Verified successfully. Awaiting state-level publication.': [
    'सत्यापन हुआ। राज्य स्तर पर प्रकाशन की प्रतीक्षा।',
    'पडताळणी झाली. राज्यस्तरीय प्रसिद्धीची प्रतीक्षा.',
  ],
  'Verify': ['सत्यापित करें', 'पडताळा'],
  'Verify OTP & Sign In': [
    'OTP सत्यापित कर साइन इन करें',
    'OTP पडताळून साइन इन करा',
  ],
  'Verify and publish dam?': [
    'बाँध सत्यापित कर प्रकाशित करें?',
    'धरण पडताळून प्रसिद्ध करायचे?',
  ],
  'Verify measurement?': ['माप सत्यापित करें?', 'मोजणी पडताळायची?'],
  'Video approved.': ['वीडियो स्वीकृत हुआ।', 'व्हिडिओ मंजूर झाला.'],
  'Videos and Feedback': ['वीडियो और प्रतिक्रिया', 'व्हिडिओ आणि अभिप्राय'],
  'Videos submitted by citizens will appear here.': [
    'नागरिकों के भेजे वीडियो यहाँ दिखेंगे।',
    'नागरिकांनी पाठवलेले व्हिडिओ येथे दिसतील.',
  ],
  'View approved tanker operators across districts': [
    'सभी ज़िलों के स्वीकृत टैंकर संचालक देखें',
    'सर्व जिल्ह्यांतील मंजूर टँकर चालक पहा',
  ],
  'View only. Local administrators approve sellers in their district.': [
    'केवल देखने के लिए। स्थानीय प्रशासक अपने ज़िले में विक्रेताओं को स्वीकृत करते हैं।',
    'फक्त पाहण्यासाठी. स्थानिक प्रशासक त्यांच्या जिल्ह्यातील विक्रेत्यांना मान्यता देतात.',
  ],
  'Water Schedules': ['पानी की समय-सारणी', 'पाण्याची वेळापत्रके'],
  'What was done (shown to the citizen)': [
    'क्या किया गया (नागरिक को दिखेगा)',
    'काय केले (नागरिकाला दिसेल)',
  ],
  'Whole district': ['पूरा ज़िला', 'संपूर्ण जिल्हा'],
  'Withdraw': ['वापस लें', 'मागे घ्या'],
  'You are not authorized for this area.': [
    'आप इस क्षेत्र के लिए अधिकृत नहीं हैं।',
    'तुम्ही या परिसरासाठी अधिकृत नाही.',
  ],
  'You are not authorized for this district.': [
    'आप इस ज़िले के लिए अधिकृत नहीं हैं।',
    'तुम्ही या जिल्ह्यासाठी अधिकृत नाही.',
  ],
  'You are not authorized for this jurisdiction.': [
    'आप इस अधिकार क्षेत्र के लिए अधिकृत नहीं हैं।',
    'तुम्ही या कार्यक्षेत्रासाठी अधिकृत नाही.',
  ],
  'You are not authorized to access Dam Management.': [
    'आप बाँध प्रबंधन के लिए अधिकृत नहीं हैं।',
    'तुम्ही धरण व्यवस्थापनासाठी अधिकृत नाही.',
  ],
  'You can keep this screen open. The status will update automatically when the application is reviewed.':
      [
        'आप यह स्क्रीन खुली रख सकते हैं। आवेदन देखे जाने पर स्थिति अपने आप अपडेट होगी।',
        'तुम्ही ही स्क्रीन उघडी ठेवू शकता. अर्ज तपासल्यावर स्थिती आपोआप अद्ययावत होईल.',
      ],
  'You cannot edit this dam record.': [
    'आप यह बाँध रिकॉर्ड नहीं बदल सकते।',
    'तुम्ही ही धरण नोंद संपादित करू शकत नाही.',
  ],
  'You do not have access to this dam scope.': [
    'आपको इस बाँध क्षेत्र की पहुँच नहीं है।',
    'तुम्हाला या धरण कार्यक्षेत्राचा प्रवेश नाही.',
  ],
  'You do not have permission to review measurements.': [
    'आपको माप देखने की अनुमति नहीं है।',
    'तुम्हाला मोजणी तपासण्याची परवानगी नाही.',
  ],
  'Your application has already been approved.': [
    'आपका आवेदन पहले ही स्वीकृत हो चुका है।',
    'तुमचा अर्ज आधीच मंजूर झाला आहे.',
  ],
  'Your application has been approved. Please sign in again to access the administrator portal.':
      [
        'आपका आवेदन स्वीकृत हुआ। प्रशासक पोर्टल के लिए फिर से साइन इन करें।',
        'तुमचा अर्ज मंजूर झाला. प्रशासक पोर्टलसाठी पुन्हा साइन इन करा.',
      ],
  'Your application is already pending.': [
    'आपका आवेदन पहले से लंबित है।',
    'तुमचा अर्ज आधीच प्रलंबित आहे.',
  ],
  'Your assigned role does not permit access to announcements and notices.': [
    'आपकी भूमिका में घोषणाओं और सूचनाओं की पहुँच नहीं है।',
    'तुमच्या भूमिकेला घोषणा आणि सूचनांचा प्रवेश नाही.',
  ],
  'Your assigned role does not permit access to water schedules.': [
    'आपकी भूमिका में पानी की समय-सारणी की पहुँच नहीं है।',
    'तुमच्या भूमिकेला पाण्याच्या वेळापत्रकांचा प्रवेश नाही.',
  ],
  'Your official registration application has been submitted. You can access the administrator portal after your application is approved by the office above yours (for example the taluka office for a Gram Panchayat officer) or by the State Administrator.':
      [
        'आपका अधिकारी पंजीकरण आवेदन जमा हुआ। आपके ऊपर के कार्यालय (जैसे ग्राम पंचायत अधिकारी के लिए तालुका कार्यालय) या राज्य प्रशासक की मंज़ूरी के बाद आप प्रशासक पोर्टल खोल सकेंगे।',
        'तुमचा अधिकारी नोंदणी अर्ज सादर झाला. तुमच्या वरच्या कार्यालयाने (उदा. ग्रामपंचायत अधिकाऱ्यासाठी तालुका कार्यालय) किंवा राज्य प्रशासकाने मंजुरी दिल्यावर तुम्ही प्रशासक पोर्टल उघडू शकाल.',
      ],
  'Your official registration application is awaiting approval by the office above yours or the State Administrator.':
      [
        'आपका अधिकारी पंजीकरण आवेदन आपके ऊपर के कार्यालय या राज्य प्रशासक की मंज़ूरी की प्रतीक्षा में है।',
        'तुमचा अधिकारी नोंदणी अर्ज तुमच्या वरच्या कार्यालयाच्या किंवा राज्य प्रशासकाच्या मान्यतेच्या प्रतीक्षेत आहे.',
      ],
  'Your previous application was rejected. Contact the administrator.': [
    'आपका पिछला आवेदन अस्वीकृत हुआ था। प्रशासक से संपर्क करें।',
    'तुमचा मागील अर्ज नाकारला गेला. प्रशासकाशी संपर्क साधा.',
  ],
  'Managed in the Firebase console': [
    'Firebase कंसोल में प्रबंधित',
    'Firebase कन्सोलमध्ये व्यवस्थापित',
  ],
  '● Pending Review': ['● समीक्षा लंबित', '● तपासणी प्रलंबित'],
  'Mark 2 or more water days to see': [
    'पानी आने के 2 या अधिक दिन चिह्नित करें',
    'पाणी आलेले 2 किंवा अधिक दिवस नोंदवा',
  ],
  'Address or nearby landmark': [
    'पता या पास की पहचान',
    'पत्ता किंवा जवळची खूण',
  ],
  'Advance notice: timing change or planned work.': [
    'पूर्व सूचना: समय में बदलाव या नियोजित काम।',
    'आगाऊ सूचना: वेळेत बदल किंवा नियोजित काम.',
  ],
  'All of Maharashtra': ['पूरा महाराष्ट्र', 'संपूर्ण महाराष्ट्र'],
  'Anything to add in writing': [
    'लिखकर कुछ जोड़ना हो तो',
    'लिहून काही जोडायचे असल्यास',
  ],
  'Area type': ['क्षेत्र का प्रकार', 'परिसराचा प्रकार'],
  'Business name (optional)': [
    'व्यवसाय का नाम (वैकल्पिक)',
    'व्यवसायाचे नाव (ऐच्छिक)',
  ],
  'Choose a district.': ['ज़िला चुनें।', 'जिल्हा निवडा.'],
  'Choose district': ['ज़िला चुनें', 'जिल्हा निवडा'],
  'Choose municipal body': ['नगर निकाय चुनें', 'नागरी स्वराज्य संस्था निवडा'],
  'Choose taluka': ['तालुका चुनें', 'तालुका निवडा'],
  'Choose the one above first': ['पहले ऊपर वाला चुनें', 'आधी वरचे निवडा'],
  'Choose village': ['गाँव चुनें', 'गाव निवडा'],
  'Choose ward': ['वार्ड चुनें', 'प्रभाग निवडा'],
  'Choose your area to see its schedule': [
    'समय-सारणी देखने के लिए अपना क्षेत्र चुनें',
    'वेळापत्रक पाहण्यासाठी तुमचा परिसर निवडा',
  ],
  'Choose your area to see local help contacts.': [
    'स्थानीय सहायता संपर्क देखने के लिए अपना क्षेत्र चुनें।',
    'स्थानिक मदत संपर्क पाहण्यासाठी तुमचा परिसर निवडा.',
  ],
  'City or town': ['शहर या कस्बा', 'शहर किंवा गाव'],
  'Colony (optional)': ['कॉलोनी (वैकल्पिक)', 'वसाहत (ऐच्छिक)'],
  'Contacts could not be loaded.': [
    'संपर्क लोड नहीं हो सके।',
    'संपर्क लोड होऊ शकले नाहीत.',
  ],
  'Could not send OTP.': ['OTP नहीं भेजा जा सका।', 'OTP पाठवता आला नाही.'],
  'Could not submit the complaint. Please try again.': [
    'शिकायत जमा नहीं हो सकी। कृपया फिर से प्रयास करें।',
    'तक्रार सादर करता आली नाही. कृपया पुन्हा प्रयत्न करा.',
  ],
  'Details': ['विवरण', 'तपशील'],
  'Detect your location to find the nearest dams.': [
    'पास के बाँध खोजने के लिए अपना स्थान पता करें।',
    'जवळची धरणे शोधण्यासाठी तुमचे स्थान ओळखा.',
  ],
  'Detecting location...': ['स्थान पता किया जा रहा है...', 'स्थान ओळखत आहे...'],
  'Enter a valid 10-digit Indian mobile number.': [
    'सही 10 अंकों का भारतीय मोबाइल नंबर डालें।',
    'योग्य 10 अंकी भारतीय मोबाइल क्रमांक टाका.',
  ],
  'Enter a valid mobile number.': [
    'सही मोबाइल नंबर डालें।',
    'योग्य मोबाइल क्रमांक टाका.',
  ],
  'Enter the 6-digit OTP.': ['6 अंकों का OTP डालें।', '6 अंकी OTP टाका.'],
  'Enter the place of the problem.': [
    'समस्या की जगह लिखें।',
    'समस्येचे ठिकाण लिहा.',
  ],
  'Government': ['सरकारी', 'शासकीय'],
  'Government Schemes': ['सरकारी योजनाएँ', 'शासकीय योजना'],
  'Hydropower': ['जलविद्युत', 'जलविद्युत'],
  'Last year storage volume': ['पिछले साल का भंडारण', 'मागील वर्षीचा साठा'],
  'Left canal': ['बाईं नहर', 'डावा कालवा'],
  'Loading contacts...': ['संपर्क लोड हो रहे हैं...', 'संपर्क लोड होत आहेत...'],
  'Loading notices...': ['सूचनाएँ लोड हो रही हैं...', 'सूचना लोड होत आहेत...'],
  'Loading...': ['लोड हो रहा है...', 'लोड होत आहे...'],
  'Maharashtra': ['महाराष्ट्र', 'महाराष्ट्र'],
  'Measurement records exist but are not verified and published. Water levels and storage figures will appear here after official publication.':
      [
        'माप के रिकॉर्ड हैं पर अभी सत्यापित और प्रकाशित नहीं हुए। आधिकारिक प्रकाशन के बाद जल स्तर और भंडारण के आँकड़े यहाँ दिखेंगे।',
        'मोजणीच्या नोंदी आहेत पण अद्याप पडताळून प्रसिद्ध झालेल्या नाहीत. अधिकृत प्रसिद्धीनंतर पाणीपातळी आणि साठ्याचे आकडे येथे दिसतील.',
      ],
  'My area': ['मेरा क्षेत्र', 'माझा परिसर'],
  'My complaints from here': ['यहाँ से मेरी शिकायतें', 'येथून माझ्या तक्रारी'],
  'No contacts published for your district yet.': [
    'आपके ज़िले के लिए अभी कोई संपर्क प्रकाशित नहीं हुआ।',
    'तुमच्या जिल्ह्यासाठी अद्याप संपर्क प्रसिद्ध झालेले नाहीत.',
  ],
  'No disruption notices for your district today.': [
    'आज आपके ज़िले में कोई रुकावट की सूचना नहीं।',
    'आज तुमच्या जिल्ह्यात खंडाची सूचना नाही.',
  ],
  'No official announcements have been published for your area yet.': [
    'आपके क्षेत्र के लिए अभी कोई आधिकारिक घोषणा प्रकाशित नहीं हुई।',
    'तुमच्या परिसरासाठी अद्याप अधिकृत घोषणा प्रसिद्ध झालेली नाही.',
  ],
  'No official notices have been published for your area yet.': [
    'आपके क्षेत्र के लिए अभी कोई आधिकारिक सूचना प्रकाशित नहीं हुई।',
    'तुमच्या परिसरासाठी अद्याप अधिकृत सूचना प्रसिद्ध झालेली नाही.',
  ],
  'No scheme information has been published yet.': [
    'अभी योजनाओं की कोई जानकारी प्रकाशित नहीं हुई।',
    'अद्याप योजनांची माहिती प्रसिद्ध झालेली नाही.',
  ],
  'No water': ['पानी नहीं', 'पाणी नाही'],
  'Not chosen yet': ['अभी नहीं चुना', 'अद्याप निवडले नाही'],
  'Not given': ['नहीं दिया', 'दिलेले नाही'],
  'Notices could not be loaded.': [
    'सूचनाएँ लोड नहीं हो सकीं।',
    'सूचना लोड होऊ शकल्या नाहीत.',
  ],
  'Optional': ['वैकल्पिक', 'ऐच्छिक'],
  'Pending': ['लंबित', 'प्रलंबित'],
  'Photo & Voice': ['फ़ोटो और आवाज़', 'फोटो आणि आवाज'],
  'Please choose.': ['कृपया चुनें।', 'कृपया निवडा.'],
  'Published': ['प्रकाशित', 'प्रसिद्ध'],
  'Pull down to try again.': [
    'फिर से प्रयास के लिए नीचे खींचें।',
    'पुन्हा प्रयत्नासाठी खाली ओढा.',
  ],
  'Record your complaint': [
    'अपनी शिकायत रिकॉर्ड करें',
    'तुमची तक्रार रेकॉर्ड करा',
  ],
  'Recording... speak clearly': [
    'रिकॉर्डिंग चल रही है... साफ़ बोलें',
    'रेकॉर्डिंग सुरू आहे... स्पष्ट बोला',
  ],
  'Remarks (optional)': ['टिप्पणी (वैकल्पिक)', 'शेरा (ऐच्छिक)'],
  'Required.': ['ज़रूरी है।', 'आवश्यक.'],
  'Right canal': ['दाईं नहर', 'उजवा कालवा'],
  'Same day last year': ['पिछले साल इसी दिन', 'मागील वर्षी याच दिवशी'],
  'Save My Area': ['मेरा क्षेत्र सहेजें', 'माझा परिसर जतन करा'],
  'Saving Area...': ['क्षेत्र सहेजा जा रहा है...', 'परिसर जतन होत आहे...'],
  'Say what the problem is and since when. Then choose the place.': [
    'बताएँ कि समस्या क्या है और कब से है। फिर जगह चुनें।',
    'समस्या काय आहे आणि कधीपासून आहे ते सांगा. मग ठिकाण निवडा.',
  ],
  'Service areas (comma separated)': [
    'सेवा क्षेत्र (अल्पविराम से अलग)',
    'सेवा क्षेत्रे (स्वल्पविरामाने वेगळी)',
  ],
  'Showing Maharashtra-wide entries. Save your area in My Area to also see your district.':
      [
        'पूरे महाराष्ट्र की जानकारी दिख रही है। अपने ज़िले की जानकारी के लिए मेरा क्षेत्र में अपना क्षेत्र सहेजें।',
        'संपूर्ण महाराष्ट्राची माहिती दिसत आहे. तुमच्या जिल्ह्याची माहिती पाहण्यासाठी माझा परिसर मध्ये तुमचा परिसर जतन करा.',
      ],
  'Signed in': ['साइन इन है', 'साइन इन आहे'],
  'Spillway': ['उत्प्लव मार्ग', 'सांडवा'],
  'Storage now': ['अभी का भंडारण', 'सध्याचा साठा'],
  'Supply restored or general information.': [
    'आपूर्ति बहाल या सामान्य जानकारी।',
    'पाणीपुरवठा पूर्ववत किंवा सामान्य माहिती.',
  ],
  'Supply stopped, burst pipeline or unsafe water.': [
    'आपूर्ति बंद, पाइपलाइन फटी या असुरक्षित पानी।',
    'पाणीपुरवठा बंद, पाइपलाइन फुटली किंवा असुरक्षित पाणी.',
  ],
  'Tanker registration numbers': ['टैंकर पंजीकरण नंबर', 'टँकर नोंदणी क्रमांक'],
  'The OTP is incorrect.': ['OTP गलत है।', 'OTP चुकीचा आहे.'],
  'Total': ['कुल', 'एकूण'],
  'Transport or trade licence number': [
    'परिवहन या व्यापार लाइसेंस नंबर',
    'वाहतूक किंवा व्यापार परवाना क्रमांक',
  ],
  'Type of problem': ['समस्या का प्रकार', 'समस्येचा प्रकार'],
  'Unavailable': ['उपलब्ध नहीं', 'उपलब्ध नाही'],
  'Unknown error': ['अज्ञात त्रुटि', 'अज्ञात त्रुटी'],
  'Verify OTP': ['OTP सत्यापित करें', 'OTP पडताळा'],
  'Video link (https://…)': [
    'वीडियो लिंक (https://…)',
    'व्हिडिओ लिंक (https://…)',
  ],
  'Voice & place': ['आवाज़ और जगह', 'आवाज आणि ठिकाण'],
  'Ward': ['वार्ड', 'प्रभाग'],
  'Water came': ['पानी आया', 'पाणी आले'],
  'Water source and quality certificate number': [
    'जल स्रोत और गुणवत्ता प्रमाणपत्र नंबर',
    'जलस्रोत आणि गुणवत्ता प्रमाणपत्र क्रमांक',
  ],
  'Write at least 10 characters.': [
    'कम से कम 10 अक्षर लिखें।',
    'किमान 10 अक्षरे लिहा.',
  ],
  'Your name or operator name': [
    'आपका नाम या संचालक का नाम',
    'तुमचे नाव किंवा चालकाचे नाव',
  ],
  'No water supply': ['पानी नहीं आ रहा', 'पाणीपुरवठा नाही'],
  'Irregular supply timing': ['पानी का समय अनियमित', 'पाण्याची वेळ अनियमित'],
  'Low pressure': ['कम दबाव', 'कमी दाब'],
  'Water quality': ['पानी की गुणवत्ता', 'पाण्याची गुणवत्ता'],
  'Leakage or pipe burst': ['रिसाव या पाइप फटना', 'गळती किंवा पाइप फुटणे'],
  'Road dug up for pipeline': [
    'पाइपलाइन के लिए सड़क खुदी',
    'पाइपलाइनसाठी रस्ता खोदला',
  ],
  'Tap connection problem': ['नल कनेक्शन की समस्या', 'नळ जोडणीची समस्या'],
  'Tanker delay': ['टैंकर में देरी', 'टँकरला उशीर'],
  'Billing': ['बिल', 'बिल'],
  'Other': ['अन्य', 'इतर'],
  'Submitted': ['जमा', 'सादर'],
  'In progress': ['कार्रवाई जारी', 'कार्यवाही सुरू'],
  'Resolved': ['हल हो गई', 'सोडवली'],
  'Rejected': ['अस्वीकृत', 'नाकारली'],
  'Closed': ['बंद', 'बंद'],
  'Photo': ['फ़ोटो', 'फोटो'],
  'Voice recording': ['आवाज़ रिकॉर्डिंग', 'आवाज रेकॉर्डिंग'],
  'About Jal Sanchar': ['जल संचार के बारे में', 'जल संचार विषयी'],
  'Administrator': ['प्रशासक', 'प्रशासक'],
  'All Maharashtra': ['पूरा महाराष्ट्र', 'संपूर्ण महाराष्ट्र'],
  'Allow GPS access to detect your current coordinates. You can still select your area manually below.':
      [
        'अपनी वर्तमान स्थिति जानने के लिए GPS की अनुमति दें। आप नीचे अपना क्षेत्र खुद भी चुन सकते हैं।',
        'तुमचे सध्याचे स्थान ओळखण्यासाठी GPS ला परवानगी द्या. तुम्ही खाली तुमचा परिसर स्वतःही निवडू शकता.',
      ],
  'Allow microphone access to record your complaint.': [
    'अपनी शिकायत रिकॉर्ड करने के लिए माइक्रोफ़ोन की अनुमति दें।',
    'तुमची तक्रार रेकॉर्ड करण्यासाठी मायक्रोफोनला परवानगी द्या.',
  ],
  'An earlier version saved your name and address. You can delete it now.': [
    'ऐप के पुराने संस्करण ने आपका नाम और पता सहेजा था। आप इसे अभी हटा सकते हैं।',
    'ॲपच्या जुन्या आवृत्तीने तुमचे नाव आणि पत्ता जतन केला होता. तुम्ही तो आता हटवू शकता.',
  ],
  'Application submitted. You will be notified after verification.': [
    'आवेदन जमा हो गया। सत्यापन के बाद आपको सूचना मिलेगी।',
    'अर्ज सादर झाला. पडताळणीनंतर तुम्हाला सूचना मिळेल.',
  ],
  'Back': ['वापस', 'मागे'],
  'Calendar': ['कैलेंडर', 'दिनदर्शिका'],
  'Call': ['कॉल करें', 'कॉल करा'],
  'Cancel': ['रद्द करें', 'रद्द करा'],
  'Change': ['बदलें', 'बदला'],
  'Choose a star rating and tell us the main reason.': [
    'स्टार रेटिंग चुनें और मुख्य कारण बताएं।',
    'स्टार रेटिंग निवडा आणि मुख्य कारण सांगा.',
  ],
  'Choose the problem': ['समस्या चुनें', 'समस्या निवडा'],
  'Choose your district to see approved sellers.': [
    'स्वीकृत विक्रेता देखने के लिए अपना ज़िला चुनें।',
    'मान्यताप्राप्त विक्रेते पाहण्यासाठी तुमचा जिल्हा निवडा.',
  ],
  'Choose your district.': ['अपना ज़िला चुनें।', 'तुमचा जिल्हा निवडा.'],
  'Choose your location to view water supply information and services.': [
    'जल आपूर्ति की जानकारी और सेवाएँ देखने के लिए अपना स्थान चुनें।',
    'पाणीपुरवठ्याची माहिती आणि सेवा पाहण्यासाठी तुमचे ठिकाण निवडा.',
  ],
  'Citizen': ['नागरिक', 'नागरिक'],
  'City / Municipal Ward': ['शहर / नगर वार्ड', 'शहर / महानगरपालिका प्रभाग'],
  'City / Town': ['शहर / कस्बा', 'शहर / गाव'],
  'Close': ['बंद करें', 'बंद करा'],
  'Complaint registered': ['शिकायत दर्ज हो गई', 'तक्रार नोंदवली गेली'],
  'Contact Us': ['संपर्क करें', 'संपर्क साधा'],
  'Contact mobile number': ['संपर्क मोबाइल नंबर', 'संपर्क मोबाइल क्रमांक'],
  'Could not load the schedule': [
    'समय-सारणी लोड नहीं हो सकी',
    'वेळापत्रक लोड होऊ शकले नाही',
  ],
  'Could not open the camera or gallery.': [
    'कैमरा या गैलरी नहीं खुल सकी।',
    'कॅमेरा किंवा गॅलरी उघडता आली नाही.',
  ],
  'Could not open this attachment.': [
    'यह फ़ाइल नहीं खुल सकी।',
    'ही फाइल उघडता आली नाही.',
  ],
  'Could not save your Urban area. Please try again.': [
    'आपका शहरी क्षेत्र सहेजा नहीं जा सका। कृपया फिर से प्रयास करें।',
    'तुमचा शहरी परिसर जतन होऊ शकला नाही. कृपया पुन्हा प्रयत्न करा.',
  ],
  'Could not save your area. Please try again.': [
    'आपका क्षेत्र सहेजा नहीं जा सका। कृपया फिर से प्रयास करें।',
    'तुमचा परिसर जतन होऊ शकला नाही. कृपया पुन्हा प्रयत्न करा.',
  ],
  'Could not send feedback.': [
    'प्रतिक्रिया नहीं भेजी जा सकी।',
    'अभिप्राय पाठवता आला नाही.',
  ],
  'Could not submit. Check the details and try again.': [
    'जमा नहीं हो सका। विवरण जाँचकर फिर से प्रयास करें।',
    'सादर करता आले नाही. तपशील तपासून पुन्हा प्रयत्न करा.',
  ],
  'Current notices': ['वर्तमान सूचनाएँ', 'सध्याच्या सूचना'],
  'Dam Details': ['बाँध का विवरण', 'धरणाचा तपशील'],
  'Dam not found': ['बाँध नहीं मिला', 'धरण सापडले नाही'],
  'Dam release': ['बाँध से पानी छोड़ना', 'धरणातून विसर्ग'],
  'Data source': ['डेटा स्रोत', 'माहितीचा स्रोत'],
  'Data source verification pending': [
    'डेटा स्रोत का सत्यापन बाकी है',
    'माहिती स्रोताची पडताळणी बाकी आहे',
  ],
  'Delete any saved profile now': [
    'सहेजी गई प्रोफ़ाइल अभी हटाएँ',
    'जतन केलेली प्रोफाइल आता हटवा',
  ],
  'Delete my old saved profile': [
    'मेरी पुरानी सहेजी गई प्रोफ़ाइल हटाएँ',
    'माझी जुनी जतन केलेली प्रोफाइल हटवा',
  ],
  'Delete profile': ['प्रोफ़ाइल हटाएँ', 'प्रोफाइल हटवा'],
  'Delete your profile?': ['अपनी प्रोफ़ाइल हटाएँ?', 'तुमची प्रोफाइल हटवायची?'],
  'Details (optional)': ['विवरण (वैकल्पिक)', 'तपशील (ऐच्छिक)'],
  'Did water come on this day?': [
    'क्या इस दिन पानी आया?',
    'या दिवशी पाणी आले का?',
  ],
  'Discharge details': ['जल निकासी का विवरण', 'विसर्गाचा तपशील'],
  'District': ['ज़िला', 'जिल्हा'],
  'Districts, talukas, villages, Gram Panchayats, cities and wards come from the Government of India\'s Local Government Directory (LGD).':
      [
        'ज़िले, तालुका, गाँव, ग्राम पंचायत, शहर और वार्ड भारत सरकार की स्थानीय सरकार निर्देशिका (LGD) से लिए गए हैं।',
        'जिल्हे, तालुके, गावे, ग्रामपंचायती, शहरे आणि प्रभाग भारत सरकारच्या स्थानिक शासन निर्देशिकेतून (LGD) घेतले आहेत.',
      ],
  'Filter announcements': ['घोषणाएँ छाँटें', 'घोषणा निवडा'],
  'Find dams near you': ['अपने पास के बाँध खोजें', 'जवळची धरणे शोधा'],
  'From your own marks over the last 60 days': [
    'पिछले 60 दिनों के आपके अपने निशानों से',
    'मागील 60 दिवसांतील तुमच्या स्वतःच्या नोंदींवरून',
  ],
  'GPS location detected': ['GPS स्थान मिल गया', 'GPS स्थान सापडले'],
  'Gram Panchayat': ['ग्राम पंचायत', 'ग्रामपंचायत'],
  'How to read the colours': ['रंगों का मतलब', 'रंगांचा अर्थ'],
  'How would you rate Jal Sanchar?': [
    'आप जल संचार को कितनी रेटिंग देंगे?',
    'तुम्ही जल संचारला किती रेटिंग द्याल?',
  ],
  'IMPORTANT': ['महत्वपूर्ण', 'महत्त्वाचे'],
  'Important': ['महत्वपूर्ण', 'महत्त्वाचे'],
  'Important Notices': ['महत्वपूर्ण सूचनाएँ', 'महत्त्वाच्या सूचना'],
  'JAL SANCHAR': ['जल संचार', 'जल संचार'],
  'Jal Sanchar': ['जल संचार', 'जल संचार'],
  'Jal Sanchar Maharashtra': ['जल संचार महाराष्ट्र', 'जल संचार महाराष्ट्र'],
  'Jal Sanchar does not ask for your name or other personal details. Your mobile number is used only to sign you in, and your area is saved only on this phone.':
      [
        'जल संचार आपका नाम या अन्य निजी जानकारी नहीं माँगता। आपका मोबाइल नंबर केवल साइन इन के लिए उपयोग होता है, और आपका क्षेत्र केवल इसी फ़ोन पर सहेजा जाता है।',
        'जल संचार तुमचे नाव किंवा इतर वैयक्तिक माहिती मागत नाही. तुमचा मोबाइल क्रमांक फक्त साइन इनसाठी वापरला जातो, आणि तुमचा परिसर फक्त या फोनवर जतन होतो.',
      ],
  'Lane, locality or nearby place': [
    'गली, मोहल्ला या पास की जगह',
    'गल्ली, वस्ती किंवा जवळचे ठिकाण',
  ],
  'Last year': ['पिछला साल', 'मागील वर्ष'],
  'Last year\'s figure was not published with this reading.': [
    'इस रीडिंग के साथ पिछले साल का आँकड़ा प्रकाशित नहीं हुआ।',
    'या नोंदीसोबत मागील वर्षाचा आकडा प्रसिद्ध झाला नाही.',
  ],
  'Latest measurement': ['नवीनतम माप', 'ताजी मोजणी'],
  'Latest updates': ['नवीनतम अपडेट', 'ताज्या घडामोडी'],
  'Loading water timing...': [
    'पानी का समय लोड हो रहा है...',
    'पाण्याची वेळ लोड होत आहे...',
  ],
  'Location Details': ['स्थान का विवरण', 'ठिकाणाचा तपशील'],
  'MAHARASHTRA': ['महाराष्ट्र', 'महाराष्ट्र'],
  'Main reason for your rating': [
    'आपकी रेटिंग का मुख्य कारण',
    'तुमच्या रेटिंगचे मुख्य कारण',
  ],
  'Measurement data currently unavailable': [
    'माप का डेटा अभी उपलब्ध नहीं है',
    'मोजणीची माहिती सध्या उपलब्ध नाही',
  ],
  'Measurement source': ['माप का स्रोत', 'मोजणीचा स्रोत'],
  'Menu': ['मेनू', 'मेनू'],
  'Mobile number': ['मोबाइल नंबर', 'मोबाइल क्रमांक'],
  'Municipal Corporation / Council / Nagar Panchayat': [
    'नगर निगम / नगर परिषद / नगर पंचायत',
    'महानगरपालिका / नगरपरिषद / नगरपंचायत',
  ],
  'My Account': ['मेरा खाता', 'माझे खाते'],
  'My Area': ['मेरा क्षेत्र', 'माझा परिसर'],
  'My Complaints': ['मेरी शिकायतें', 'माझ्या तक्रारी'],
  'My account': ['मेरा खाता', 'माझे खाते'],
  'My data': ['मेरा डेटा', 'माझी माहिती'],
  'Nearby Dams': ['पास के बाँध', 'जवळची धरणे'],
  'Next month': ['अगला महीना', 'पुढील महिना'],
  'Next: Photo & Voice': ['आगे: फ़ोटो और आवाज़', 'पुढे: फोटो आणि आवाज'],
  'No app on this phone can open that.': [
    'इस फ़ोन पर कोई ऐप इसे नहीं खोल सकता।',
    'या फोनवरील कोणतेही ॲप हे उघडू शकत नाही.',
  ],
  'No approved videos yet.\nTap Share to send one.': [
    'अभी कोई स्वीकृत वीडियो नहीं है।\nवीडियो भेजने के लिए शेयर दबाएँ।',
    'अद्याप मान्य व्हिडिओ नाहीत.\nव्हिडिओ पाठवण्यासाठी शेअर दाबा.',
  ],
  'No dam record was found for this ID.': [
    'इस ID का कोई बाँध रिकॉर्ड नहीं मिला।',
    'या ID साठी धरणाची नोंद सापडली नाही.',
  ],
  'No dams with valid coordinates are available yet.': [
    'सही निर्देशांक वाले बाँध अभी उपलब्ध नहीं हैं।',
    'योग्य निर्देशांक असलेली धरणे अद्याप उपलब्ध नाहीत.',
  ],
  'No notifications yet. Updates on your requests, complaints and applications will appear here.':
      [
        'अभी कोई सूचना नहीं। आपके अनुरोधों, शिकायतों और आवेदनों की जानकारी यहाँ दिखेगी।',
        'अद्याप सूचना नाहीत. तुमच्या विनंत्या, तक्रारी आणि अर्जांची माहिती येथे दिसेल.',
      ],
  'No official schedule or notice for this day.': [
    'इस दिन के लिए कोई आधिकारिक समय-सारणी या सूचना नहीं।',
    'या दिवसासाठी अधिकृत वेळापत्रक किंवा सूचना नाही.',
  ],
  'No published readings available': [
    'कोई प्रकाशित रीडिंग उपलब्ध नहीं',
    'प्रसिद्ध नोंदी उपलब्ध नाहीत',
  ],
  'No regular water supply, a damaged pipeline, dirty water or any other drinking water problem? Register it here and your local water office will respond.':
      [
        'नियमित पानी नहीं आता, पाइपलाइन टूटी है, गंदा पानी है या पीने के पानी की कोई और समस्या है? यहाँ दर्ज करें, आपका स्थानीय जल कार्यालय जवाब देगा।',
        'नियमित पाणी येत नाही, पाइपलाइन फुटली आहे, गढूळ पाणी आहे किंवा पिण्याच्या पाण्याची इतर समस्या आहे? येथे नोंदवा, तुमचे स्थानिक पाणी कार्यालय उत्तर देईल.',
      ],
  'No water (your mark)': [
    'पानी नहीं आया (आपका निशान)',
    'पाणी आले नाही (तुमची नोंद)',
  ],
  'Not enough published storage records to draw a historical graph. At least two dated readings with storage percentages are required.':
      [
        'ग्राफ़ बनाने के लिए पर्याप्त प्रकाशित भंडारण रिकॉर्ड नहीं हैं। भंडारण प्रतिशत वाली कम से कम दो तारीख वाली रीडिंग चाहिए।',
        'आलेख काढण्यासाठी पुरेशा प्रसिद्ध साठा नोंदी नाहीत. साठ्याच्या टक्केवारीसह किमान दोन दिनांकित नोंदी लागतात.',
      ],
  'Notice categories': ['सूचना के प्रकार', 'सूचनांचे प्रकार'],
  'Notifications': ['सूचनाएँ', 'सूचना'],
  'OK': ['ठीक है', 'ठीक आहे'],
  'OTP': ['OTP', 'OTP'],
  'Office': ['कार्यालय', 'कार्यालय'],
  'Official': ['अधिकारी', 'अधिकारी'],
  'Official notice': ['आधिकारिक सूचना', 'अधिकृत सूचना'],
  'Official website': ['आधिकारिक वेबसाइट', 'अधिकृत संकेतस्थळ'],
  'Once your local administration approves you, citizens in your district will see your name and contact number and can call you directly.':
      [
        'स्थानीय प्रशासन की मंज़ूरी के बाद आपके ज़िले के नागरिक आपका नाम और संपर्क नंबर देख सकेंगे और आपको सीधे कॉल कर सकेंगे।',
        'स्थानिक प्रशासनाने मान्यता दिल्यावर तुमच्या जिल्ह्यातील नागरिकांना तुमचे नाव आणि संपर्क क्रमांक दिसेल आणि ते तुम्हाला थेट कॉल करू शकतील.',
      ],
  'Open App Settings': ['ऐप सेटिंग खोलें', 'ॲप सेटिंग्ज उघडा'],
  'Play': ['चलाएँ', 'चालू करा'],
  'Previous month': ['पिछला महीना', 'मागील महिना'],
  'Privacy': ['गोपनीयता', 'गोपनीयता'],
  'Privacy and my data': ['गोपनीयता और मेरा डेटा', 'गोपनीयता आणि माझी माहिती'],
  'Privacy policy': ['गोपनीयता नीति', 'गोपनीयता धोरण'],
  'Private operator registration': [
    'निजी टैंकर संचालक पंजीकरण',
    'खाजगी टँकर चालक नोंदणी',
  ],
  'Profile deleted.': ['प्रोफ़ाइल हटा दी गई।', 'प्रोफाइल हटवली.'],
  'Project video': ['परियोजना वीडियो', 'प्रकल्प व्हिडिओ'],
  'Public User': ['आम उपयोगकर्ता', 'सामान्य वापरकर्ता'],
  'Published measurement data could not be loaded. Please try again.': [
    'प्रकाशित माप का डेटा लोड नहीं हो सका। कृपया फिर से प्रयास करें।',
    'प्रसिद्ध मोजणीची माहिती लोड होऊ शकली नाही. कृपया पुन्हा प्रयत्न करा.',
  ],
  'Rainfall and evaporation': ['वर्षा और वाष्पीकरण', 'पाऊस आणि बाष्पीभवन'],
  'Rate the app': ['ऐप को रेटिंग दें', 'ॲपला रेटिंग द्या'],
  'Record your complaint before going to the next step.': [
    'अगले चरण पर जाने से पहले अपनी शिकायत रिकॉर्ड करें।',
    'पुढच्या टप्प्यावर जाण्यापूर्वी तुमची तक्रार रेकॉर्ड करा.',
  ],
  'Recorded by': ['दर्ज करने वाले', 'नोंद करणारे'],
  'Refresh dam directory': ['बाँध सूची ताज़ा करें', 'धरण यादी रिफ्रेश करा'],
  'Refresh measurements': ['माप ताज़ा करें', 'मोजणी रिफ्रेश करा'],
  'Register a complaint': ['शिकायत दर्ज करें', 'तक्रार नोंदवा'],
  'Remove': ['हटाएँ', 'काढा'],
  'Request a copy of my data': [
    'मेरे डेटा की प्रति माँगें',
    'माझ्या माहितीची प्रत मागा',
  ],
  'Request a correction': ['सुधार का अनुरोध करें', 'दुरुस्तीची विनंती करा'],
  'Request deletion of my data': [
    'मेरा डेटा हटाने का अनुरोध करें',
    'माझी माहिती हटवण्याची विनंती करा',
  ],
  'Request sent to the Jal Sanchar administrator.': [
    'अनुरोध जल संचार प्रशासक को भेज दिया गया।',
    'विनंती जल संचार प्रशासकाकडे पाठवली.',
  ],
  'Resend OTP': ['OTP फिर से भेजें', 'OTP पुन्हा पाठवा'],
  'Retry': ['फिर से प्रयास करें', 'पुन्हा प्रयत्न करा'],
  'Rural': ['ग्रामीण', 'ग्रामीण'],
  'SMS': ['SMS', 'SMS'],
  'Search by name, taluka, village or ward': [
    'नाम, तालुका, गाँव या वार्ड से खोजें',
    'नाव, तालुका, गाव किंवा प्रभागाने शोधा',
  ],
  'Search dam, district or river': [
    'बाँध, ज़िला या नदी खोजें',
    'धरण, जिल्हा किंवा नदी शोधा',
  ],
  'See what is stored and request a copy or deletion': [
    'देखें क्या सहेजा गया है और प्रति या हटाने का अनुरोध करें',
    'काय जतन आहे ते पहा आणि प्रत किंवा हटवण्याची विनंती करा',
  ],
  'Select Area Type': ['क्षेत्र का प्रकार चुनें', 'परिसराचा प्रकार निवडा'],
  'Select Your Area': ['अपना क्षेत्र चुनें', 'तुमचा परिसर निवडा'],
  'Sell water? Register as a tanker operator': [
    'पानी बेचते हैं? टैंकर संचालक के रूप में पंजीकरण करें',
    'पाणी विकता? टँकर चालक म्हणून नोंदणी करा',
  ],
  'Send feedback': ['प्रतिक्रिया भेजें', 'अभिप्राय पाठवा'],
  'Send request': ['अनुरोध भेजें', 'विनंती पाठवा'],
  'Share': ['शेयर करें', 'शेअर करा'],
  'Share a link to a video of a rural water supply project (for example on YouTube or Google Drive).':
      [
        'ग्रामीण जल आपूर्ति परियोजना के वीडियो का लिंक भेजें (जैसे YouTube या Google Drive पर)।',
        'ग्रामीण पाणीपुरवठा प्रकल्पाच्या व्हिडिओची लिंक पाठवा (उदा. YouTube किंवा Google Drive वर).',
      ],
  'Share and Feedback': ['शेयर और प्रतिक्रिया', 'शेअर आणि अभिप्राय'],
  'Sign in to see your notifications.': [
    'अपनी सूचनाएँ देखने के लिए साइन इन करें।',
    'तुमच्या सूचना पाहण्यासाठी साइन इन करा.',
  ],
  'Sign in with your mobile number': [
    'अपने मोबाइल नंबर से साइन इन करें',
    'तुमच्या मोबाइल क्रमांकाने साइन इन करा',
  ],
  'Sign out': ['साइन आउट', 'साइन आउट'],
  'Signed in with mobile OTP': [
    'मोबाइल OTP से साइन इन',
    'मोबाइल OTP ने साइन इन',
  ],
  'Some official information could not be loaded. Pull down or open the calendar again.':
      [
        'कुछ आधिकारिक जानकारी लोड नहीं हो सकी। नीचे खींचें या कैलेंडर फिर से खोलें।',
        'काही अधिकृत माहिती लोड होऊ शकली नाही. खाली ओढा किंवा दिनदर्शिका पुन्हा उघडा.',
      ],
  'Storage graph': ['भंडारण ग्राफ़', 'साठा आलेख'],
  'Storage percentage from published measurements': [
    'प्रकाशित माप से भंडारण प्रतिशत',
    'प्रसिद्ध मोजणीवरून साठ्याची टक्केवारी',
  ],
  'Submit complaint': ['शिकायत जमा करें', 'तक्रार सादर करा'],
  'Submit for verification': [
    'सत्यापन के लिए जमा करें',
    'पडताळणीसाठी सादर करा',
  ],
  'Submit video': ['वीडियो जमा करें', 'व्हिडिओ सादर करा'],
  'Supply scheduled': ['आपूर्ति निर्धारित', 'पाणीपुरवठा नियोजित'],
  'Taluka': ['तालुका', 'तालुका'],
  'Tanker Support': ['टैंकर सहायता', 'टँकर सहाय्य'],
  'Thank you for your feedback.': [
    'आपकी प्रतिक्रिया के लिए धन्यवाद।',
    'तुमच्या अभिप्रायाबद्दल धन्यवाद.',
  ],
  'The Jal Sanchar privacy policy has not been published in this version of the app yet. Please check again after the next update.':
      [
        'जल संचार की गोपनीयता नीति अभी इस संस्करण में प्रकाशित नहीं हुई है। कृपया अगले अपडेट के बाद देखें।',
        'जल संचारचे गोपनीयता धोरण या आवृत्तीत अद्याप प्रसिद्ध झालेले नाही. कृपया पुढील अपडेटनंतर पहा.',
      ],
  'These tanker operators are approved by your local administration. Contact them directly to arrange water and agree the price and time.':
      [
        'ये टैंकर संचालक आपके स्थानीय प्रशासन द्वारा स्वीकृत हैं। पानी के लिए इनसे सीधे संपर्क करें और कीमत व समय तय करें।',
        'हे टँकर चालक तुमच्या स्थानिक प्रशासनाने मान्य केलेले आहेत. पाण्यासाठी त्यांच्याशी थेट संपर्क साधा आणि किंमत व वेळ ठरवा.',
      ],
  'This file could not be played.': [
    'यह फ़ाइल नहीं चल सकी।',
    'ही फाइल चालू होऊ शकली नाही.',
  ],
  'This year': ['इस साल', 'या वर्षी'],
  'This year and last year': [
    'इस साल और पिछले साल',
    'या वर्षी आणि मागील वर्षी',
  ],
  'Track': ['स्थिति देखें', 'स्थिती पहा'],
  'Try again': ['फिर से प्रयास करें', 'पुन्हा प्रयत्न करा'],
  'Unable to load dam details': [
    'बाँध का विवरण लोड नहीं हो सका',
    'धरणाचा तपशील लोड होऊ शकला नाही',
  ],
  'Unable to load dam directory': [
    'बाँध सूची लोड नहीं हो सकी',
    'धरण यादी लोड होऊ शकली नाही',
  ],
  'Unable to load measurements': [
    'माप लोड नहीं हो सके',
    'मोजणी लोड होऊ शकली नाही',
  ],
  'Unable to load notifications.': [
    'सूचनाएँ लोड नहीं हो सकीं।',
    'सूचना लोड होऊ शकल्या नाहीत.',
  ],
  'Unable to load tanker sellers. Check your connection.': [
    'टैंकर विक्रेता लोड नहीं हो सके। अपना इंटरनेट जाँचें।',
    'टँकर विक्रेते लोड होऊ शकले नाहीत. तुमचे इंटरनेट तपासा.',
  ],
  'Unable to load your complaints.': [
    'आपकी शिकायतें लोड नहीं हो सकीं।',
    'तुमच्या तक्रारी लोड होऊ शकल्या नाहीत.',
  ],
  'Unable to load. Check your connection.': [
    'लोड नहीं हो सका। अपना इंटरनेट जाँचें।',
    'लोड होऊ शकले नाही. तुमचे इंटरनेट तपासा.',
  ],
  'Update': ['अपडेट', 'अपडेट'],
  'Updates, planned interruptions and important water-related information.': [
    'अपडेट, नियोजित रुकावटें और पानी से जुड़ी महत्वपूर्ण जानकारी।',
    'अपडेट्स, नियोजित खंड आणि पाण्याशी संबंधित महत्त्वाची माहिती.',
  ],
  'Urban': ['शहरी', 'शहरी'],
  'Urgent': ['अति आवश्यक', 'तातडीचे'],
  'Use your current location': [
    'अपना वर्तमान स्थान उपयोग करें',
    'तुमचे सध्याचे स्थान वापरा',
  ],
  'Used for water timing, notices and complaints': [
    'पानी के समय, सूचनाओं और शिकायतों के लिए',
    'पाण्याची वेळ, सूचना आणि तक्रारींसाठी',
  ],
  'Verification status': ['सत्यापन की स्थिति', 'पडताळणीची स्थिती'],
  'Verified and officially published': [
    'सत्यापित और आधिकारिक रूप से प्रकाशित',
    'पडताळलेले आणि अधिकृतपणे प्रसिद्ध',
  ],
  'Verified at': ['सत्यापन का समय', 'पडताळणीची वेळ'],
  'Version 1.0.0': ['संस्करण 1.0.0', 'आवृत्ती 1.0.0'],
  'Videos could not be loaded.': [
    'वीडियो लोड नहीं हो सके।',
    'व्हिडिओ लोड होऊ शकले नाहीत.',
  ],
  'Village': ['गाँव', 'गाव'],
  'Village / Gram Panchayat': ['गाँव / ग्राम पंचायत', 'गाव / ग्रामपंचायत'],
  'Voice note (optional)': ['आवाज़ संदेश (वैकल्पिक)', 'आवाज संदेश (ऐच्छिक)'],
  'Ward (optional)': ['वार्ड (वैकल्पिक)', 'प्रभाग (ऐच्छिक)'],
  'Water Announcements': ['पानी की घोषणाएँ', 'पाण्याच्या घोषणा'],
  'Water Information and Services\nfor Maharashtra': [
    'महाराष्ट्र के लिए\nजल जानकारी और सेवाएँ',
    'महाराष्ट्रासाठी\nपाण्याची माहिती आणि सेवा',
  ],
  'Water Supply Announcements': ['जल आपूर्ति घोषणाएँ', 'पाणीपुरवठा घोषणा'],
  'Water came (your mark)': ['पानी आया (आपका निशान)', 'पाणी आले (तुमची नोंद)'],
  'Water comes every': ['पानी आता है हर', 'पाणी येते दर'],
  'Water inflow and discharge': [
    'पानी की आवक और निकासी',
    'पाण्याची आवक आणि विसर्ग',
  ],
  'Water storage': ['जल भंडारण', 'पाणीसाठा'],
  'Welcome to Jal Sanchar': [
    'जल संचार में आपका स्वागत है',
    'जल संचारमध्ये तुमचे स्वागत आहे',
  ],
  'WhatsApp': ['WhatsApp', 'WhatsApp'],
  'You already have a request in progress. Please wait for it to be completed.':
      [
        'आपका एक अनुरोध पहले से चल रहा है। कृपया उसके पूरा होने तक प्रतीक्षा करें।',
        'तुमची एक विनंती आधीच प्रक्रियेत आहे. कृपया ती पूर्ण होईपर्यंत थांबा.',
      ],
  'You are not signed in, so Jal Sanchar holds no account data for you. Your selected area is stored only on this phone.':
      [
        'आप साइन इन नहीं हैं, इसलिए जल संचार के पास आपका कोई खाता डेटा नहीं है। आपका चुना हुआ क्षेत्र केवल इसी फ़ोन पर है।',
        'तुम्ही साइन इन केलेले नाही, त्यामुळे जल संचारकडे तुमची खात्याची माहिती नाही. तुमचा निवडलेला परिसर फक्त या फोनवर आहे.',
      ],
  'You have not registered any complaints.': [
    'आपने कोई शिकायत दर्ज नहीं की है।',
    'तुम्ही कोणतीही तक्रार नोंदवलेली नाही.',
  ],
  'You will get a notification when officials respond.': [
    'अधिकारियों के जवाब देने पर आपको सूचना मिलेगी।',
    'अधिकाऱ्यांनी उत्तर दिल्यावर तुम्हाला सूचना मिळेल.',
  ],
  'Your Urban area has been saved successfully.': [
    'आपका शहरी क्षेत्र सहेज लिया गया।',
    'तुमचा शहरी परिसर जतन झाला.',
  ],
  'Your area has been saved successfully.': [
    'आपका क्षेत्र सहेज लिया गया।',
    'तुमचा परिसर जतन झाला.',
  ],
  'Your marks stay on this phone only.': [
    'आपके निशान केवल इसी फ़ोन पर रहते हैं।',
    'तुमच्या नोंदी फक्त या फोनवर राहतात.',
  ],
  'Your old saved profile was deleted.': [
    'आपकी पुरानी सहेजी गई प्रोफ़ाइल हटा दी गई।',
    'तुमची जुनी जतन केलेली प्रोफाइल हटवली.',
  ],
  'Your reference number is': [
    'आपकी संदर्भ संख्या है',
    'तुमचा संदर्भ क्रमांक आहे',
  ],
  'Your saved name and address are deleted now. Complaints and other records you submitted are kept for official records; ask for their deletion with a deletion request.':
      [
        'आपका सहेजा गया नाम और पता अब हटा दिया गया है। आपकी शिकायतें और अन्य रिकॉर्ड आधिकारिक रिकॉर्ड के लिए रखे जाते हैं; उन्हें हटाने के लिए हटाने का अनुरोध भेजें।',
        'तुमचे जतन केलेले नाव आणि पत्ता आता हटवले आहेत. तुम्ही सादर केलेल्या तक्रारी व इतर नोंदी अधिकृत नोंदींसाठी ठेवल्या जातात; त्या हटवण्यासाठी हटवण्याची विनंती पाठवा.',
      ],
  'No supply scheduled today': [
    'आज जल आपूर्ति निर्धारित नहीं है',
    'आज पाणीपुरवठा नियोजित नाही',
  ],
  'Next supply': ['अगली आपूर्ति', 'पुढील पुरवठा'],
  'Start time': ['शुरू होने का समय', 'सुरू होण्याची वेळ'],
  'End time (optional)': [
    'बंद होने का समय (वैकल्पिक)',
    'बंद होण्याची वेळ (ऐच्छिक)',
  ],
  'Write the timing in words': ['समय शब्दों में लिखें', 'वेळ शब्दांत लिहा'],
  'Choose the time from a clock': ['घड़ी से समय चुनें', 'घड्याळातून वेळ निवडा'],
  'Remove timing': ['समय हटाएँ', 'वेळ काढा'],
  'How often': ['कितनी बार', 'किती वेळा'],
  'Other (write in words)': ['अन्य (शब्दों में लिखें)', 'इतर (शब्दांत लिहा)'],
  'With a start date, a start time and how often, the app shows citizens the day and time of the next supply.':
      [
        'शुरू की तारीख, समय और कितनी बार भरने पर ऐप नागरिकों को अगली आपूर्ति का दिन और समय दिखाता है।',
        'सुरू होण्याची तारीख, वेळ आणि किती वेळा हे भरल्यास ॲप नागरिकांना पुढील पुरवठ्याचा दिवस आणि वेळ दाखवते.',
      ],
  'Days you marked water this month': ['इस महीने पानी आने के दर्ज दिन', 'या महिन्यात पाणी आल्याची नोंद (दिवस)'],
  'Fill in the details below correctly.': ['नीचे जानकारी सही भरें।', 'खालील माहिती बरोबर भरा.'],
  'Water information for your village and city': ['आपके गाँव और शहर के लिए पानी की जानकारी', 'तुमच्या गावासाठी आणि शहरासाठी पाण्याची माहिती'],
  'Designed and developed by': ['डिज़ाइन और विकास', 'रचना आणि निर्मिती'],
  'Water timing, notices and complaints': ['पानी का समय, सूचनाएँ और शिकायत', 'पाण्याची वेळ, सूचना आणि तक्रार'],
  'Log in to add information': ['जानकारी भरने के लिए लॉगिन करें', 'माहिती भरण्यासाठी लॉगिन करा'],
  'Jal Sanchar is a water information and public service platform designed to connect citizens with water-related information and services across Maharashtra.': ['जल संचार महाराष्ट्र के नागरिकों को पानी से जुड़ी जानकारी और सेवाओं से जोड़ने वाला ऐप है।', 'जल संचार हे महाराष्ट्रातील नागरिकांना पाण्याची माहिती आणि सेवांशी जोडणारे ॲप आहे.'],
  'Jal Sanchar support contact details will be added here.': ['जल संचार सहायता के संपर्क विवरण यहाँ जोड़े जाएँगे।', 'जल संचारचा मदत संपर्क येथे दिला जाईल.'],
  'Appearance': ['रूप', 'स्वरूप'],
  'White': ['सफ़ेद', 'पांढरा'],
  'Black': ['काला', 'काळा'],
  'Light background': ['हल्की पृष्ठभूमि', 'फिकट पार्श्वभूमी'],
  'Dark background, easier at night': [
    'गहरी पृष्ठभूमि, रात में आसान',
    'गडद पार्श्वभूमी, रात्री सोयीची',
  ],
  'जल संचार · Maharashtra': ['जल संचार · महाराष्ट्र', 'जल संचार · महाराष्ट्र'],
};

/// The current language's version of an English phrase.
String tx(String english) {
  final i = switch (AppSettings.language.value) {
    'hi' => 0,
    'mr' => 1,
    _ => -1,
  };
  if (i < 0) return english;
  return _phrases[english]?[i] ?? english;
}

/// For tests: every phrase with its translations.
Map<String, List<String>> get allPhrases => _phrases;
