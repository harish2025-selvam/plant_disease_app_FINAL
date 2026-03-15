import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:tflite_flutter/tflite_flutter.dart';
import 'package:image/image.dart' as img;
import 'package:lottie/lottie.dart';
import 'package:percent_indicator/percent_indicator.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart';

void main() {
  runApp(const MyApp());
}

// 🔥 Background Image Processing (Outside class)
List generateInputTensor(Uint8List imageBytes) {
  img.Image? originalImage = img.decodeImage(imageBytes);
  img.Image resizedImage = img.copyResize(
    originalImage!,
    width: 224,
    height: 224,
  );

  return List.generate(
    1,
    (_) => List.generate(
      224,
      (y) => List.generate(224, (x) {
        final pixel = resizedImage.getPixel(x, y);
        return [pixel.r / 255.0, pixel.g / 255.0, pixel.b / 255.0];
      }),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  File? _image;
  Interpreter? _interpreter;
  bool isLoading = false;

  String diseaseName = "";
  String scientificName = "";
  String description = "";
  String treatment = "";
  double confidence = 0.0;

  // Severity Function
  String getSeverity(double conf) {
    if (conf < 50) return "Mild";
    if (conf < 80) return "Moderate";
    return "Severe";
  }

  // ----------- CLASS NAMES -----------
  List<String> classNames = [
    "Apple Scab",
    "Apple Black Rot",
    "Apple Cedar Rust",
    "Apple Healthy",
    "Blueberry Healthy",
    "Cherry Powdery Mildew",
    "Cherry Healthy",
    "Corn Cercospora Leaf Spot",
    "Corn Common Rust",
    "Corn Northern Leaf Blight",
    "Corn Healthy",
    "Grape Black Rot",
    "Grape Esca",
    "Grape Leaf Blight",
    "Grape Healthy",
    "Orange Haunglongbing",
    "Peach Bacterial Spot",
    "Peach Healthy",
    "Pepper Bacterial Spot",
    "Pepper Healthy",
    "Potato Early Blight",
    "Potato Late Blight",
    "Potato Healthy",
    "Raspberry Healthy",
    "Soybean Healthy",
    "Squash Powdery Mildew",
    "Strawberry Leaf Scorch",
    "Strawberry Healthy",
    "Tomato Bacterial Spot",
    "Tomato Early Blight",
    "Tomato Late Blight",
    "Tomato Leaf Mold",
    "Tomato Septoria Leaf Spot",
    "Tomato Spider Mites",
    "Tomato Target Spot",
    "Tomato Yellow Leaf Curl Virus",
    "Tomato Mosaic Virus",
    "Tomato Healthy",
  ];

  // ----------- SCIENTIFIC NAMES -----------
  Map<String, String> scientificNames = {
    "Apple Scab": "Venturia inaequalis",
    "Apple Black Rot": "Botryosphaeria obtusa",
    "Apple Cedar Rust": "Gymnosporangium juniperi-virginianae",
    "Apple Healthy": "Malus domestica",

    "Blueberry Healthy": "Vaccinium spp.",

    "Cherry Powdery Mildew": "Podosphaera clandestina",
    "Cherry Healthy": "Prunus avium",

    "Corn Cercospora Leaf Spot": "Cercospora zeae-maydis",
    "Corn Common Rust": "Puccinia sorghi",
    "Corn Northern Leaf Blight": "Exserohilum turcicum",
    "Corn Healthy": "Zea mays",

    "Grape Black Rot": "Guignardia bidwellii",
    "Grape Esca": "Phaeomoniella chlamydospora",
    "Grape Leaf Blight": "Isariopsis clavispora",
    "Grape Healthy": "Vitis vinifera",

    "Orange Haunglongbing": "Candidatus Liberibacter asiaticus",

    "Peach Bacterial Spot": "Xanthomonas campestris",
    "Peach Healthy": "Prunus persica",

    "Pepper Bacterial Spot": "Xanthomonas spp.",
    "Pepper Healthy": "Capsicum annuum",

    "Potato Early Blight": "Alternaria solani",
    "Potato Late Blight": "Phytophthora infestans",
    "Potato Healthy": "Solanum tuberosum",

    "Raspberry Healthy": "Rubus idaeus",
    "Soybean Healthy": "Glycine max",

    "Squash Powdery Mildew": "Podosphaera xanthii",

    "Strawberry Leaf Scorch": "Diplocarpon earlianum",
    "Strawberry Healthy": "Fragaria × ananassa",

    "Tomato Bacterial Spot": "Xanthomonas campestris",
    "Tomato Early Blight": "Alternaria solani",
    "Tomato Late Blight": "Phytophthora infestans",
    "Tomato Leaf Mold": "Passalora fulva",
    "Tomato Septoria Leaf Spot": "Septoria lycopersici",
    "Tomato Spider Mites": "Tetranychus urticae",
    "Tomato Target Spot": "Corynespora cassiicola",
    "Tomato Yellow Leaf Curl Virus": "TYLCV",
    "Tomato Mosaic Virus": "ToMV",
    "Tomato Healthy": "Solanum lycopersicum",
  };

  // ----------- DESCRIPTION -----------
  Map<String, String> diseaseInfo = {
    "Apple Scab":
        "Fungal disease caused by Venturia inaequalis. Causes dark, scabby lesions on leaves and fruit.",
    "Apple Black Rot":
        "Caused by Botryosphaeria obtusa. Leads to dark rotten spots on fruit and leaf lesions.",
    "Apple Cedar Rust":
        "Fungal infection forming orange-yellow spots on leaves.",
    "Apple Healthy": "The apple leaf shows no visible signs of disease.",

    "Blueberry Healthy":
        "The blueberry plant appears healthy with no disease symptoms.",

    "Cherry Powdery Mildew":
        "Fungal disease causing white powdery coating on leaves.",
    "Cherry Healthy": "Cherry plant is healthy and disease-free.",

    "Corn Cercospora Leaf Spot":
        "Fungal disease causing gray rectangular lesions on leaves.",
    "Corn Common Rust":
        "Caused by Puccinia sorghi. Reddish-brown pustules on leaves.",
    "Corn Northern Leaf Blight":
        "Fungal disease causing long cigar-shaped lesions.",
    "Corn Healthy": "Corn leaf is healthy and free from infection.",

    "Grape Black Rot":
        "Fungal disease causing dark circular spots on leaves and fruit.",
    "Grape Esca":
        "Complex fungal disease leading to leaf discoloration and vine decline.",
    "Grape Leaf Blight": "Causes brown lesions and leaf drop.",
    "Grape Healthy": "Grape leaf shows no disease symptoms.",

    "Orange Haunglongbing":
        "Also called Citrus Greening. Bacterial disease causing yellowing and fruit deformity.",

    "Peach Bacterial Spot":
        "Caused by Xanthomonas bacteria. Leads to dark lesions on leaves and fruit.",
    "Peach Healthy": "Peach plant is healthy and disease-free.",

    "Pepper Bacterial Spot":
        "Bacterial infection causing dark spots on leaves and fruit.",
    "Pepper Healthy": "Pepper plant is healthy.",

    "Potato Early Blight":
        "Fungal infection causing circular dark patches on leaves.",
    "Potato Late Blight":
        "Serious fungal disease causing dark lesions and crop failure.",
    "Potato Healthy": "Potato leaf is healthy.",

    "Raspberry Healthy": "Raspberry plant shows no disease signs.",

    "Soybean Healthy": "Soybean plant is healthy.",

    "Squash Powdery Mildew":
        "Fungal infection causing white powdery spots on leaves.",

    "Strawberry Leaf Scorch":
        "Fungal disease causing purple spots that turn brown.",
    "Strawberry Healthy": "Strawberry plant is healthy.",

    "Tomato Bacterial Spot":
        "Bacterial infection causing small dark spots on leaves.",
    "Tomato Early Blight":
        "Fungal disease with brown concentric rings on older leaves.",
    "Tomato Late Blight": "Rapidly spreading dark lesions on leaves and stems.",
    "Tomato Leaf Mold":
        "Fungal infection causing yellow spots and mold growth.",
    "Tomato Septoria Leaf Spot":
        "Small circular spots with dark borders on leaves.",
    "Tomato Spider Mites":
        "Pest infestation causing yellow speckles and webbing.",
    "Tomato Target Spot": "Fungal disease causing target-like lesions.",
    "Tomato Yellow Leaf Curl Virus":
        "Viral disease causing leaf curling and stunted growth.",
    "Tomato Mosaic Virus": "Virus causing mosaic pattern and leaf distortion.",
    "Tomato Healthy": "Tomato plant is healthy and disease-free.",
  };

  // ----------- TREATMENT -----------
  Map<String, String> treatmentInfo = {
    "Apple Scab":
        "Apply fungicide. Remove infected leaves. Improve air circulation.",
    "Apple Black Rot": "Prune infected branches. Apply appropriate fungicide.",
    "Apple Cedar Rust": "Remove nearby cedar trees. Use fungicide sprays.",
    "Apple Healthy": "No treatment needed. Maintain good care practices.",

    "Blueberry Healthy": "No treatment required.",

    "Cherry Powdery Mildew": "Apply sulfur-based fungicide. Improve airflow.",
    "Cherry Healthy": "No action needed.",

    "Corn Cercospora Leaf Spot":
        "Use resistant varieties. Apply fungicide if severe.",
    "Corn Common Rust":
        "Plant resistant hybrids. Apply fungicide if necessary.",
    "Corn Northern Leaf Blight": "Use crop rotation and fungicide treatment.",
    "Corn Healthy": "No treatment required.",

    "Grape Black Rot": "Prune infected parts. Apply fungicide.",
    "Grape Esca": "Remove infected vines. Maintain vineyard hygiene.",
    "Grape Leaf Blight": "Use fungicide sprays and improve drainage.",
    "Grape Healthy": "Maintain regular monitoring.",

    "Orange Haunglongbing":
        "Remove infected trees immediately. Control insect vectors.",

    "Peach Bacterial Spot": "Apply copper-based bactericide.",
    "Peach Healthy": "No treatment required.",

    "Pepper Bacterial Spot": "Use certified seeds. Apply copper sprays.",
    "Pepper Healthy": "No action needed.",

    "Potato Early Blight":
        "Use resistant varieties. Avoid overhead irrigation.",
    "Potato Late Blight":
        "Destroy infected plants. Apply preventive fungicide.",
    "Potato Healthy": "Maintain proper crop care.",

    "Raspberry Healthy": "No treatment required.",

    "Soybean Healthy": "No treatment required.",

    "Squash Powdery Mildew": "Apply fungicide. Improve air circulation.",

    "Strawberry Leaf Scorch": "Remove infected leaves. Use fungicide.",
    "Strawberry Healthy": "No treatment required.",

    "Tomato Bacterial Spot": "Use copper sprays. Avoid overhead watering.",
    "Tomato Early Blight": "Remove infected leaves. Apply fungicide.",
    "Tomato Late Blight": "Remove affected plants immediately.",
    "Tomato Leaf Mold": "Improve ventilation. Apply fungicide.",
    "Tomato Septoria Leaf Spot": "Remove infected leaves. Use fungicide.",
    "Tomato Spider Mites": "Use insecticidal soap or neem oil.",
    "Tomato Target Spot": "Apply fungicide and rotate crops.",
    "Tomato Yellow Leaf Curl Virus":
        "Remove infected plants. Control whiteflies.",
    "Tomato Mosaic Virus": "Remove infected plants. Disinfect tools.",
    "Tomato Healthy": "No treatment required.",
  };

  @override
  void initState() {
    super.initState();
    loadModel();
  }

  Future<void> loadModel() async {
    _interpreter = await Interpreter.fromAsset('assets/plant_model.tflite');
  }

  Future<void> pickImage() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.camera);

    if (picked != null) {
      setState(() {
        _image = File(picked.path);
      });
      runModel();
    }
  }

  Future<void> saveHistory() async {
    final prefs = await SharedPreferences.getInstance();
    List<String> history = prefs.getStringList("history") ?? [];
    history.add("$diseaseName (${confidence.toStringAsFixed(2)}%)");
    await prefs.setStringList("history", history);
  }

  Future<void> runModel() async {
    if (_interpreter == null || _image == null) return;

    setState(() => isLoading = true);

    await Future.delayed(const Duration(milliseconds: 100));

    Uint8List imageBytes = await _image!.readAsBytes();

    // Move heavy processing to background isolate
    var input = await compute(generateInputTensor, imageBytes);

    var output = List.generate(1, (_) => List.filled(38, 0.0));

    _interpreter!.run(input, output);

    int maxIndex = 0;
    double maxValue = output[0][0];

    for (int i = 1; i < output[0].length; i++) {
      if (output[0][i] > maxValue) {
        maxValue = output[0][i];
        maxIndex = i;
      }
    }

    setState(() {
      diseaseName = classNames[maxIndex];
      scientificName = scientificNames[diseaseName] ?? "Unknown species";
      description =
          diseaseInfo[diseaseName] ?? "No detailed description available.";
      treatment = treatmentInfo[diseaseName] ?? "Consult agricultural expert.";
      confidence = maxValue * 100;
      isLoading = false;
    });

    saveHistory();
  }

  @override
  Widget build(BuildContext context) {
    bool isHealthy = diseaseName.toLowerCase().contains("healthy");

    String severity = getSeverity(confidence);

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF56ab2f), Color(0xFFa8e063)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 25),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(height: 40),

                const Icon(Icons.eco, size: 80, color: Colors.white),

                const SizedBox(height: 20),

                const Text(
                  "AI Plant Doctor",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),

                const SizedBox(height: 40),

                if (_image != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: Image.file(_image!, height: 220),
                  ),

                const SizedBox(height: 30),

                SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.green.shade800,
                      elevation: 8,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                    ),
                    onPressed: pickImage,
                    icon: const Icon(Icons.camera_alt),
                    label: const Text(
                      "Capture Leaf Image",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 30),

                if (isLoading)
                  Column(
                    children: [
                      Lottie.asset(
                        'assets/animations/leaf_loading.json',
                        height: 120,
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        "Analyzing Leaf...",
                        style: TextStyle(color: Colors.white),
                      ),
                    ],
                  ),

                // ✅ Prediction Card Added Back
                if (!isLoading && diseaseName.isNotEmpty)
                  Card(
                    margin: const EdgeInsets.only(top: 30),
                    color: isHealthy ? Colors.green[200] : Colors.red[200],
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          Text(
                            diseaseName,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),

                          Text(
                            scientificName,
                            style: const TextStyle(fontStyle: FontStyle.italic),
                          ),

                          const SizedBox(height: 15),

                          Text(
                            "Severity: $severity",
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: severity == "Severe"
                                  ? Colors.red
                                  : severity == "Moderate"
                                  ? Colors.orange
                                  : Colors.green,
                            ),
                          ),

                          const SizedBox(height: 20),

                          CircularPercentIndicator(
                            radius: 60,
                            lineWidth: 8,
                            percent: confidence / 100,
                            center: Text(
                              "${confidence.toStringAsFixed(1)}%",
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            progressColor: confidence > 70
                                ? Colors.green
                                : Colors.red,
                          ),

                          const SizedBox(height: 20),

                          Text("About:\n$description"),
                          const SizedBox(height: 10),
                          Text("Treatment:\n$treatment"),
                        ],
                      ),
                    ),
                  ),

                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
