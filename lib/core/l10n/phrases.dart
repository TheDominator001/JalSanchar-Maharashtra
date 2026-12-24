// Hindi and Marathi for the English text on citizen screens. Screens
// call `tx('English text')`; text without a translation stays English.

import '../settings/app_settings.dart';

const Map<String, List<String>> _phrases = {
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
  'Appearance': ['रूप', 'स्वरूप'],
  'Application submitted. You will be notified after verification.': [
    'आवेदन जमा हो गया। सत्यापन के बाद आपको सूचना मिलेगी।',
    'अर्ज सादर झाला. पडताळणीनंतर तुम्हाला सूचना मिळेल.',
  ],
  'Back': ['वापस', 'मागे'],
  'Black': ['काला', 'काळा'],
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
  'Dark background, easier at night': [
    'गहरी पृष्ठभूमि, रात में आसान',
    'गडद पार्श्वभूमी, रात्री सोयीची',
  ],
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
  'Light background': ['हल्की पृष्ठभूमि', 'फिकट पार्श्वभूमी'],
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
  'White': ['सफ़ेद', 'पांढरा'],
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
