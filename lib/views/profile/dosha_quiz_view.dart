import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:ayurcare_app/utils/app_colors.dart';
import 'package:ayurcare_app/controllers/profile_controller.dart';
import 'package:ayurcare_app/utils/responsive.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../widgets/neumorphic_container.dart';

class DoshaQuizView extends StatefulWidget {
  @override
  _DoshaQuizViewState createState() => _DoshaQuizViewState();
}

class _DoshaQuizViewState extends State<DoshaQuizView> {
  final ProfileController _profileController = Get.find<ProfileController>();
  final Color baseColor = AppColors.base;

  // Questions and Answers mapped to Doshas (0: Vata, 1: Pitta, 2: Kapha)
  final List<Map<String, dynamic>> _questions = [
    {
      "question": "How would you describe your body frame?",
      "answers": [
        {"text": "Thin, bony, or joints stick out", "score": 0}, // Vata
        {"text": "Medium build, muscular", "score": 1}, // Pitta
        {"text": "Large, solid, or rounded", "score": 2}, // Kapha
      ]
    },
    {
      "question": "What is your skin type?",
      "answers": [
        {"text": "Dry, rough, or cool to touch", "score": 0},
        {"text": "Oily, sensitive, or warm", "score": 1},
        {"text": "Smooth, moist, or thick", "score": 2},
      ]
    },
    {
      "question": "How is your sleep pattern?",
      "answers": [
        {"text": "Light, interrupted, or difficulty falling asleep", "score": 0},
        {"text": "Sound, moderate length", "score": 1},
        {"text": "Deep, long, difficulty waking up", "score": 2},
      ]
    },
    {
      "question": "How do you react to stress?",
      "answers": [
        {"text": "Anxious, fearful, or active", "score": 0},
        {"text": "Irritable, angry, or impatient", "score": 1},
        {"text": "Calm, withdrawn, or slow to react", "score": 2},
      ]
    },
    {
      "question": "How is your digestion/appetite?",
      "answers": [
        {"text": "Irregular, variable hunger", "score": 0},
        {"text": "Strong, fast metabolism, gets hangry", "score": 1},
        {"text": "Slow, steady, can skip meals easily", "score": 2},
      ]
    },
    {
      "question": "What describes your hair best?",
      "answers": [
        {"text": "Dry, frizzy, thin, or brittle", "score": 0},
        {"text": "Fine, straight, early graying or balding", "score": 1},
        {"text": "Thick, wavy, oily, or lustrous", "score": 2},
      ]
    },
    {
      "question": "How are your joints?",
      "answers": [
        {"text": "Prominent, crack/pop easily", "score": 0},
        {"text": "Flexible, medium sized", "score": 1},
        {"text": "Large, sturdy, well-padded", "score": 2},
      ]
    },
    {
      "question": "How is your body temperature usually?",
      "answers": [
        {"text": "Hands and feet are often cold", "score": 0},
        {"text": "I feel warm and sweat easily", "score": 1},
        {"text": "Cool but comfortable, rarely sweat", "score": 2},
      ]
    },
    {
      "question": "How is your memory and learning?",
      "answers": [
        {"text": "I learn quickly but forget quickly", "score": 0},
        {"text": "I have a sharp memory and focus", "score": 1},
        {"text": "It takes time to learn, but I never forget", "score": 2},
      ]
    },
    {
      "question": "How would you describe your mood?",
      "answers": [
        {"text": "Enthusiastic but worry-prone", "score": 0},
        {"text": "Ambitious but can be irritable", "score": 1},
        {"text": "Calm, loyal, but can be possessive", "score": 2},
      ]
    },
  ];

  int _currentQuestionIndex = 0;
  List<int> _scores = [0, 0, 0]; // [Vata, Pitta, Kapha]

  void _answerQuestion(int scoreIndex) {
    setState(() {
      _scores[scoreIndex]++;
      if (_currentQuestionIndex < _questions.length - 1) {
        _currentQuestionIndex++;
      } else {
        _finishQuiz();
      }
    });
  }

  void _finishQuiz() {
    int vata = _scores[0];
    int pitta = _scores[1];
    int kapha = _scores[2];
    
    String result = "Vata";
    if (pitta > vata && pitta > kapha) result = "Pitta";
    if (kapha > vata && kapha > pitta) result = "Kapha";
    // Bi-dosha checks (simple logic for now)
    if (vata == pitta && vata > kapha) result = "Vata-Pitta";
    if (pitta == kapha && pitta > vata) result = "Pitta-Kapha";
    if (vata == kapha && vata > pitta) result = "Vata-Kapha";
    if (vata == pitta && pitta == kapha) result = "Tridoshic";

    // Update Controller
    _profileController.dosha.text = result;
    
    // Show Dialog
    Get.defaultDialog(
      title: "Your Dosha is $result",
      titleStyle: Theme.of(context).textTheme.titleLarge?.copyWith(color: AppColors.primary),
      backgroundColor: baseColor,
      content: Column(
        children: [
          Icon(Icons.spa, size: 50.sp, color: AppColors.primary),
          SizedBox(height: 10.h),
          Text(
            "We have updated your profile with your dominant energy type.",
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ),
      confirm: GestureDetector(
        onTap: () {
          Get.back(); // Close Dialog
          Get.back(); // Close Quiz View
        },
        child: NeumorphicContainer(
          padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 10.h),
          borderRadius: 20.w,
          backgroundColor: AppColors.primary,
          showBorder: false,
          child: Text("Awesome", style: Theme.of(context).textTheme.labelLarge),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    var question = _questions[_currentQuestionIndex];

    double screenWidth = MediaQuery.of(context).size.width;
    double maxWidth = screenWidth > 800 ? 700 : screenWidth * 0.95;

    return Scaffold(
      backgroundColor: baseColor,
      appBar: AppBar(
        title: Text("Dosha Quiz", style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
        backgroundColor: baseColor,
        elevation: 0,
        centerTitle: true,
        iconTheme: IconThemeData(color: AppColors.primary),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: SingleChildScrollView(
            padding: EdgeInsets.all(Responsive.sidePadding()),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                NeumorphicContainer(
                  padding: EdgeInsets.all(20.w),
                  borderRadius: 20.r,
                  child: Column(
                    children: [
                      Text(
                        "Question ${_currentQuestionIndex + 1} / ${_questions
                            .length}",
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.bold),
                      ),
                      SizedBox(height: 15.h),
                      Text(
                        question['question'],
                        style: Theme.of(context).textTheme.displaySmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: AppColors.textDark),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 35.h),
                ...List.generate(question['answers'].length, (index) {
                  var answer = question['answers'][index];
                  return Padding(
                    padding: EdgeInsets.only(bottom: 20.h),
                    child: GestureDetector(
                      onTap: () => _answerQuestion(answer['score']),
                      child: NeumorphicContainer(
                        padding: EdgeInsets.symmetric(
                            vertical: 20.h, horizontal: 18.w),
                        borderRadius: 15.r,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                answer['text'],
                                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    color: AppColors.textDark,
                                    fontWeight: FontWeight.w500),
                              ),
                            ),
                            Icon(Icons.arrow_forward_ios, size: 18.sp,
                                color: AppColors.primary),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
